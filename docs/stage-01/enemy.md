# The first enemy

Branch `feature/enemy`, cut from `feature/attack`.

Note: branch `feature/stage-loop` moved the Brute into `brute.tscn`, removed the
dormant `Brute` node from the scene and made `Stage` spawn it. The behaviour and
the checks below still hold; see `stage-loop.md` for the spawn path and the
tuned values.
Engine 4.8.stable.official.6b1d9928d.
No file in `art/` was changed.

Phase 1 and 2 of the plan. The attack had only a test target, so the stage still
had nothing to fight. This branch adds one enemy that notices the player, walks
to the player, swings, takes damage, dies and returns.

## What was added

| File | Status | Role |
|---|---|---|
| `enemy.gd` | new | Enemy script (class `Enemy`) |
| `city_breach.tscn` | changed | `Brute` node, a capsule body, one enemy type |
| `tests/enemy.gd` | new | 15 headless checks |
| `tools/capture_enemy.gd` | new | Saves a frame with the enemy shown |
| `docs/stage-01/enemy-placeholder.png` | new | Real frame of the placeholder body |
| `README.md` | changed | The new test in the verify list |

The enemy reuses four pieces that already existed. Nothing in `Health`,
`Attack` or `Respawn` was changed.

| Piece | Use on the enemy |
|---|---|
| `Health` | 100 health, the immunity window, `died` |
| `Attack` | The same swing code as the player, set to 8 damage and 1.1 s |
| `Respawn` | Returns the enemy to its spawn point 4 s after death |
| `attack.gd` swing | Finds the player through the `Health` child, as before |

## `Enemy` (`enemy.gd`)

A `CharacterBody3D`. It needs four children: `CollisionShape3D`, `Health`,
`Attack` and `Respawn`. The `Body` mesh is only for the placeholder look.

Exports:

| Name | Default | Meaning |
|---|---|---|
| `speed` | `2.6` | Walking speed toward the player |
| `notice_range` | `9.0` | Distance at which the enemy starts to move |
| `attack_range` | `1.7` | Distance at which it stops and swings |
| `target_path` | `../Dabik` | Path to the player |
| `active` | `false` | Off by default, see below |

Properties: `alive`, `direction`, `target`.

Functions:

| Function | Use |
|---|---|
| `activate(value)` | Show or hide the body, switch its collision, allow or block acting |
| `reset_state()` | Clear state after a respawn. `Respawn` calls it |

The behaviour each physics step:

1. No target, or a dead target: stand still.
2. Player farther than `notice_range`: stand still.
3. Player farther than `attack_range`: walk toward the player at `speed`.
4. Player inside `attack_range`: stop and call `attack.light()`.

While `alive` is false the enemy does not move, and `Attack` refuses to swing,
because it reads `alive` from its owner.

## Why the enemy starts switched off

The enemy is in the main scene, but `active` is `false`. In that state the body
is hidden and its collision is off, so the stage looks and plays as before, and
the movement, facing, depth, health, flow and attack suites see no change.

To see the fight, set `active` to `true` on the `Brute` node in
`city_breach.tscn`, or call `activate(true)` from code, the way
`tests/enemy.gd` and `tools/capture_enemy.gd` do.

This switch is for this phase only. When enemy art and spawning arrive, the
enemy should be switched on by the spawner, not by a flag in the scene.

## Checks run

```sh
godot --headless --import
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
| `tests/enemy.gd` | 15 pass, exit 0 |
| `tests/attack.gd` | 22 pass, exit 0 |
| `tests/health.gd` | 43 pass, exit 0 |
| `tests/route.gd` | exit 0 |
| `tests/facing.gd` | 8 pass, exit 0 |
| `tests/depth.gd` | 44 pass, exit 0 |
| `tests/game_flow.gd` | 21 pass, exit 0 |

`tests/enemy.gd` covers: the enemy finds the player, starts at full health,
walks closer, hurts the player by 8, starts the cooldown, waits outside the
notice range, dies, hides, stops moving, returns at full health and comes back
to its spawn point. The enemy respawn delay is set to 0.5 s in the test.

Frame capture, Mesa llvmpipe, 1280 × 720, dummy audio:

```sh
DISPLAY=:0 godot --path . --audio-driver Dummy --resolution 1280x720 --script tools/capture_enemy.gd
```

`enemy-placeholder.png` comes from that run. I looked at it.

## Unverified

- The body is a plain violet capsule. It is a placeholder, not a design, and it
  is not a sprite.
- No physical gamepad.
- One enemy only. No waves, no spawn points, no enemy types, no boss.
- The player cannot win or lose anything yet: the fight has no goal or score.
- Enemies do not avoid each other, and there is no path finding.
- `tests/cloud.sh` needs `/workspace/huntix-tools`, which is missing here.
