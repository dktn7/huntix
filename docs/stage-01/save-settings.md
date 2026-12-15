# Save and settings

Branch `feat/save-settings`, cut from `origin/dev` (`f1b4748`) in its own
worktree. Engine 4.8.stable.official.6b1d9928d.

Stage 01 now keeps a local save file with the player's settings and best run
records, and a Settings card opens from the title screen and the pause menu.

## Save file

`SaveData` (`save_data.gd`) reads and writes a `ConfigFile` at
`user://save.cfg`. Every change is written at once. Headless runs (tests and
bots) use `user://save_headless.cfg` instead, so they never touch a player's
save. A test can also set `SaveData.path` to its own file.

| Section | Key | Default | Meaning |
|---|---|---|---|
| `settings` | `volume` | `0.8` | Master bus volume, 0 to 1, steps of 0.1 |
| `settings` | `fullscreen` | `false` | Fullscreen on or off |
| `records` | `runs` | `0` | Finished runs, wins and losses |
| `records` | `clears` | `0` | Finished runs won |
| `records` | `best_time` | `0.0` | Fastest clear in seconds; 0 means no clear yet |
| `records` | `best_kills` | `0` | Most kills in one run |
| `records` | `best_essence` | `0` | Most essence earned in one run |

When no file exists, the defaults load and nothing is written until the first
change or finished run. Values are clamped on load. `GameState._ready()` loads
the save and applies the settings; `Stage.finished` calls
`SaveData.record_run()`, which counts the run and updates the best time, kills
and essence. Volume is applied to the Master bus in dB and muted at 0.
Fullscreen calls `DisplayServer.window_set_mode()` and is skipped on the
headless display server.

## Settings card

`SettingsMenu` (`settings_menu.gd`) is a modal card under `HUD`, last in the
tree so it draws above the title and the pause menu. It works while the tree is
paused and takes every key and pad button press before the screen behind it.

Rows: **VOLUME** (`0%` to `100%` with a bar) and **FULLSCREEN** (`ON` / `OFF`).
Left and Right change the selected row; Enter toggles fullscreen; Up and Down
move. Esc, P or pad B closes the card. Closing returns to the title screen or
the pause menu behind it; it never resumes, starts or quits by itself.

Title menu: **Enter the Hunt**, **Settings**, **Quit**. Pause menu: **Resume**,
**Run Stats**, **Controls**, **Settings**, **Quit to Title**. Run Stats adds a
**RECORDS** section under the live run cards: CLEARS, BEST TIME, MOST KILLS and
MOST ESSENCE, with `-` when a value is still empty.

## Files

| File | Status | Role |
|---|---|---|
| `save_data.gd`, `save_data.gd.uid` | new | `SaveData` static class: load, save, settings, records |
| `settings_menu.gd`, `settings_menu.gd.uid` | new | `SettingsMenu` Control: modal settings card and input |
| `title.gd` | changed | Adds the Settings row and opens the card |
| `pause_menu.gd` | changed | Adds the Settings row, opens the card, draws the RECORDS section |
| `game_state.gd` | changed | Loads and applies settings on ready; records finished runs |
| `city_breach.tscn` | changed | `SettingsMenu` Control under `HUD`, after `Title`; ext resource 20 |
| `tests/settings.gd` | new | Headless save and settings checks |
| `tests/title.gd` | changed | Three-row title menu check |
| `tests/pause.gd` | changed | Down reaches Settings before Quit to Title |
| `docs/stage-01/save-settings.md` | new | This note |
| `docs/stage-01/title.md`, `docs/stage-01/pause.md` | changed | Settings rows, settings card, records and file notes |
| `README.md` | changed | Settings controls, save summary, `tests/settings.gd` in the verify list |

No sprite, shader, art or sound file was changed.

## Controls

| Action | Keyboard | Gamepad | Handler |
|---|---|---|---|
| Open Settings | Enter, Space or Z on the title Settings row; Enter, Space or J on the pause Settings row | A, Start on the title; A on pause | `TitleScreen._confirm()`, `PauseMenu._activate()` |
| Move the settings row | Up/Down or W/S | D-pad up/down | `SettingsMenu._move()` |
| Change the selected setting | Left/Right or A/D | D-pad left/right | `SettingsMenu._adjust()` |
| Toggle fullscreen | Enter, keypad Enter, Space or J on FULLSCREEN | A | `SettingsMenu._confirm()` |
| Close Settings | Esc or P | B | `SettingsMenu.close()` |

## Checks run

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script tests/settings.gd
godot --headless --fixed-fps 60 --script tests/pause.gd
godot --headless --fixed-fps 60 --script tests/title.gd
godot --headless --fixed-fps 60 --script tests/game_flow.gd
godot --headless --fixed-fps 60 --script tests/stage.gd
godot --headless --fixed-fps 60 --script tests/stats.gd
godot --headless --fixed-fps 60 --script tests/upgrades.gd
godot --headless --fixed-fps 60 --script tests/health.gd
godot --headless --fixed-fps 60 --script tests/attack.gd
godot --headless --fixed-fps 60 --script tests/enemy.gd
godot --headless --fixed-fps 60 --script tests/enemy_ai.gd
godot --headless --fixed-fps 60 --script tests/facing.gd
godot --headless --fixed-fps 60 --script tests/depth.gd
godot --headless --fixed-fps 60 --script tests/route.gd
godot --headless --fixed-fps 60 --script tests/audio.gd
godot --headless --fixed-fps 60 --script tools/playtest_bot.gd -- --profile=aggressive
godot --headless --fixed-fps 60 --script tools/playtest_bot.gd -- --profile=cautious
godot --headless --fixed-fps 60 --script tools/playtest_bot.gd -- --profile=masher
```

Results:

| Suite | Result |
|---|---|
| import | 0 errors |
| `tests/settings.gd` | 44 pass, exit 0 |
| `tests/pause.gd` | 20 pass, exit 0 |
| `tests/title.gd` | 30 pass, exit 0 |
| `tests/game_flow.gd` | 21 pass, exit 0 |
| `tests/stage.gd` | 43 pass, exit 0 |
| `tests/stats.gd` | 49 pass, exit 0 |
| `tests/upgrades.gd` | 70 pass, exit 0 |
| `tests/health.gd` | 43 pass, exit 0 |
| `tests/attack.gd` | 22 pass, exit 0 |
| `tests/enemy.gd` | 18 pass, exit 0 |
| `tests/enemy_ai.gd` | 26 pass, exit 0 |
| `tests/facing.gd` | 8 pass, exit 0 |
| `tests/depth.gd` | 44 pass, exit 0 |
| `tests/route.gd` | 18 pass, exit 0 |
| `tests/audio.gd` | 36 pass, exit 0 |
| bot aggressive | STAGE CLEAR, 43.6 s, 11/11 kills |
| bot cautious | STAGE CLEAR, 46.6 s, 11/11 kills |
| bot masher | STAGE FAILED, 63.6 s, 0 kills |

`tests/settings.gd` runs the real scene headless with an isolated save file. It
checks: the SettingsMenu node and all settings actions exist; the default
volume and records load and the Master bus gets the default level; the title
menu has Enter the Hunt, Settings and Quit; Down and Enter open Settings on
Volume with the title and stage on hold; Left/Right change the volume by 10%,
apply it to the Master bus and write the file; Down, Enter and Left toggle
Fullscreen and save it; Up returns to Volume; two Left presses reach 60%; pad B
closes the card without quitting and returns to the title; a fresh
`SaveData.load_save()` reads the saved volume and fullscreen; Up and Enter start
the run; Esc opens the pause menu; Down reaches Settings; Enter opens the card
over the pause menu without resuming or clearing the panel; Left saves 50%; P
closes the card and keeps the run paused; Esc then resumes; a stage clear adds a
run and a clear with the time, kills and essence to the file; Run Stats reads
the saved records; losses count as runs and do not add clears or replace the
best time; best kills and essence survive across wins and losses; a fresh load
reads the records and settings; volume 0 mutes the Master bus and 100% restores
0 dB; the test file is removed.

## Visual check

Rendered 1280x720 frames were captured with the Godot OpenGL compatibility
renderer on the WSLg display (`DISPLAY=:0`, software llvmpipe) and inspected:
the three-row title screen, the Settings card over the title at the default 80%
volume, the card after setting 60% volume and Fullscreen ON with the Fullscreen
row selected, the five-row pause menu, the Settings card over the pause menu,
and Run Stats with the RECORDS section (3 clears, best time 0:25, 11 kills, 110
essence). Labels, bars, values and the records cards fit inside their panels.

The window mode call was checked under `xvfb-run` on the X11 display server:
`window_set_mode(FULLSCREEN)` read back mode 3 and `WINDOW_MODE_WINDOWED` read
back mode 0.

## Unverified

- Audio level was checked by bus dB and mute state, not by ear.
- Fullscreen was checked on the virtual X11 display, not on the owner's real
  monitor.
- Save persistence was checked with `SaveData.load_save()` and a fresh scene
  load, not by closing and reopening the game process.
- Gamepad input was injected; no physical controller was used.
- The mouse is not used; the menus stay keyboard and gamepad only.
