# Stage flow: pause, restart and the downed overlay

Branch `feature/game-flow`, cut from `feature/player-health`.
Engine 4.8.stable.official.6b1d9928d. No file in `art/` was changed and no
sprite frame or shader value was touched.

Before this, the health system worked but the player could not see it. Death
and respawn only existed in a test. This branch adds the small flow that makes
the stage playable by hand:

- Esc pauses the game and shows a panel. Esc again resumes.
- R loads the stage again from full health.
- While Dabik is down, the screen dims and shows `DOWNED` with the seconds
  until he returns.
- A small hint in the bottom right names the two keys.

## What was added

| File | Status | Role |
|---|---|---|
| `game_state.gd` | new | Pause and restart node (class `GameState`) |
| `hud.gd` | changed | Downed overlay, pause panel, key hint |
| `city_breach.tscn` | changed | `GameState` node, HUD keeps running during a pause |
| `tests/game_flow.gd` | new | 21 headless checks |
| `tools/capture_flow.gd` | new | Saves the frame for the two panels |
| `docs/stage-01/hud-paused.png` | new | The pause panel in the real scene |
| `docs/stage-01/hud-downed.png` | new | The downed overlay in the real scene |
| `README.md` | changed | Keys and the new test in the verify list |

## `GameState` (`game_state.gd`)

A `Node` child of the scene root, next to `Dabik`. It has
`process_mode = ALWAYS` in the scene, so input still arrives while the tree is
paused.

Signals:

| Signal | Arguments | When |
|---|---|---|
| `paused_changed` | `paused: bool` | The pause state changed |
| `restart_requested` | - | A restart was asked for, before the reload |

Properties: `paused`.

Functions:

| Function | Use |
|---|---|
| `toggle_pause()` | Flip the pause state. Bound to Esc, P and Start |
| `set_paused(value)` | Set the state. Emits `paused_changed` only on a change |
| `restart()` | Clear the pause and load the stage again. Bound to R and Back |

Keys are added at run time, the same way `dabik.gd` adds its movement keys, so
`project.godot` stays as it was.

The restart is deferred. The scene is not freed in the middle of the key event.

## HUD

The overlay reads the same signals as before, plus the respawn timer:

- `Respawn.death_started` sets `downed` and shows the overlay.
- `_process` copies `Respawn.time_left` into `downed_left`, so the countdown
  moves without a new timer.
- `Respawn.respawned` clears the overlay.
- `GameState.paused_changed` sets `paused` for the panel.

The dim is drawn before the plates, so the nameplate, the health bar and the
numbers stay readable under it. The centered text is drawn last.
With 0 health the bar is empty and the plate shows, which is the state in
`hud-downed.png`.

## Checks run

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script tests/game_flow.gd
godot --headless --fixed-fps 60 --script tests/health.gd
godot --headless --fixed-fps 60 --script tests/route.gd
godot --headless --fixed-fps 60 --script tests/facing.gd
godot --headless --fixed-fps 60 --script tests/depth.gd
```

| Suite | Result |
|---|---|
| import | 0 errors |
| `tests/game_flow.gd` | 21 pass, exit 0 |
| `tests/health.gd` | 43 pass, exit 0 |
| `tests/route.gd` | exit 0 |
| `tests/facing.gd` | 8 pass, exit 0 |
| `tests/depth.gd` | 44 pass, exit 0 |

`tests/game_flow.gd` covers the two actions, the pause node staying active, the
frozen player while paused, movement after the resume, the pause panel on the
HUD, the downed overlay, the countdown, the clear after respawn, and a restart
that loads a new scene at full health.

The frame capture ran on Mesa llvmpipe at 1280 × 720 with dummy audio:

```sh
DISPLAY=:0 godot --path . --audio-driver Dummy --resolution 1280x720 --script tools/capture_flow.gd
```

`hud-paused.png` and `hud-downed.png` come from that run. I looked at both.
The pause panel is centered, the countdown read `4.1` with a 5 s delay, and the
health bar stayed visible at full health under the pause dim.

## Unverified

- No physical gamepad. The Start and Back buttons are bound but not pressed on
  real hardware.
- The pause and restart keys were pressed with injected key events in the test
  and with a direct call in the capture. I did not press them by hand.
- A restart during a pause was not tested.
- `tests/cloud.sh` needs `/workspace/huntix-tools`, which is missing here.
