# Zone loop and boss: VRAEL

Camera and phase review on `fix/vrael-framing`, based on `feat/city-district` at 63796e0.
Engine 4.8.stable.official.6b1d9928d.
No file in `art/` was changed.

![VRAEL lands, closes the gap and enters Phase 2](vrael-duel.gif)

This Godot test accelerates the waves, starts Dabik west of the gate and applies scripted damage during a wind-up. The first hit leaves VRAEL just above 60%. The next brings him to 360 of 600 HP and triggers the transition once. At 40% game speed he holds a single pose for 0.55 seconds of real time. A white flare expands around him before he starts the Fire Pools sequence. Stage cancellation, death and scene removal restore the previous game speed.

Run `godot --headless --fixed-fps 60 --script tests/duel.gd` to check framing during movement and opposite-corner relocations. Append `-- cancel` or `-- kill` to end the fight during the flare.

[Original entrance study with audio](vrael-entrance.mp4) · [Inspect the reveal](vrael-entrance.jpg)

## Entrance and character review

The specific [VRAEL brief](https://github.com/dktn7/huntix-legacy/blob/b02d573976b073a5136de0072de5d4c1bb86c49f/docs/bosses/VRAEL.md) identifies Cael Vrenne as a lab assistant who volunteered for absorption trials and became a sanctioned operative. His armour survives the transformation. The existing strips convey the size, tactical kit and cracked arms well. The intact brow, readable expression and exposed human jaw understate how much of Cael the gate consumed.

The close-up adds ember crust across the upper face, incandescent sockets, a sealed jaw and the remnants of a badge. This is a presentation study drawn over the original idle frames. The combat sheet still has the older face. The [City Breach flow](https://github.com/dktn7/huntix-legacy/blob/b02d573976b073a5136de0072de5d4c1bb86c49f/docs/zones/CITY-BREACH.md) puts the collapsed facility on the right. Its access panel still blinks green. The [zone loop](https://github.com/dktn7/huntix-legacy/blob/b02d573976b073a5136de0072de5d4c1bb86c49f/docs/ZONES.md) makes the cutscene skippable.

The 5.6-second shot opens with the original 512 px run and idle strips. At 3.23 seconds it cuts to the live overpass. VRAEL bursts through the shutter at 3.53, lands at 4.16 and steps forward at 4.59 and 5.02. The camera shakes with those impacts and pulls back to frame combat. The gate debris is scenery without collision or damage. Both skip and natural playback leave the same opening in the rail. Only the combat boss owns a hitbox.

[Inspect the breakthrough in the lane](vrael-breakthrough.jpg)

The entrance uses the [burning district](district.md).
Fighters stop during the shot while the environmental fires keep moving. The boss and rank clock start after the handoff. Enter, keypad Enter or controller Y skips. Pause freezes the reveal. The dedicated sound cue comes from `sfx_vrael_entrance` in `tools/build_audio.py`.

Run `godot --headless --fixed-fps 60 --script tests/entrance.gd` for natural playback. Append `-- skip`, `-- pad`, `-- pause`, `-- cancel`, `-- gate` or `-- far` to exercise input, pause and camera framing. The camera tracks both fighters throughout the encounter and widens when they separate along either axis. The leap and two steps share the combat spawn mark, including when Dabik stands by the gate. The review recording uses accelerated waves and card selections to reach the entrance quickly.

Stage 01 now runs the full City Breach loop from the legacy docs:

```
Wave 1 (4 grunts) -> Wave 2 (3 grunts + 1 ranged) -> Wave 3 (2 grunts + 1 bruiser)
-> 1.2 s gap -> skippable reveal -> VRAEL -> ZONE CLEAR
```

The legacy flow is in `docs/GAMELOOP.md`, `docs/ZONES.md`,
`docs/zones/CITY-BREACH.md` (`Wave 1-3 -> Boss -> VRAEL defeated -> zone clear`),
and `src/gameplay/EnemySpawner.js` / `BossEncounter.js`. The legacy miniboss
("Stampede") is skipped by the current legacy spawner and is not in Stage 01.

## What was added and changed

| File | Status | Role |
|---|---|---|
| `boss.gd` | new | Class `Boss`: VRAEL state machine, two phases, attacks, phase change |
| `vrael.tscn` | new | Boss body: animated billboard and capsule collision, `Health` 600 HP |
| `fire_pool.gd` | new | Class `FirePool`: 5 s floor burn, 8 damage every 0.6 s |
| `stage.gd` | changed | `boss`, `boss_started(boss)`, `boss_gap`, `boss_alive()`, `live_targets()`, `TOTAL = 12`, spawn after wave 3, boss death counts as kill 12, pays 200 essence / 500 XP, then `ZONE CLEAR`; start/stop/finish clear the boss and pools |
| `hud.gd` | changed | Boss bar (name, title, phase, HP, 60% marker), `BOSS FIGHT` stage plate line, `ZONE CLEAR` result title with `VRAEL DEFEATED` splash |
| `wave_banner.gd` | changed | Boss banner: `BOSS / CITY BREACH`, `VRAEL`, `FIRE BRUISER` |
| `audio.gd` | changed | Boss entrance plays the wave sound; boss telegraph plays the wind-up sound; `swipe`/charge play the swing sound; `fire-pools` plays the bolt sound |
| `magic.gd`, `bleed_zone.gd` | changed | Shadow Step and Phantom Trail target the boss too |
| `tests/boss.gd` | new | 64 headless checks (see below) |
| `tests/stage.gd`, `tests/stats.gd`, `tests/audio.gd` | changed | Last-wave step now waits for the boss, clears on boss death, counts 12 kills, 335 essence, `ZONE CLEAR` |
| `tools/playtest_bot.gd` | changed | Bots target the boss, count `boss` kills and do not crash on the typed enemy list |
| `tools/capture_boss.gd` | new | Saves boss frames |
| `docs/stage-01/boss-*.png`, `boss.md`, `audit.md` | new | Frames, this file, the audit |
| `docs/stage-01/playtest-*.md` | changed | New bot reviews with the boss loop |
| `README.md` | changed | Stage text, boss summary, verify list |

## VRAEL

All numbers are in `boss.gd` as constants. The legacy values come from
`ZoneManager.js` (VRAEL config) and `docs/bosses/VRAEL.md`.

| Property | Value | Legacy source |
|---|---|---|
| HP | 600 | legacy 4000, lowered for Stage 01 pacing |
| Phase 2 start | 60% HP (360 HP) | 0.6 threshold |
| Body | CharacterBody3D capsule, 2.6 m tall, drawn from `vrael-sheet.png` | `BOSSES.md` VRAEL visual |
| Walk speed | 1.6 m/s | adapted for the flat lane |
| Phase 1 attacks | `flame-charge` then `swipe`, alternating | legacy patterns |
| Flame Charge | 1.0 s telegraph, 0.55 s dash at 15 m/s, 44 damage, 3.8 push, 0.45 s recover | telegraph 1.0, recover 0.45, dmg 44, knockback 3.8 |
| Swipe | 0.6 s telegraph, 36 damage within 2.3 m, 2.5 push, 0.38 s recover | telegraph 0.6, recover 0.38, dmg 36, radius 2.3, knockback 2.5 |
| Phase 2 attacks | `fire-pools` then `flame-charge-plus`, alternating | legacy patterns |
| Fire Pools | 0.85 s telegraph, drops 3 pools around the player (x offset 2.2, clamped to lane), 8 damage every 0.6 s, radius 1.6, lasts 5 s, 0.55 s recover | telegraph 0.85, recover 0.55, count 3, radius 1.8; legacy doc says 8 s |
| Flame Charge+ | 0.65 s telegraph, 0.5 s dash at 18 m/s, 52 damage, 4.0 push, 0.4 s recover | telegraph 0.65, recover 0.4, dmg 52, knockback 4.0 |
| Phase change | 0.55 s freeze with slow motion and a white flare, then phase 2 idle | legacy "stops mid-arena, aura flares white" |
| Rewards | 200 essence, 500 XP base plus rank bonus (S +150/+250, A +100/+150, B +50/+75, C +0/+0); see `progression.md` | ZoneManager values plus rank drop |
| Idle between attacks | 0.9 s phase 1, 0.7 s phase 2 | adapted; legacy uses per-attack cooldowns |
| Arena bounds | x -14.2 to 14.2, z -3.4 to 3.4 | inside the player lane |
| Spawn | `(11.2, 0, -0.6)` by default, with alternate marks near the shutter | legacy "deep in the right side of the lane" |

Signals: `phase_changed(phase)`, `telegraph_started(attack)`,
`attacked(attack)`. Public fields: `alive`, `phase`, `state`, `attack_name`,
`target`, `stage`, `health`, `team` (`"enemy"`).

The charge telegraph draws its lane. `_draw_lane()` lays a flat ember quad on the
road from VRAEL's feet along `direction`, as long as the dash is (`speed x time`:
8.25 m for Flame Charge, 9.0 m for Charge+), and fills its brightness in over the
wind-up so the stripe is also the clock. A dash the player only learns about from
the body leaning back is one they cannot dodge on purpose; the lane turns it into
a line they step out of. The lane is a `top_level` mesh: VRAEL never turns his
node, only his sprite, so a child rotation would read as a twist. It stays on the
road through the dash and clears when the dash is spent.

His whole sheet is now redrawn: ten rows, every one of them a generated strip
rather than a patchwork of the earlier drawing. The six that were still standing
poses — `charge_windup`, `charge_active`, `recover`, `hurt`, `dead` and
`pool_spawn` — were generated against a **character reference** in Flow rather
than against a single strip. That is what changed: a bare reference image anchors
the body but leaves the model free to repeat the pose it saw, which is why the
crouch and the death came back as standing figures on every earlier attempt. A
registered character does not.

The rows read as the fight does: the wind-up sinks him into a coiled crouch, the
charge is a bull-rush with one shoulder leading, recovery drags him upright, the
death goes down through a knee and lands flat, and `pool_spawn` drives a fist into
the road and bursts it.

Fire pools fire on their own (`_physics_process`), free themselves after
`DURATION`, and free themselves at once when the stage is no longer `RUNNING`.
A player at `y > 0.7` (jumping) is not burned. Pools do not count as kills or
entities in `Stage.enemies`.

## `Stage` changes

- `TOTAL = 12`: 11 wave enemies plus the boss. The HUD plate reads
  `KILLS n / 12`.
- After the last wave enemy dies, `_waiting_for_boss` starts with
  `boss_gap` (1.2 s). After the reveal completes or is skipped, `_spawn_boss()` adds `vrael.tscn` at the scene root,
  wires `health.died` and `health.damaged`, and emits `boss_started(boss)`.
- The boss does not use `EnemyDirector` tokens or slots. It always targets
  the player, ignores Shadow Clone taunts, and is not staggered.
- `boss.health.died -> _on_boss_died`: ranks the kill with `HuntGrade` (speed,
  moves that hit, downs during the fight), then kills +1, `RunStats.add_kill()`,
  essence +200 base + rank bonus (`essence.add`, `stats.add_essence`),
  `levels.add_xp(500 + rank bonus)`, `enemy_killed.emit(kills)`, then
  `_finish(true)`. The boss counts as the twelfth kill and the clear run ends
  with `ZONE CLEAR`. Ranks, bonuses and zone scaling are in `progression.md`.
- `_finish` and `stop` call `_clear_boss()`; `start()` and the scene reload
  reset the boss fields. `boss_alive()` and `live_targets()` are the shared
  helpers for spells, bleed zones, HUD and bots.
- A loss (`STAGE FAILED`) clears enemies, boss and pools as before.

## HUD and banner

- Boss bar: top centre, below the nameplate line. Shows `VRAEL`, `PHASE 1` or
  `PHASE 2` (orange-red in phase 2), `FIRE BRUISER`, a fire-orange fill and a
  white tick at 60%.
- Top-right plate: `BOSS FIGHT` instead of `WAVE 3 / 3` while the boss is alive.
  `KILLS 11 / 12` etc. stay live.
- A compact `BOSS / CITY BREACH` caption sits below the boss bar after the reveal.
- Result splash: `ZONE CLEAR` with `VRAEL DEFEATED` and the rank bonus line
  (`RANK A   +100 ESSENCE   +150 XP`) under it for 2.4 s, then the result panel
  (`ZONE CLEAR`, `KILLS 12 / 12`, `TIME`, `DOWNS`, `DAMAGE DEALT`,
  `DAMAGE TAKEN`, `ESSENCE`, `VRAEL RANK ...`). A rank C kill shows
  `ESSENCE 335`; rank A shows 435; rank S shows 485.
- Result title for a loss stays `STAGE FAILED`.

## Audio

`GameAudio` listens to `stage.boss_started`. On entrance it plays `wave`. The
boss's `telegraph_started` plays `enemy_windup`; `attacked` plays
`enemy_swing` for `flame-charge`, `swipe` and `flame-charge-plus`, and
`bolt_fire` for `fire-pools`. The boss death goes through the normal
`enemy_killed` path (kill sound) and the stage finish plays the win sound.
No new sound files were made.

## Tests

`tests/boss.gd` runs the real scene, auto-kills the three waves, picks the
level cards, then checks the boss in order (it records two moves that hit so
the kill ranks S):

- entrance after wave 3, 600 HP, idle phase 1, targeting the player, banner
  `VRAEL`, HUD bar full, `BOSS FIGHT` plate, no result panel;
- Flame Charge: announcement, 1.0 s telegraph (no damage during it), 0.55 s
  dash, one 44 damage hit, 0.45 s recover;
- Swipe: announcement, 0.6 s telegraph, 36 damage in reach, 0.38 s recover;
- 240 damage puts the boss at 60% and starts phase 2 (announced, HUD phase 2);
- phase freeze holds the boss still for the freeze window, then Fire Pools:
  telegraph 0.85 s, three pools, 8 damage on a standing player, no damage
  while jumping above 0.7, pools end with the zone;
- Flame Charge+: phase 2 idle 0.7 s, telegraph 0.65 s, 0.5 s dash, 52 damage,
  0.4 s recover;
- kill: stage `WON`, 12 kills, rank S bonus +150 essence / +250 XP, 485
  essence total, result title `ZONE CLEAR`, `KILLS 12 / 12`, `ESSENCE 485`,
  `VRAEL RANK S   +150 ESSENCE   +250 XP`.

All suites after the boss pass (exit 0, no script errors):

| Suite | Checks |
|---|---|
| `tests/boss.gd` | 64 |
| `tests/zone.gd` | 38 |
| `tests/stage.gd` | 51 |
| `tests/stats.gd` | 52 |
| `tests/audio.gd` | 69 |
| `tests/cards.gd` | 103 |
| `tests/magic.gd` | 95 |
| `tests/upgrades.gd` | 70 |
| `tests/health.gd` | 43 |
| `tests/depth.gd` | 44 |
| `tests/route.gd`, `facing.gd`, `attack.gd`, `enemy.gd`, `enemy_ai.gd`, `game_flow.gd`, `pause.gd`, `title.gd`, `settings.gd` | pass (8 to 44 each) |

## Bot playtests

`tools/playtest_bot.gd` drives the real scene with injected input and writes
`docs/stage-01/playtest-<profile>.md`. The bots do not dodge or jump over
pools, so they stand in boss attacks; that makes the boss a hard check for
them.

| Profile | Result | Time | Kills | Downs | Hits taken | Boss hits | Cards |
|---|---|---|---|---|---|---|---|
| `aggressive` | ZONE CLEAR | 45.2 s | 12 / 12 | 1 / 3 | 19 | boss | Sharpened Edge, Phantom Trail, rank S |
| `cautious` | ZONE CLEAR | 90.4 s | 12 / 12 | 1 / 3 | 37 | boss | Iron Skin, Soul Siphon, rank A |
| `masher` | STAGE FAILED | 63.6 s | 0 / 12 | 3 / 3 | 45 | never reached | none |

Both focused bots clear the zone with two downs and `ZONE CLEAR`; the random
masher still loses in wave 1. Both bots end with 215 essence unspent because
the upgrade caps are reached. The bot reviews were written by the run itself.

## Frames

Captured with Mesa llvmpipe, OpenGL 3, 1280 x 720, dummy audio:

```sh
DISPLAY=:0 godot --path . --rendering-driver opengl3 --audio-driver Dummy \
  --fixed-fps 60 --resolution 1280x720 --script tools/capture_boss.gd
```

- `boss-banner.png`: entrance banner and full boss bar, `WAVE 3 / 3` before
  the boss spawns.
- `boss-telegraph.png`: Flame Charge wind-up glow, `BOSS FIGHT` plate, boss bar.
- `boss-pools.png`: phase 2 bar at 60%, three orange fire pools, base boss body.
- `boss-clear.png`: `ZONE CLEAR / VRAEL DEFEATED` splash with the rank bonus
  line, `KILLS 12 / 12`, `ESSENCE 435`.
- `boss-rank.png`: the result panel after the splash with the rank line
  `VRAEL RANK A   +100 ESSENCE   +150 XP`.

All four frames were viewed. The capture sets the player's invulnerability
very high so the boss does not end the run during the shots; it does not
change damage numbers.

## Known gaps and divergences

These are deliberate for this pass or open follow-ups. See `audit.md` for the
full movement and environment audit.

- The fight uses the original illustrated sprite. It still lacks the implosion death and
  fire trail on Flame Charge.
- Fire Pools last 5 s instead of the legacy doc's 8 s; pool damage is 8 per
  0.6 s instead of legacy 34 per hit.
- Swipe checks radial reach (2.3 m) and not a 180-degree front arc.
- Boss telegraphs and attacks reuse enemy/pool sounds.
- Bots do not test human dodging, jumping or aiming; no physical gamepad,
  display audio or fullscreen check was done.
