# Run stats

Branch `feature/run-stats`, cut from `feature/stage-loop`.
Engine 4.8.stable.official.6b1d9928d.
No file in `art/` was changed. No sprite, scale, position or shader was touched.

Phase 4 of the plan. Before this branch the result panel showed kills, time and
downs only. Now one object holds the numbers of the run: kills, downs, damage
dealt, damage taken and time. The result panel shows all of them.

## What was added and changed

| File | Status | Role |
|---|---|---|
| `run_stats.gd` | new | Class `RunStats`: one record of the numbers of a run |
| `stage.gd` | changed | Resets, feeds and exposes the record |
| `city_breach.tscn` | changed | `Stats` node under `Stage` |
| `hud.gd` | changed | Result panel shows `DAMAGE DEALT` and `DAMAGE TAKEN`; panel is taller |
| `tests/stats.gd` | new | Headless checks for the record and the panel |
| `tests/stage.gd` | changed | Panel line count 3 → 5, because of the two new lines |
| `docs/stage-01/stage-clear.png` | changed | New frame with the five-line result panel, viewed |
| `README.md` | changed | Result text and the new test in the verify list |

## `RunStats` (`run_stats.gd`)

A `Node` named `Stats` under `Stage`. It holds no rules and changes nothing in
the fight. `Stage` still decides the win and the loss from `Stage.kills` and
`Stage.deaths`; the record mirrors the numbers for the result panel and for a
future scoreboard.

| Value | Start | Meaning |
|---|---|---|
| `kills` | 0 | Enemies killed in this run |
| `downs` | 0 | Times the player went down in this run |
| `damage_dealt` | 0.0 | Health removed from enemies by hits |
| `damage_taken` | 0.0 | Health removed from the player by hits |
| `elapsed` | 0.0 | Run time in seconds, copied from `Stage.elapsed` |

Signal: `changed`, emitted when kills, downs or damage change. Time does not
emit; the stage already emits `changed` once per second.

Functions: `reset()`, `add_kill()`, `add_down()`,
`add_damage_dealt(amount)`, `add_damage_taken(amount)`.

## How the record is fed

| Event | Source | Record |
|---|---|---|
| Run starts or stops | `Stage.start()`, `Stage.stop()` | `reset()` |
| Clock advances | `Stage._physics_process` | `elapsed = Stage.elapsed` |
| An enemy is hit | `enemy.health.damaged` | `add_damage_dealt(dealt)` |
| The player is hit | `player.health.damaged` | `add_damage_taken(dealt)` |
| An enemy dies | `Stage._on_enemy_died` | `add_kill()` |
| The player goes down | `Stage._on_player_down` | `add_down()` |

Two rules follow from the signal sources:

- Only landed damage counts. A miss, a blocked hit during the immunity window
  and a swing at a dead body emit no `damaged` signal.
- `Health.kill()` emits `died` only, not `damaged`. Enemies killed that way
  count as kills, and add no damage dealt. In the game an enemy dies from hits,
  so this only matters to tests and capture tools.

When `Stage` has no `Stats` child, `Stage.stats` is null and the stage runs as
before. HUD shows `0` for both damage lines in that case.

## Result panel

The panel now shows five lines: kills, time, downs, damage dealt and damage
taken. `R RESTART` stays at the bottom. The panel height went from 178 to 222
pixels. The top-right plate is unchanged; it still shows wave, kills, time and
downs. Phase 5 (see [essence.md](essence.md)) adds a sixth line, `ESSENCE`, and
raises the panel to 244 pixels.

## Checks run

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script tests/stats.gd
godot --headless --fixed-fps 60 --script tests/stage.gd
godot --headless --fixed-fps 60 --script tests/enemy.gd
godot --headless --fixed-fps 60 --script tests/attack.gd
godot --headless --fixed-fps 60 --script tests/health.gd
godot --headless --fixed-fps 60 --script tests/route.gd
godot --headless --fixed-fps 60 --script tests/facing.gd
godot --headless --fixed-fps 60 --script tests/depth.gd
godot --headless --fixed-fps 60 --script tests/game_flow.gd
```

Results:

| Suite | Result |
|---|---|
| import | 0 errors |
| `tests/stats.gd` | 43 pass, exit 0 |
| `tests/stage.gd` | 43 pass, exit 0 |
| `tests/enemy.gd` | 16 pass, exit 0 |
| `tests/attack.gd` | 22 pass, exit 0 |
| `tests/health.gd` | 43 pass, exit 0 |
| `tests/route.gd` | exit 0 |
| `tests/facing.gd` | 8 pass, exit 0 |
| `tests/depth.gd` | 44 pass, exit 0 |
| `tests/game_flow.gd` | 21 pass, exit 0 |

`tests/stats.gd`
uses real `Health.damage` calls on the spawned enemies and on the player, with
enemy physics frozen so the numbers are exact. It checks: the record starts at
zero, damage dealt and damage taken are counted per hit, two hits add up, kills
count on each wave, full removals count, time copies the stage clock and stops
with the result, the panel shows `DAMAGE DEALT 720` and `DAMAGE TAKEN 15`,
`reset()` clears every value, a loaded scene starts a fresh record, a down is
counted, and `R` after a result starts a fresh run with an empty panel.

Frame capture, Mesa llvmpipe, 1280 × 720, dummy audio:

```sh
DISPLAY=:0 godot --path . --audio-driver Dummy --resolution 1280x720 --script tools/capture_stage.gd
```

`stage-clear.png` was taken again from that run and I looked at it. The panel
shows `KILLS 9 / 9`, `TIME 0:03`, `DOWNS 0 / 99`, `DAMAGE DEALT 12`,
`DAMAGE TAKEN 6` and `R RESTART`, with room below the last line. The damage
values come from a real swing and a real enemy hit during the capture. The
capture sets `max_deaths` to 99 for speed, so the down count reads `0 / 99`;
the real stage shows `0 / 3`.

## Unverified

- The panel title, lines and restart hint still use the default font. Long
  numbers widen the text only; the panel is fixed at 460 pixels wide.
- No new session or history file exists yet. The record is kept in memory for
  one run and resets on restart.
- Damage dealt counts every hurt an enemy takes. That is correct only while the
  player is the only one who can hurt an enemy, which is true today.
