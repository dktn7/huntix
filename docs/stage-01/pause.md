# Pause menu

Branch `feat/pause-menu`, cut from `origin/dev` in its own worktree.
Engine 4.8.stable.official.6b1d98d.

The pause screen now uses the legacy `PauseMenu.js` layout and the curated
`bg-pause.jpeg` art, adapted to the solo Stage 01 build:

- Left panel: `PAUSED`, `THE HUNT WAITS FOR YOUR COMMAND`, and six menu rows:
  **Resume**, **Run Stats**, **Controls**, **Settings**, **Abandon Run**, **Quit to Title**.
- Right panel: opens the run stats or the controls sheet. Resume does not need
  it; Run Stats and Controls toggle their sheet. Run Stats shows the live run
  cards and a **RECORDS** section read from the save file.
- Settings opens the shared settings card over the pause screen (see
  `docs/stage-01/save-settings.md`).
- Quit to Title asks for a Yes/No confirm (default No), then reloads the scene
  at the title screen with `GameState.begun` cleared.
- Abandon Run asks for its own Yes/No confirm (default No, copy "Abandon Run?" /
  "End this run and return to the title? Current zone progress will reset."). It
  emits `run_abandoned` and then reloads the scene at the title screen with a
  fresh run. The solo build has no Hunter Hub, so Abandon Run ends at the title
  like Quit to Title; the legacy hub destination is the only difference.

Left out until those screens exist: hub context, co-op quick pause,
key rebinding and the legacy web fonts. The controls sheet shows the current
keyboard and gamepad bindings as a fixed table.

## Files

| File | Status | Role |
|---|---|---|
| `pause_menu.gd` | new | `PauseMenu` Control: draws the legacy layout, handles the menu input, both confirms (Abandon Run and Quit to Title) and the Settings row; Run Stats adds the saved records |
| `game_state.gd` | changed | Delegates the pause key to the open menu first; adds `quit_to_title()` |
| `hud.gd` | changed | Drops the old simple PAUSED text and background; keeps the `paused` flag for tests |
| `city_breach.tscn` | changed | `PauseMenu` Control under `HUD`, after `WaveBanner` and before `Title`; script ext resource 19; `SettingsMenu` last under `HUD`, script ext resource 20 |
| `tests/pause.gd` | new | Headless checks of the pause menu flow, including Abandon Run and Quit to Title |
| `tools/capture_pause.gd` | new | Renders the Abandon Run row and confirm for the visual check |
| `docs/stage-01/pause.md` | new | This note |
| `docs/stage-01/title.md` | changed | Pause background note now points to `pause_menu.gd` |
| `README.md` | changed | Pause menu controls and `tests/pause.gd` in the verify list |

## Controls

| Action | Keyboard | Gamepad | Handler |
|---|---|---|---|
| Open pause | Esc or P | Start | `GameState.toggle_pause()` |
| Move menu | Up/Down or W/S | D-pad up/down | `PauseMenu._move()` |
| Confirm / toggle sheet / open Settings / start Abandon Run or Quit to Title confirm | Enter, keypad Enter, Space or J | A | `PauseMenu._activate()` |
| Switch Yes/No on either confirm | Left/Right, Up/Down, A/D or W/S | D-pad | `PauseMenu._unhandled_input()` |
| Close sheet or confirm, else resume | Esc or P | B, Start | `PauseMenu.handle_back()` |
| Restart during pause | R | Back | `GameState.restart()` |

While a sheet or either confirm is open, Esc or pad B closes it and keeps the
run paused. At the menu root, Esc, P or Start resumes the run. Run Stats reads
the live `Stage`, `RunStats` and `Essence` values. Both Abandon Run and Quit to
Title call `GameState.quit_to_title()`, which clears `begun`, unpauses and
reloads the scene, so the title screen shows again. `confirm_title()` and
`confirm_message()` return the copy of the open confirm.

## Checks run

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script tests/pause.gd
godot --headless --fixed-fps 60 --script tests/route.gd
godot --headless --fixed-fps 60 --script tests/facing.gd
godot --headless --fixed-fps 60 --script tests/depth.gd
godot --headless --fixed-fps 60 --script tests/health.gd
godot --headless --fixed-fps 60 --script tests/game_flow.gd
godot --headless --fixed-fps 60 --script tests/title.gd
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
| `tests/pause.gd` | 27 pass, exit 0 |
| `tests/route.gd` | 18 pass, exit 0 |
| `tests/facing.gd` | 8 pass, exit 0 |
| `tests/depth.gd` | 44 pass, exit 0 |
| `tests/health.gd` | 43 pass, exit 0 |
| `tests/game_flow.gd` | 21 pass, exit 0 |
| `tests/title.gd` | 30 pass, exit 0 |
| `tests/attack.gd` | 22 pass, exit 0 |
| `tests/enemy.gd` | 16 pass, exit 0 |
| `tests/stage.gd` | 43 pass, exit 0 |
| `tests/stats.gd` | 49 pass, exit 0 |
| `tests/upgrades.gd` | 70 pass, exit 0 |
| `tests/audio.gd` | 36 pass, exit 0 |
| bot aggressive | STAGE CLEAR, 48.2 s, 9/9 kills |
| bot cautious | STAGE CLEAR, 40.1 s, 9/9 kills |
| bot masher | STAGE FAILED, 73.5 s, 0 kills |

`tests/pause.gd` checks: the scene has the `PauseMenu` node; it starts closed;
the menu actions exist; Esc pauses the game, the tree and the HUD and opens the
menu on Resume; Down reaches Run Stats and Enter opens the stats sheet without
resuming; pad B closes the sheet first; Controls opens the controls sheet; Esc
closes that sheet and a second Esc resumes; a second open starts on Resume and
Down reaches Quit to Title; the confirm starts on No, Left moves to Yes, Enter
reloads at the title screen with `GameState.begun` cleared, the pause menu
closed, the stage idle and the title holding the tree. Down passes Settings and
Abandon Run before Quit to Title; Quit to Title asks for a confirm with its own
copy and No selected, Esc closes that confirm and keeps the run paused, Up
returns to Abandon Run, which asks with its own copy and No selected, Left moves
to Yes, and Enter emits `run_abandoned` and reloads at the title screen with
`GameState.begun` cleared, the stage idle and the title holding the tree; the
Settings card itself is checked in `tests/settings.gd`.

`tests/settings.gd` also covers the Settings row: Enter opens the card with the
run paused and the pause menu behind it, Left changes the saved volume, P closes
the card without resuming, and a second Esc resumes the run.

## Visual check

Rendered 1280x720 frames of the pause root, Run Stats, Controls and the Quit to
Title confirm were captured with the Godot OpenGL compatibility renderer on the
WSLg display (`DISPLAY=:0`, software llvmpipe) and inspected. Two fixes came out
of this check: `PauseMenu` now draws after `WaveBanner`, so a wave banner that
is still on screen does not cover the pause menu; and the Yes/No highlight in
the Quit to Title confirm now marks No by default, as the state already did. A
later pass checked the five-row pause menu, the Settings card over it and the
Run Stats records section; see `docs/stage-01/save-settings.md`. The Abandon Run
pass rendered the six-row menu and its confirm with
`tools/capture_pause.gd` (1280 × 720, llvmpipe) and inspected them: the six rows
fit the left panel, the Abandon Run row highlights, and the confirm card shows
"ABANDON RUN?" with the title-screen message and No marked by default. See
[pause-abandon-row.png](pause-abandon-row.png) and
[pause-abandon-confirm.png](pause-abandon-confirm.png).

## Unverified

- Animations were checked as still frames, not watched in motion.
- Gamepad input was injected; no physical controller was used.
- The legacy web fonts are not bundled, so the menu uses the project fallback
  font.
