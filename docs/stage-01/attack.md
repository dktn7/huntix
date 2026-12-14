# Melee attack

Branch `feature/attack`, cut from `feature/game-flow`.
Engine 4.8.stable.official.6b1d9928d.
No file in `art/` was changed. No sprite frame, scale, offset or shader value
was touched.

The stage had movement, blink, health, death, respawn and a pause. It had no
way to hit anything. This branch adds the first combat verb: a fast swing and a
heavy swing that deal damage to any body with a `Health` node.

## What was added

| File | Status | Role |
|---|---|---|
| `attack.gd` | new | Reusable melee attack (class `Attack`) |
| `dabik.gd` | changed | `light` and `heavy` keys, `Attack` node, cooldown reset on respawn |
| `city.gd` | changed | Violet burst on a landed hit |
| `hud.gd` | changed | Key prompt names the two attack keys |
| `city_breach.tscn` | changed | `Attack` node under `Dabik` |
| `tests/attack.gd` | new | 22 headless checks |
| `tools/capture_attack.gd` | new | Saves a frame with a landed hit |
| `docs/stage-01/attack-hit.png` | new | Real frame of a landed hit |
| `README.md` | changed | Keys and the new test in the verify list |

## Keys

| Action | Keyboard | Gamepad |
|---|---|---|
| Light attack | J | X / west |
| Heavy attack | K | Y / north |

The names match the legacy game, which used `LIGHT` and `HEAVY`.

## `Attack` (`attack.gd`)

A `Node` under the fighter. The same script serves an enemy later.

Signals:

| Signal | Arguments | When |
|---|---|---|
| `swung` | `origin, toward, heavy` | A swing started |
| `hit_landed` | `target, damage, at` | A hit reached a live `Health` |
| `ready_changed` | `ready: bool` | The cooldown ended |

Exports:

| Name | Default | Meaning |
|---|---|---|
| `light_damage` | `12.0` | Damage of the fast swing |
| `heavy_damage` | `26.0` | Damage of the heavy swing |
| `light_reach` | `1.9` | Distance to the middle of the light hit sphere |
| `heavy_reach` | `2.4` | Distance for the heavy swing |
| `light_cooldown` | `0.32` | Seconds before the next light swing |
| `heavy_cooldown` | `0.85` | Seconds before the next heavy swing |
| `hit_radius` | `0.8` | Radius of the hit sphere |
| `hit_height` | `1.05` | Height of the hit sphere above the actor origin |
| `light_push` | `4.0` | Knockback speed for a light hit |
| `heavy_push` | `7.0` | Knockback speed for a heavy hit |

Properties: `actor`, `cooldown_left`.

Functions:

| Function | Returns | Use |
|---|---|---|
| `light()` | `bool` | Fast swing. False when blocked |
| `heavy()` | `bool` | Slow swing. False when blocked |
| `swing(damage, reach, cooldown, is_heavy)` | `bool` | Custom swing for a special move |
| `can_attack()` | `bool` | True when the owner is alive and no cooldown runs |
| `clear_cooldown()` | - | Ready now. Used on respawn and in tests |

## How a hit is found

`swing` builds a sphere at the actor position, `hit_height` above the floor,
`reach` in front of the facing direction. It asks the physics space for bodies
in that sphere, skips the owner, and looks for a `Health` child named `Health`.
A live child gets `damage(amount, actor, toward * push)`. The knockback vector
comes from the same system the player already uses.

Two rules follow from that:

- An enemy needs a body with a `Health` child named `Health`. No other setup.
- Call a swing from `_physics_process`. A shape query outside the physics step
  finds no bodies, so a swing from `_process` reads as a miss.

The owner needs a `direction` Vector3 and an `alive` bool. Both are optional: a
node without them can always swing, and the swing goes right.

## Presentation

`city.gd` connects `hit_landed` and draws a short violet burst at the hit point.
That burst is made from a mesh and a gradient at run time. It is not an image
file, and it will stay useful after the real hit art arrives.

The pose stays standing during a swing. Attack frames belong to the art task,
in the same way as the death frames. See
[death-respawn-art-task.md](death-respawn-art-task.md) for that hand-off.

## Checks run

```sh
godot --headless --import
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
| `tests/attack.gd` | 22 pass, exit 0 |
| `tests/health.gd` | 43 pass, exit 0 |
| `tests/route.gd` | exit 0 |
| `tests/facing.gd` | 8 pass, exit 0 |
| `tests/depth.gd` | 44 pass, exit 0 |
| `tests/game_flow.gd` | 21 pass, exit 0 |

`tests/attack.gd` builds a plain body with a `Health` child, the same shape an
enemy will have. It checks the light and heavy damage, the cooldown, a miss at
range, a dead target, a downed owner, the two signals, and that the attack works
again after the respawn state. The dummy uses `invulnerability_time = 0.0`, so
the immunity window does not hide a hit.

Frame capture, Mesa llvmpipe, 1280 × 720, dummy audio:

```sh
DISPLAY=:0 godot --path . --audio-driver Dummy --resolution 1280x720 --script tools/capture_attack.gd
```

I looked at `attack-hit.png`. The target lost 12 health, the violet burst shows
at chest height in front of Dabik, and the bottom prompt reads `J Light` and
`K Heavy`.

## Unverified

- No attack animation. Dabik stays in the standing pose during a swing.
- No physical gamepad. The X and Y buttons are bound but not pressed on real
  hardware.
- Nothing in the stage has a `Health` node except the player, so there is no
  enemy to fight yet. The test target is the proof that a hit works.
- One capture run printed `swing false` right after a script edit and an import
  in the same shell. Three runs after that printed `swing true` and 12 damage.
  The cause is not known.
- `tests/cloud.sh` needs `/workspace/huntix-tools`, which is missing here.
