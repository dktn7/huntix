# Shadow magic, hunter levels and essence rewards

Engine 4.8.stable.official.6b1d9928d.
No file in `art/` was changed. No sprite, scale, position or shader was touched.

This pass adds the first slice of the legacy core mechanics from
`docs/hunters/DABIK.md`, `docs/PROGRESSION.md` and `docs/ESSENCEECONOMY.md`:
Dabik's mana and two shadow spells, an XP and level track that unlocks the
second spell, and per-kind essence rewards. The essence wallet and the BLADES /
IRON SKIN upgrades stay as they were.

## Spells and mana

A `Magic` node under `Dabik`, adapted from legacy `HUNTER_CONFIGS.dabik` and
`CombatController`. Mana starts at 120, regenerates 8 per second while the
stage runs, and each landed light attack adds 5 mana. A heavy attack adds none.

| Spell | Input | Mana | Cooldown | Unlock | Effect |
|---|---|---|---|---|---|
| Shadow Step | tap E / RB | 15 | 3.5 s | level 1 | Blink behind the nearest live enemy within 6 m and strike it for 30 damage |
| Shadow Clone | hold E 0.35 s / RB | 40 | 9 s | level 3 | Place a violet decoy 1.2 m ahead that taunts enemies for 3 s |

Shadow Step lands 1.25 m behind the target on the far side and turns Dabik
back toward it. It refuses when there is no target in range, the cooldown is
open or the mana is short; a refused cast spends nothing.

Shadow Clone copies Dabik's current sprite frame as a `Decoy` node. It has no
`Health`, so enemy swings and bolts aimed at it do nothing. While it is alive,
enemies that targeted Dabik switch to the clone and the enemy formation centers
its slots on the clone (`Stage` passes `Magic.taunt_position()` to
`EnemyDirector.tick`). When the timer ends, the clone stops being a target,
fades out over 0.2 s and frees itself, and those enemies target Dabik again.
The clone also ends when the stage stops or finishes and when Dabik goes down.

The `spell` action is E on the keyboard and right shoulder (RB/R1) on a gamepad.

## Levels and XP

A `Levels` node under `Stage`, reset by `Stage.start()`, `Stage.stop()` and a
scene reload like `Essence` and `Upgrades`. The stage adds each enemy's
`xp_reward` on a kill.

| Enemy | XP | Essence |
|---|---|---|
| Grunt | 15 | 10 |
| Ranged | 25 | 15 |
| Bruiser | 45 | 30 |

The full stage pays 205 XP. Thresholds are compressed from the legacy 4-zone
table to fit the 11-enemy stage:

| Level | Cumulative XP | Reward |
|---|---|---|
| 1 | 0 | Shadow Step, 120 max mana |
| 2 | 60 (four grunts) | +20 max mana (140) and a mana refill |
| 3 | 160 (ten kills) | +20 max mana (160), a mana refill and Shadow Clone |

The `Levels` node emits `leveled(level)` and `changed`. `Magic` listens to
`leveled` for the mana gain; the HUD shows the flash.

## Essence changes

`Enemy` keeps `essence_reward` and gains `xp_reward`. The three enemy scenes now
set the rewards in the table above; before, every enemy paid 10 essence. The
full stage pays 135 essence instead of 110. Upgrade prices are unchanged.

## HUD

- The health line also shows `MANA <now> / <max>` on the right, with a violet
  mana bar below it.
- The essence plate moved down 14 px to make room.
- A new plate under it shows `LEVEL <n>   XP <now> / <next>` (or `LEVEL 3   MAX`)
  with a gold XP bar, then `E  SHADOW STEP` and `HOLD E  SHADOW CLONE` (with
  `LV 3` while locked). Lines are gold when the spell can cast now, muted when
  on cooldown or short of mana, and dim when locked.
- A level-up plate (`LEVEL 2 / +20 MAX MANA`, `LEVEL 3 / SHADOW CLONE UNLOCKED`)
  pops in at 77% height, below Dabik, for 2 s.
- The bottom prompt adds `E Spell` / `RB Spell`; the plate is 640 px wide.

## Files

| File | Status | Role |
|---|---|---|
| `magic.gd` | new | `Magic`: mana, regen, light-hit mana, Shadow Step, Shadow Clone, taunt point |
| `decoy.gd` | new | `Decoy`: violet sprite copy with `alive`, fade and free |
| `levels.gd` | new | `Levels`: XP, three levels, thresholds and progress |
| `dabik.gd` | changed | `spell` binding (E / RB), `face_point()`, `clamp_to_arena()` |
| `enemy.gd` | changed | New export `xp_reward`, default 15 |
| `grunt.tscn`, `ranged.tscn`, `bruiser.tscn` | changed | `xp_reward` and `essence_reward` exports |
| `stage.gd` | changed | Finds `Levels` and `Magic`; pays XP; taunt position to the director; resets |
| `hud.gd` | changed | Mana bar and text, XP and spell plate, level-up flash, prompt |
| `city_breach.tscn` | changed | `Magic` under `Dabik`; `Levels` under `Stage` |
| `tests/magic.gd` | new | 89 headless checks for the whole slice |
| `tests/stats.gd` | changed | Essence total 110 → 135 |
| `tools/capture_magic.gd` | new | Renders the four frames for the visual check |
| `docs/stage-01/magic-*.png` | new | Visual check frames |
| `docs/stage-01/essence.md`, `README.md` | changed | Rewards, spells, controls and the new test |

## Checks run

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script tests/route.gd
godot --headless --fixed-fps 60 --script tests/facing.gd
godot --headless --fixed-fps 60 --script tests/depth.gd
godot --headless --fixed-fps 60 --script tests/health.gd
godot --headless --fixed-fps 60 --script tests/attack.gd
godot --headless --fixed-fps 60 --script tests/enemy.gd
godot --headless --fixed-fps 60 --script tests/enemy_ai.gd
godot --headless --fixed-fps 60 --script tests/game_flow.gd
godot --headless --fixed-fps 60 --script tests/stage.gd
godot --headless --fixed-fps 60 --script tests/stats.gd
godot --headless --fixed-fps 60 --script tests/upgrades.gd
godot --headless --fixed-fps 60 --script tests/title.gd
godot --headless --fixed-fps 60 --script tests/pause.gd
godot --headless --fixed-fps 60 --script tests/settings.gd
godot --headless --fixed-fps 60 --script tests/audio.gd
godot --headless --fixed-fps 60 --script tests/magic.gd
godot --headless --fixed-fps 60 --script tools/playtest_bot.gd -- --profile=aggressive
godot --headless --fixed-fps 60 --script tools/playtest_bot.gd -- --profile=cautious
godot --headless --fixed-fps 60 --script tools/playtest_bot.gd -- --profile=masher
```

Results:

| Suite | Result |
|---|---|
| import | 0 errors |
| `tests/magic.gd` | 95 pass, exit 0 |
| `tests/route.gd` | 18 pass, exit 0 |
| `tests/facing.gd` | 8 pass, exit 0 |
| `tests/depth.gd` | 44 pass, exit 0 |
| `tests/health.gd` | 43 pass, exit 0 |
| `tests/attack.gd` | 22 pass, exit 0 |
| `tests/enemy.gd` | 18 pass, exit 0 |
| `tests/enemy_ai.gd` | 26 pass, exit 0 |
| `tests/game_flow.gd` | 21 pass, exit 0 |
| `tests/stage.gd` | 43 pass, exit 0 |
| `tests/stats.gd` | 49 pass, exit 0 |
| `tests/upgrades.gd` | 70 pass, exit 0 |
| `tests/title.gd` | 30 pass, exit 0 |
| `tests/pause.gd` | 27 pass, exit 0 |
| `tests/settings.gd` | 44 pass, exit 0 |
| `tests/audio.gd` | 69 pass, exit 0 |
| bot aggressive | STAGE CLEAR, 43.6 s, 11 kills, 1 down |
| bot cautious | STAGE CLEAR, 46.6 s, 11 kills, 1 down |
| bot masher | STAGE FAILED, 63.6 s, 0 kills, 3 downs |

`tests/magic.gd` runs the real scene with frozen enemies. It checks: the scene
and stage find `Magic` and `Levels`; mana starts at 120 of 120 and both spells
ready; level 1 with 0 of 60 XP; the HUD mana, level, XP and locked spell lines;
the `spell` action is E and RB; costs 15 and 40; a tap of E lands Shadow Step
behind the nearest enemy, deals 30, costs 15, starts the 3.5 s cooldown, turns
Dabik around, and a second cast is refused; mana regenerates 8 per second and
the cooldown counts down; a light hit adds 5 mana and a heavy hit adds none;
short mana and no target in 6 m refuse and spend nothing; a grunt pays 15 XP;
four grunt kills reach level 2, raise max mana to 140 and refill it, show the
level 2 flash and keep Shadow Clone locked; holding E at level 2 casts nothing;
ten kills reach 160 XP and level 3, raise max mana to 160, refill it, show the
level 3 flash and unlock Shadow Clone; holding E casts Shadow Clone in front of
Dabik for 40 mana, starts the 9 s cooldown and the 3 s timer, taunts the
bruiser, blocks a second cast, ends on time, frees its body and returns the
target to Dabik; a stop resets level, XP, mana, cooldowns, clone and HUD; a
fresh reload starts clean.

## Visual check

Rendered 1280 × 720 frames with `tools/capture_magic.gd` on the WSLg display
(OpenGL compatibility renderer, llvmpipe, dummy audio) and inspected them:

- `magic-hud.png`: health and `MANA 120 / 120` share the line, the mana bar is
  full, the essence plate clears it, and the level plate shows `LEVEL 1 XP 0 / 60`
  with `E SHADOW STEP` gold and `HOLD E SHADOW CLONE LV 3` dim. The bottom
  prompt fits its 640 px plate.
- `magic-step.png`: Dabik stands behind the enemy at `MANA 105 / 120`, with the
  violet echo at his old spot.
- `magic-levelup.png`: `LEVEL 2 / +20 MAX MANA` sits below Dabik, not over him,
  after the flash first overlapped him and moved from 56% to 77% height.
- `magic-clone.png`: the violet clone stands in front of Dabik, `MANA 121 / 160`,
  `LEVEL 3 MAX`, and `HOLD E SHADOW CLONE` is now gold with no lock.

## Unverified

- No new sound plays for either spell; the audio pass did not add spell sounds.
- Balance was checked by the bots only, and the bots do not cast spells. Spell
  damage, mana regen and the XP thresholds need a human playtest.
- Gamepad RB, holding the key and spell timing were tested with injected input
  events, not a physical keyboard or controller.
- The clone is a static sprite copy: it does not animate and attacks aimed at it
  simply miss. Its sprite is one frame, so no new art was made.
- The level-up cards are a later pass; see `docs/stage-01/cards.md`. The
  ultimate and the surge bar are not in this pass.
