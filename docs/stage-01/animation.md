# Dabik animation kit integration

Branch `dev`, on top of the boss rank/zone pass and the merge of
`origin/feat/dabik-animation-kit` (`614923f`).
Engine 4.8.stable.official.6b1d9928d.

The kit from `tools/dabik` is kept in the repository as reference, studies and
pipeline sources and is isolated with `.gdignore`. The runtime copy lives in
`base/` (the same layout the kit README uses): the six weaponless sheets plus
`unarmed.tres`, and the `legacy.png` combat atlas and `skills.png` skill atlas.
The root game keeps its own gameplay controller (`dabik.gd` movement, `Attack`,
`Magic`, `Health`, `Respawn`, stages, cards, audio). No sparring controller or
test-balance code was copied over.

## Presentation mapping

| Root gameplay state or signal | Animation shown |
|---|---|
| Idle, side facing | `base/idle.png` quarter row (row 1), 8 frames at 2.5 fps, 320 x 384 cell |
| Idle, front or back facing | `base/idle.png` row 0 (front) or row 2 (back) |
| Run, side facing | `base/side.png` frames 0 to 11 using the existing `STRIDE` order |
| Run, front or back facing | `base/front.png` or `base/rear.png`, 8 frames |
| Jump and landing, side | `base/side.png` frames 12 to 23, driven by vertical speed and landing time |
| Jump, landing, blink front/back | `base/city.png` frames 0 to 15 (four cells per facing) |
| Blink, side | `base/side.png` frames 0, 3, 10, 8 over the 0.14 s blink |
| `Attack.swung(heavy = false)` | `attack_light` on `base/legacy.png` (0.6 s, 8 cells) |
| `Attack.swung(heavy = true)` | `attack_heavy` on `base/legacy.png` (1.0 s, 14 cells) |
| `Magic.spell_cast(&"step")` | `step` on `base/skills.png` (0.433 s, 8 cells) |
| `Magic.spell_cast(&"clone")` | `clone` on `base/skills.png` (0.5 s, 8 cells) |
| `Health.damaged` | `hurt` on `base/legacy.png` (0.286 s) |
| `Health.died` | `collapse` (0.615 s) then the looping `downed` clip (1.5 s cycle) |
| `Respawn` -> `dabik.reset_state()` | `revive` on `base/legacy.png` (1.0 s), then back to movement |

Clip cells and per-cell times come from the kit's `polished.tres` and
`skills.tres` and live in `dabik_anim.gd` (`DabikAnim`). The root `Sprite3D`
keeps its `hunter.gdshader`, and `show_pose` swaps both the sprite texture and
the shader's `sheet` sampler on every sheet change. Base sheets use the
(160, 374) foot origin (`offset.y = 182`, pixel size 0.00725 on side run,
otherwise 0.0078) and the combat/skills sheets use the (256, 420) origin
(`offset.y = 196`, 0.0078), both scaled by the back-lane factor.

## Timing decision

`Attack.swing` applies damage and emits `swung` and `hit_landed` in the same
physics tick. The animation starts on `swung` in that tick and never applies
damage itself, so damage is not delayed and never lands twice. The drawn
contact peak (light cell 3/4 at about 0.23 s, heavy cell 16 at about 0.53 s)
is therefore later than the damage tick. Root attack reach, cooldown, mana gain
and card multipliers are unchanged.

Other rules kept as they were:

- Tap/hold E and the level 3 Shadow Clone unlock stay on `Magic`; the
  presentation only listens to its `spell_cast` signal.
- `Respawn` keeps the 2.0 s delay, reposition and health reset. `reset_state`
  clears the action clip, then plays `revive` when Dabik was down.
- Blink keeps its 0.14 s move, echo trail and purple tint.
- The guard sheet and `guard.png` are copied with the base set but unused: the
  root game has no block mechanic. `attack_chain`, `plunge`, `domain`, `swap`
  and `dead` are not used by root gameplay.

## Files

| File | Status | Role |
|---|---|---|
| `base/*.png`, `base/unarmed.tres` | new | runtime copy of the weaponless movement base, combat atlas and skills atlas |
| `dabik_anim.gd` | new | `DabikAnim` clip table, durations and frame lookup |
| `dabik.gd` | changed | presentation switched to `base/` sheets and signal-driven clips; movement, input, attack, health and respawn rules unchanged |
| `tests/animation.gd` | new | 33 checks: clip timing, sheet switches and every root signal hook |
| `tests/facing.gd`, `tests/depth.gd`, `tests/route.gd` | changed | check the new base sheets and cells instead of the old atlas cells |
| `tools/capture_anim.gd` | new | saves the animation frames |
| `tools/dabik/` | merged | kit docs, weaponless base, combat studies and generation pipeline |
| `docs/stage-01/anim-*.png` | new | captured frames |

## Tests

All 21 suites pass (exit 0, no failures):

`animation` 33, `zone` 38, `boss` 64, `stage` 51, `stats` 52, `audio` 69,
`cards` 103, `magic` 95, `upgrades` 70, `health` 43, `depth` 44, `attack` 22,
`enemy` 18, `enemy_ai` 26, `facing` 8, `game_flow` 21, `pause` 27, `title` 30,
`settings` 44, `route` exit 0.

`tests/animation.gd` plays `Attack.light()`, `Attack.heavy()`,
`Magic.spell_cast.emit(STEP/CLONE)`, `Health.damage`, `Health.kill` and the
real 2 s respawn on the scene and asserts the sheet, cell and return to idle.

## Frames

Captured and viewed with Mesa llvmpipe, OpenGL 3, 1280 x 720, dummy audio:

```sh
DISPLAY=:0 godot --path . --rendering-driver opengl3 --audio-driver Dummy \
  --fixed-fps 60 --resolution 1280x720 --script tools/capture_anim.gd
```

Saved: `anim-idle.png`, `anim-run-side.png`, `anim-run-back.png`,
`anim-run-front.png`, `anim-jump.png`, `anim-attack-light.png`,
`anim-attack-heavy.png`, `anim-step.png`, `anim-clone.png`, `anim-hurt.png`,
`anim-downed.png`, `anim-revive.png`, `anim-idle-after.png`.

The capture stops the stage at the title and hides the wave banner, then uses
the scene's own movement actions and the attack, spell signal, health and
respawn paths. It is a presentation capture, not a full fight.

## Known limits

- The kit states that some attack and spell art still contains the original
  daggers. The weaponless base covers movement and idle; belt sheaths remain.
- Attack, hurt and downed clips are side/three-quarter artwork. If Dabik attacks
  while facing front or back, the clip is mirrored by horizontal direction and
  reads as a side pose; no directional attack sheets exist yet.
- Guard, plunge, domain, swap, chain and dead clips are not wired: root gameplay
  has no block, plunge, domain, weapon swap or multi-hit chain.
- Older gallery frames under `docs/stage-01/` (for example `street.png`,
  `poses.png`, `front-back.png`, `directional/` and the mp4 clips) were made
  with the previous atlas and were not recaptured in this pass.
- No physical gamepad, audio device or fullscreen check was done for this pass.
  The headless tests use simulated input and the capture uses llvmpipe.
