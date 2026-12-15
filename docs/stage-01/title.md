# Title screen

Branch `feature/title`, cut from `feature/audio` in its own worktree.
Engine 4.8.stable.official.6b1d9928d.
No file in `art/` was changed. No sprite, scale, position or shader was touched.

The game now opens on a title screen. The stage waits behind a paused tree until
the player begins. Enter, Space or gamepad A/Start begins Stage 01. Esc or
gamepad B quits. The title uses the existing HUNTIX wordmark from
`art/huntix-logo-hd.png` and draws everything else in code.

## What was added and changed

| File | Status | Role |
|---|---|---|
| `title.gd` | new | Class `TitleScreen`: draws the title and holds the begin and quit actions |
| `city_breach.tscn` | changed | `Title` Control under `HUD`, after `Overlay`; script ext resource 17 |
| `game_state.gd` | changed | `at_title`, static `begun`, `begin_run()`; holds the tree paused at the first load |
| `tests/title.gd` | new | Headless checks of the title flow with injected key and pad events |
| `tests/*.gd` | changed | Each suite begins the stage on its first scene frame; `tests/audio.gd` wording |
| `tools/playtest_bot.gd` | changed | Presses Enter with a real key event on tick 1 |
| `tools/capture_*.gd` | changed | Begin the stage on their first frame |
| `docs/stage-01/title.md` | new | This note |
| `docs/stage-01/audio.md`, `docs/stage-01/stage-loop.md` | changed | Short notes that the title now holds the first start |
| `README.md` | changed | One sentence on the title; two controls rows; `tests/title.gd` in the verify list |

## Flow

| Step | What happens |
|---|---|
| First scene load | `GameState` finds `../HUD/Title`, sets `Stage.autostart` false, sets `at_title` true and pauses the tree. The title draws over the HUD. No wave is queued and no sound plays |
| Begin | `TitleScreen.begin()` hides the title and calls `GameState.begin_run()`. It clears `at_title`, sets `begun`, unpauses the tree and calls `Stage.start()`. Wave 1 begins and plays the wave tone |
| Pause and restart keys | Ignored while `at_title` is true. After a begin they work as before |
| Restart (R) or another scene load | `GameState.begun` is static, so a reload after the first start skips the title and goes straight into the stage. A new launch shows the title again |
| Quit | `TitleScreen.quit_game()` calls `get_tree().quit()` |

## Actions

| Action | Keyboard | Gamepad | Handler |
|---|---|---|---|
| `title_begin` | Enter, keypad Enter, Space | A, Start | `TitleScreen.begin()` |
| `title_quit` | Esc | B | `TitleScreen.quit_game()` |

The actions are added at runtime by `title.gd` when they are not already in the
`InputMap`.

## Checks run

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script tests/title.gd
godot --headless --fixed-fps 60 --script tests/route.gd
godot --headless --fixed-fps 60 --script tests/facing.gd
godot --headless --fixed-fps 60 --script tests/depth.gd
godot --headless --fixed-fps 60 --script tests/health.gd
godot --headless --fixed-fps 60 --script tests/game_flow.gd
godot --headless --fixed-fps 60 --script tests/attack.gd
godot --headless --fixed-fps 60 --script tests/enemy.gd
godot --headless --fixed-fps 60 --script tests/stage.gd
godot --headless --fixed-fps 60 --script tests/stats.gd
godot --headless --fixed-fps 60 --script tests/upgrades.gd
godot --headless --fixed-fps 60 --script tests/audio.gd
godot --headless --fixed-fps 60 --script tools/playtest_bot.gd -- --profile=aggressive
godot --headless --fixed-fps 60 --script tools/playtest_bot.gd -- --profile=cautious
godot --headless --fixed-fps 60 --script tools/playtest_bot.gd -- --profile=masher
```

Results:

| Suite | Result |
|---|---|
| import | 0 errors |
| `tests/title.gd` | 25 pass, exit 0 |
| `tests/route.gd` | 18 pass, exit 0 |
| `tests/facing.gd` | 8 pass, exit 0 |
| `tests/depth.gd` | 44 pass, exit 0 |
| `tests/health.gd` | 43 pass, exit 0 |
| `tests/game_flow.gd` | 21 pass, exit 0 |
| `tests/attack.gd` | 22 pass, exit 0 |
| `tests/enemy.gd` | 16 pass, exit 0 |
| `tests/stage.gd` | 43 pass, exit 0 |
| `tests/stats.gd` | 49 pass, exit 0 |
| `tests/upgrades.gd` | 70 pass, exit 0 |
| `tests/audio.gd` | 36 pass, exit 0 |
| bot aggressive | STAGE CLEAR, 48.2 s, 9/9 kills, BLADES LV 1 then IRON SKIN LV 1, 30 unspent |
| bot cautious | STAGE CLEAR, 40.1 s, 9/9 kills, IRON SKIN LV 1 then BLADES LV 1, 30 unspent |
| bot masher | STAGE FAILED, 73.5 s, 0 kills, no essence, no upgrades |

`tests/title.gd` runs the real scene headless. It checks: the scene has the
`Title` node; the title holds the tree paused and the stage idle; no wave sound
plays at the title; the title actions exist with Enter, keypad Enter, Space, pad
A, pad Start, Esc and pad B; another key keeps the title screen and the stage
idle; Enter keeps the scene, hides the title, unpauses the game, starts wave 1,
plays the wave sound and leaves the pause panel off; with `GameState.begun`
cleared, a fresh title screen loads paused and silent and pad A hides it,
unpauses the game and starts wave 1; a third fresh title screen loads paused and
pad Start hides it and starts the stage.

The bot presses Enter at tick 1 with a real key event. Its three reports came
out the same as before the title screen was added.

## Unverified

- The title screen was not viewed. No display, Xvfb or screenshot tool was
  available here, so the layout, the text spacing and the cropped wordmark area
  still need a look in the editor or a real run. The headless checks prove the
  flow only.
- Esc and pad B quitting were not pressed in the test, because quitting ends
  the process. Only the bindings were checked.
- Gamepad input was injected; no physical controller was used.
- The exit log prints the existing `WARNING: 2 ObjectDB instances were leaked at
  exit`.
