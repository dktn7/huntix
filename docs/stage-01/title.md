# Legacy screens in Stage 01

Branch `feature/legacy-screens`, cut from `feature/title` in its own worktree.
Engine 4.8.stable.official.6b1d9928d.
No existing file in `art/` was changed. No sprite, scale, position or shader was
touched.

Stage 01 now uses the legacy HUNTIX screens and the art curated for them, adapted
to what the game has now (solo only, one stage, no hub, shop or credits yet):

- **Title screen** from legacy `src/screens/TitleScreen.js`: the
  `title-bg.jpeg` city art, the futuristic HUNTIX wordmark, the lore tagline
  ("The Gate is open. The Hunt has no end."), the subtitle, the pulsing rift,
  floor glow, rising embers and the version badge. The menu has the rows that
  work in this build: **Enter the Hunt**, **Settings** and **Quit**. Settings
  opens the shared settings card (see `docs/stage-01/save-settings.md`). Co-op
  and Credits are left out until those screens exist.
- **Wave banners** keep the legacy `src/screens/ZoneScreen.js` (`_flashWave`)
  timing (pop in, hold, fade out over 1.9 s), but use a HUD-style text plate
  instead of the `ui-wave-N.jpeg` art. The art is black-box lettering that does
  not fit the overpass scene. The plate shows `STAGE 01  /  CITY BREACH`,
  `WAVE 1` to `WAVE 3` and `OF 3 WAVES`, with the HUD dark plate, violet edge
  and gold title, placed above the hunter so it does not cover him.
- **Result screens** keep the legacy `src/screens/EndScreen.js` flow, but use
  text over the live scene instead of the black-box and full-screen art. On a
  clear, dimmed scene shows a `ZONE CLEAR` splash (kicker, gold title, violet
  rules, `ALL WAVES CLEARED`) that pops in, holds 2 s, fades out, and the run
  summary panel fades in. On a loss, the scene dims dark red and the summary
  panel shows `STAGE FAILED` at once. The panel keeps the Stage 01 wording
  (`STAGE CLEAR` / `STAGE FAILED`) and its six stat lines.
- **Pause background** from legacy `src/gameplay/PauseMenu.js`: `bg-pause.jpeg`
  backs the legacy pause menu added in `pause_menu.gd` (see
  `docs/stage-01/pause.md`).

## Files

| File | Status | Role |
|---|---|---|
| `art/ui/title-bg.jpeg`, `art/ui/huntix-logo-futuristic.png` | new | Legacy title art (copied from `huntix-legacy` revision `b02d573`) |
| `art/ui/bg-pause.jpeg` | new | Legacy pause background |
| `title.gd` | rewritten | Draws the legacy title layout with the art and keeps the begin, Settings and quit actions |
| `wave_banner.gd` | new | Draws the HUD-style wave plate on `Stage.wave_started` |
| `hud.gd` | changed | Text Zone Clear splash, Stage Failed panel and HUD-matched result dim |
| `city_breach.tscn` | changed | `WaveBanner` Control under `HUD`, before `Title`; script ext resource 18 |
| `tests/title.gd` | changed | Adds menu Up/Down checks, the three-row menu check and the wave banner check |
| `docs/stage-01/title.md` | changed | This note |
| `README.md` | changed | One sentence on the legacy screens |

The legacy wave and result art (`ui-wave-1.jpeg` to `ui-wave-3.jpeg`,
`ui-zone-clear.jpeg`, `ui-mission-failed.jpeg`, `bg-game-over.jpeg`) was removed
from `art/ui/`. It is still in `huntix-legacy` revision `b02d573` if needed again.

`game_state.gd` and `title.gd` keep the same flow as before: on the first scene
load the tree stays paused at the title, `GameState.begin_run()` clears the hold
and starts wave 1, and `GameState.begun` makes a restart skip the title.

## Controls

| Action | Keyboard | Gamepad | Handler |
|---|---|---|---|
| Move menu / confirm | Up/Down or W/S | D-pad up/down | `TitleScreen._move()` |
| Enter the Hunt | Enter, keypad Enter, Space, Z | A, Start | `TitleScreen.begin()` |
| Settings | Enter, Space or Z on the Settings row | A or Start | `TitleScreen._confirm()` opens `SettingsMenu` |
| Quit | Esc | B | `TitleScreen.quit_game()` |
| Restart on the result screen | R | Back | `GameState.restart()` |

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
| `tests/title.gd` | 30 pass, exit 0 |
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
| bot aggressive | STAGE CLEAR, 48.2 s, 9/9 kills |
| bot cautious | STAGE CLEAR, 40.1 s, 9/9 kills |
| bot masher | STAGE FAILED, 73.5 s, 0 kills |

`tests/title.gd` runs the real scene headless. It checks: the scene has the
`Title` and `WaveBanner` nodes; the title holds the tree paused and the stage
idle; no wave sound plays at the title; the wave banner waits hidden; the menu
has three rows and starts on Enter the Hunt; the title actions exist with Enter,
keypad Enter, Space, pad A, pad Start, Esc and pad B; another key keeps the
title screen and the stage idle; Down moves to Settings without starting the
run; Up returns to Enter the Hunt; Enter keeps the scene, hides the title, unpauses
the game, starts wave 1, plays the wave sound, shows the wave 1 banner and
leaves the pause panel off; with `GameState.begun` cleared, a fresh title screen loads
paused and silent and pad A hides it, unpauses the game and starts wave 1; a
third fresh title screen loads paused and pad Start hides it and starts the
stage.

## Visual check

Rendered 1280x720 frames were captured with the Godot OpenGL compatibility
renderer on the WSLg display (`DISPLAY=:0`, software llvmpipe) and inspected.

The first check looked at the legacy title, wave 1 banner, Zone Clear splash
and summary, Mission Failed screen, and the pause screens. It found that the
title floor glow crossed the QUIT row, so the glow moved up to 64.5% of the
screen height, between the subtitle and the menu.

The second check replaced the in-game legacy art with text that matches the
scene and HUD, and inspected wave banners 1, 2 and 3, the Zone Clear splash,
the Stage Clear panel and the Stage Failed panel. The wave plate sits above the
hunter's head, the splash sits above him, and the failure dim keeps the city
visible. A later pass with the settings card checked the three-row title and the
settings card over the title (see `docs/stage-01/save-settings.md`).

## Unverified

- Esc and pad B quitting were not pressed in the test, because quitting ends
  the process. Only the bindings were checked.
- The menu Quit row was not confirmed in the test for the same reason.
- Animations were checked as still frames and one encoded replay, not watched
  through every fade in real time.
- Gamepad input was injected; no physical controller was used.
- The legacy web fonts (Rajdhani, Inter, Courier New) are not bundled in either
  repo, so the screens use the project fallback font.
