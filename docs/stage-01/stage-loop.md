# Stage loop

Branch `feature/stage-loop`, cut from `feature/enemy`.
Engine 4.8.stable.official.6b1d9928d.
No file in `art/` was changed.

Phase 3 of the plan. Before this branch the stage had one switched-off enemy and
no goal. Now the stage runs three waves, counts kills and time, ends in a win or
a loss, and shows a result panel. Bot players played it and wrote reviews.

## What was added and changed

| File | Status | Role |
|---|---|---|
| `stage.gd` | new | Class `Stage`: waves, kills, clock, win and loss |
| `brute.tscn` | new | The Brute enemy as its own scene, for spawning |
| `city_breach.tscn` | changed | `Stage` node and four spawn markers; old dormant `Brute` removed |
| `hud.gd` | changed | Wave, kill, time and down plate; result panel |
| `attack.gd` | changed | Skips bodies on the same team |
| `enemy.gd`, `dabik.gd` | changed | One `team` value each |
| `tests/stage.gd` | new | 43 headless checks |
| `tests/enemy.gd` | changed | Instances `brute.tscn`; checks enemies cannot hurt each other |
| `tests/attack.gd`, `health.gd`, `route.gd`, `facing.gd`, `depth.gd`, `game_flow.gd` | changed | Call `Stage.stop()` so each suite sees an empty deck |
| `tools/playtest_bot.gd` | new | Three bot players with written reviews |
| `tools/capture_stage.gd` | new | Saves the wave plate and the clear panel |
| `tools/capture_enemy.gd` | changed | Instances `brute.tscn` |
| `docs/stage-01/stage-wave.png`, `stage-clear.png` | new | Real frames, viewed |
| `docs/stage-01/playtest-*.md` | new | Bot reviews for the three profiles |
| `README.md` | changed | Stage text and the new test |

## Rules

| Rule | Value |
|---|---|
| Waves | 2, 3, 4 enemies (9 in total) |
| Spawn points | Marker3D children of `Stage`: left, right, far left, far right |
| Gap between spawns | 0.6 s |
| Gap between waves | 1.2 s |
| Win | Clear the last wave. The result fires at once |
| Loss | Three downs of the player. One down is one `Respawn.death_started` |
| Restart | R, also after a result |

The stage starts by itself when the scene loads. A suite that measures movement
or health calls `Stage.stop()` on its first physics frame; the stage then removes
its enemies and stops. Note: the title screen added later holds the first start
of the game (see `docs/stage-01/title.md`), so suites now call
`HUD/Title.begin()` on their first frame to release the stage.

## `Stage` (`stage.gd`)

Signals: `wave_started(index, total, count)`, `enemy_spawned(enemy)`,
`enemy_killed(kills)`, `changed`, `finished(won)`.

Values: `state` (`idle`, `running`, `won`, `lost`), `wave`, `kills`, `deaths`,
`elapsed`, `enemies`, `player`. Constants: `WAVES`, `TOTAL`.

Exports: `brute_scene`, `autostart`, `max_deaths` (3), `spawn_gap` (0.6),
`wave_gap` (1.2). Functions: `start()`, `stop()`.

On death an enemy is hidden and freed at once, because the placeholder body has
no death pose. `HUD` caches every shown value from the stage signals, the same
way it reads health.

The result panel shows the title, kills, time and downs, and `R RESTART`. The
plate at the top right shows `WAVE n / 3`, `KILLS n / 9`, `TIME` and
`DOWNS n / 3`.

## Tuning from the bot reviews

The first bot runs lost. All three bots lost every run, and the `aggressive` bot
landed only 28% of its swings. The reviews pointed at one cause: the Brute
inherited the default `Health.invulnerability_time` of 0.55 s, while the
player's light swing recharges in 0.32 s, so every second light hit was ignored.

| Value | Before | After | Why |
|---|---|---|---|
| Brute `invulnerability_time` | 0.55 s (default) | 0.0 s | Light swings are 0.32 s apart; the window ate every second hit |
| Brute `max_health` | 100 | 80 | Six light hits per enemy instead of nine |
| Brute `light_damage` | 8 | 6 | The player took 300 damage before clearing two waves |
| Brute `light_cooldown` | 1.1 s | 1.25 s | Slightly slower return hits |
| Brute `heavy_damage` | 12 | 9 | Follows the light value |

No value of the player changed. The player's health, attack damage, speed and
immunity are the same as on `feature/attack`.

## Bot players

`tools/playtest_bot.gd` drives the real scene with injected keyboard events, the
same path a person uses. It plays until the result panel, tests the pause key,
and writes `docs/stage-01/playtest-<profile>.md`.

```sh
godot --headless --fixed-fps 60 --script tools/playtest_bot.gd -- --profile=aggressive
godot --headless --fixed-fps 60 --script tools/playtest_bot.gd -- --profile=cautious
godot --headless --fixed-fps 60 --script tools/playtest_bot.gd -- --profile=masher
```

| Profile | Play style |
|---|---|
| `aggressive` | Chases the nearest enemy, blinks to close, heavy every third swing |
| `cautious` | Keeps about two units, retreats below 45 health, blinks away, light only |
| `masher` | Random movement, random swings, random jump and blink |

Results after the tuning:

| Profile | Result | Time | Kills | Downs | Hits taken | Swings landed |
|---|---|---|---|---|---|---|
| `aggressive` | STAGE CLEAR | 51.3 s | 9 / 9 | 2 / 3 | 44 | 46 of 87 |
| `cautious` | STAGE CLEAR | 58.5 s | 9 / 9 | 2 / 3 | 37 | 42 of 71 |
| `masher` | STAGE FAILED | 73.5 s | 0 / 9 | 3 / 3 | 51 | 1 of 97 |

Each bot paused the game once for 0.3 s and the player moved 0.00 units while
paused.

What the reviews found:

- **Friendly fire (fixed).** In the first reviews the `masher` bot got a kill
  with zero hits landed. An enemy swing hit another enemy, because `Attack`
  hit every body in the sphere. `Attack` now skips a body with the same `team`
  as the owner. `tests/enemy.gd` checks this.
- **Enemy immunity (fixed).** See the tuning table above.
- **Swings go in the last movement direction (by design, worth knowing).** The
  bots miss when they stand still and swing at an enemy that moved to the side.
  `dabik.gd` sets `direction` only while a movement key is held. A player who
  keeps steering into the enemy lands most swings: `cautious` landed 59%.
- **The first enemy reaches the player before the first kill.** Normal for
  wave 1, which spawns at both ends of the deck.
- **Both close runs end with two downs.** The stage is tight but passable for a
  focused bot; a random masher loses.

## Checks run

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script tests/stage.gd
godot --headless --fixed-fps 60 --script tests/enemy.gd
godot --headless --fixed-fps 60 --script tests/attack.gd
godot --headless --fixed-fps 60 --script tests/health.gd
godot --headless --fixed-fps 60 --script tests/route.gd
godot --headless --fixed-fps 60 --script tests/facing.gd
godot --headless --fixed-fps 60 --script tests/depth.gd
godot --headless --fixed-fps 60 --script tests/game_flow.gd
```

| Suite | Result |
|---|---|
| import | 0 errors |
| `tests/stage.gd` | 43 pass, exit 0 |
| `tests/enemy.gd` | 16 pass, exit 0 |
| `tests/attack.gd` | 22 pass, exit 0 |
| `tests/health.gd` | 43 pass, exit 0 |
| `tests/route.gd` | exit 0 |
| `tests/facing.gd` | 8 pass, exit 0 |
| `tests/depth.gd` | 44 pass, exit 0 |
| `tests/game_flow.gd` | 21 pass, exit 0 |

`tests/stage.gd` covers: the title screen releases the stage, wave 1 spawns two
enemies on markers, spawned enemies are on, target the player, start at full
health and live at the scene root; the HUD shows wave and kills; kills are
counted and removed; waves 2 and 3 spawn after their gaps; the last kill shows
`STAGE CLEAR` with 9 kills and the run time; the time stops; a loaded scene
starts a fresh run; the last allowed down shows `STAGE FAILED`; `R` after a
result starts a new run and clears the panel.

The test sets `max_deaths` to 999 during the win path so the idle test player
does not end the run early, and to 1 for the loss path.

Frame capture, Mesa llvmpipe, 1280 × 720, dummy audio:

```sh
DISPLAY=:0 godot --path . --audio-driver Dummy --resolution 1280x720 --script tools/capture_stage.gd
```

`stage-wave.png` and `stage-clear.png` come from that run. I looked at both.
The capture sets `max_deaths` to 99 for speed, so the down count reads `0 / 99`
in those frames; the real stage shows `0 / 3`.

## Unverified

- The enemies are violet capsules, not art.
- No animation for attack, hit, death or spawn.
- The bots use injected keyboard events, not a physical keyboard or gamepad.
- No physical gamepad.
- The bots are not people. Balance is tuned to them, not to human players.
- `tests/cloud.sh` needs `/workspace/huntix-tools`, which is missing here.
