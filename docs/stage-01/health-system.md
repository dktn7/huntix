# Player health and damage system

Branch `feature/player-health`, engine 4.8.stable.official.6b1d9928d.
No file in `art/`, no sprite frame index and no shader parameter was changed.

## What was added

| File | Status | Role |
|---|---|---|
| `health.gd` | new | Reusable health component (class `Health`) |
| `respawn.gd` | new | Death delay and return to the start (class `Respawn`) |
| `tests/health.gd` | new | Headless checks for the component and the scene |
| `tools/capture_health.gd` | new | Saves HUD frames for a visual check |
| `hud.gd` | changed | Health bar under the nameplate, drawn from signals |
| `dabik.gd` | changed | `alive` gate, knockback hook, `reset_state` |
| `city_breach.tscn` | changed | `Health` and `Respawn` nodes under `Dabik` |
| `README.md` | changed | Health test in the verify list |
| `docs/stage-01/hud-health-*.png` | new | Full, damaged and empty HUD frames |

The `Hunter` sprite node, its texture, hframes, vframes, frame numbers, scale,
offset and shader stay as they were. Dabik spawns on frame 24 as before.

## Health component (`health.gd`)

Sits under `Dabik` as a `Node`. Use the same script for enemies later.

Exports:

| Name | Default | Meaning |
|---|---|---|
| `max_health` | `100.0` | Maximum hit points |
| `invulnerability_time` | `0.55` | Seconds of immunity after a hit |
| `starts_full` | `true` | Start at maximum health |

Properties: `current_health`, `is_dead`, `is_invulnerable`,
`invulnerability_left`, `last_source`.

Signals:

| Signal | Arguments | When |
|---|---|---|
| `health_changed` | `current, maximum` | Damage, heal, reset, maximum change |
| `damaged` | `amount, source, knockback` | A hit landed |
| `healed` | `amount` | Health went up |
| `invulnerability_changed` | `active` | Immunity opened or closed |
| `died` | `source` | Health reached zero, once per life |

Functions:

| Function | Returns | Use |
|---|---|---|
| `damage(amount, source = null, knockback = Vector3.ZERO)` | `bool` | Apply a hit. `false` when the hit is dropped |
| `heal(amount)` | `float` | Add health. Returns the health gained |
| `kill(source = null)` | - | Empty health at once, ignoring immunity |
| `reset(value = -1.0)` | - | Full health and no immunity, or the given value |
| `set_health(value)` | - | Set health for saves and tests |
| `set_max_health(value, keep_ratio = false)` | - | Change the maximum and clamp current |
| `ratio()` | `float` | Current health from 0 to 1 |
| `tick(delta)` | - | Advance immunity. `_process` calls it |

Rules held by the component:

- Health never passes the maximum and never drops below zero.
- A hit during immunity is dropped and returns `false`, so overlapping attacks
  in one frame cannot stack.
- A dead component ignores damage and healing. Only `reset` brings it back.
- `died` fires once per life.

## Death and respawn (`respawn.gd`)

Exports: `respawn_delay` (seconds, default 2.0), `use_start_position`
(default true), `respawn_point`.

Signals: `death_started`, `respawned`.

Functions: `begin()`, `respawn_now()`.

On `Health.died` the component starts the timer. When the timer ends it moves
the actor to the respawn point, calls `actor.reset_state()`, resets health and
emits `respawned`. With `use_start_position` the point is the actor position at
ready.

`dabik.gd` stops all movement input while `alive` is false. `reset_state()`
clears velocity, facing, turn amount, blink time and cooldown.

## HUD

`hud.gd` connects to `health_changed` once and caches the ratio and the text.
`_draw` draws a dark plate with a violet edge under the nameplate, a warm fill
that turns red below half health, and the numbers. The blink bar keeps its
place and colour. Death now shows a `DOWNED` overlay with the respawn
countdown. See [game-flow.md](game-flow.md).

## Integration for the art and audio developer

- Death animation: `$Dabik/Health.died` or `$Dabik/Respawn.death_started`.
- Spawn or revive animation: `$Dabik/Respawn.respawned`.
- Hit reaction and screen shake: `$Dabik/Health.damaged`, which also gives the
  knockback vector. Its length is the push speed.
- Damage feedback and audio: `$Dabik/Health.health_changed`.
- Friendly fire or healing zones: call `health.damage(amount, source, knockback)`
  and `health.heal(amount)`.
- Enemies: add a `Health` node and read the same signals. No player code needed.
- Do not change sprite frames from these signals. The current prototype keeps
  the standing pose during death and respawn.

Knockback is a direction vector. `dabik.gd` copies its `x` and `z` into
velocity, so a length of 6 pushes at 6 units per second before friction.

## Test results

Command, from the project root:

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script tests/health.gd
godot --headless --fixed-fps 60 --script tests/route.gd
godot --headless --fixed-fps 60 --script tests/facing.gd
godot --headless --fixed-fps 60 --script tests/depth.gd
```

| Suite | Result |
|---|---|
| import | 0 errors |
| `tests/health.gd` | 43 pass, exit 0 |
| `tests/route.gd` | 18 pass, exit 0 |
| `tests/facing.gd` | 8 pass, exit 0 |
| `tests/depth.gd` | 44 pass, exit 0 |

Health checks cover the maximum, the zero floor, healing, the immunity window,
overlapping hits, the death signal, reset, the HUD ratio, the input lock, the
respawn delay, the spawn position and movement after the respawn.

Visual check: `docs/stage-01/hud-health-full.png`, `-damaged.png` and
`-empty.png` are frames from the real scene at 1280x720, made with
`tools/capture_health.gd`.

## Unverified

- No physical gamepad was used. The controller path is exercised with injected
  events only.
- Death and respawn have no animation yet. The available sprites and the steps to use them are in [death-respawn-art-task.md](death-respawn-art-task.md).
- `tests/cloud.sh` was not run because `/workspace/huntix-tools` does not exist
  in this environment.
