# Audio pass: music, effects and mix

Branch `feat/audio-pass`, cut from `dev` (`786430b`) in its own worktree.
Engine 4.8.stable.official.6b1d9928d.

The placeholder tones are gone. Stage 01 now plays real WAV files: 19 sound
effects for combat, movement, enemies and menus, plus two seamless music loops
for the title screen and the run. No sprite, shader or file in `art/` was
changed.

## Files

| File | Status | Role |
|---|---|---|
| `tools/build_audio.py` | new | Builds every WAV with no dependencies (`python3 tools/build_audio.py`) |
| `audio/sfx/*.wav`, `audio/sfx/*.import` | new | 19 one-shot sound effects, 16-bit mono 22050 Hz |
| `audio/music/title_music.wav`, `.import` | new | 24 s title loop, 80 BPM |
| `audio/music/combat_music.wav`, `.import` | new | 30 s combat loop, 128 BPM |
| `audio.gd` | changed | Loads the WAVs, runs the `SFX` and `Music` buses, plays music loops, hooks enemy and movement sounds |
| `title.gd` | changed | Menu move, confirm and back sounds |
| `pause_menu.gd` | changed | Menu move, confirm, sheet close, resume and confirm sounds |
| `settings_menu.gd` | changed | Menu move, fullscreen confirm and back sounds |
| `tests/audio.gd` | changed | Checks streams, loops, buses, music state, UI/enemy/movement hooks and all gameplay events |
| `README.md`, this note | changed | Sound summary, rebuild command, checks and results |

The generated `.wav` files are committed, so the game runs without Python.
`tools/build_audio.py` is the source of truth; edit the recipes there and run
it again instead of hand-editing a WAV. The script uses no packages.

## Sound effects (`audio/sfx/`)

`GameAudio.play(id)` plays a sound effect on the next free voice from ten
`AudioStreamPlayer` voices on the `SFX` bus. Unknown ids, music ids and missing
streams return false. `stream_for(id)`, `count_of(id)` and the `played(id)`
signal serve tests and debugging.

| Id | Trigger | Signal |
|---|---|---|
| `swing_light` | Player light swing starts | `Attack.swung` (heavy false) |
| `swing_heavy` | Player heavy swing starts | `Attack.swung` (heavy true) |
| `hit` | Player swing lands on a body | `Attack.hit_landed` |
| `kill` | An enemy dies | `Stage.enemy_killed` |
| `hurt` | The player takes damage | `Health.damaged` (player) |
| `down` | The player goes down | `Respawn.death_started` |
| `upgrade` | An upgrade is bought | `Upgrades.bought` |
| `wave` | A wave starts, including wave 1 | `Stage.wave_started` |
| `win` | The stage is cleared | `Stage.finished` (won) |
| `loss` | The last down ends the run | `Stage.finished` (lost) |
| `step` | Light foot contact while running | `Dabik.ground_contact` (strength 0.25 or less) |
| `land` | Jump landing | `Dabik.ground_contact` (strength above 0.25) |
| `respawn` | The player returns after a down, while the run is live | `Respawn.respawned` |
| `enemy_windup` | An enemy enters its telegraphed wind-up | `Enemy.state_changed` to `TELEGRAPH` |
| `enemy_swing` | A melee enemy attacks | `Enemy.attacked` for grunts and the bruiser |
| `bolt_fire` | A ranged enemy fires a bolt | `Enemy.attacked` for the ranged unit |
| `menu_move` | Menu or setting row/choice moves | Title, Pause and Settings menus |
| `menu_confirm` | A menu row or choice is confirmed | Title, Pause and Settings menus |
| `menu_back` | A menu, sheet or card closes, or the title quits | Title, Pause and Settings menus |

Enemy sounds are connected when `Stage.enemy_spawned` fires, so every spawned
enemy gets its own wind-up and attack hooks. The Audio node still sits before
`Stage` in the scene, so wave 1 is caught.

## Music (`audio/music/`)

| Id | When | Length | Tempo |
|---|---|---|---|
| `title_music` | Title screen, including the Settings card opened from it | 24 s | 80 BPM, D minor pads and bell motif |
| `combat_music` | From Enter the Hunt or a restart until the run ends | 30 s | 128 BPM, kick, snare, hats, bass and arpeggio |

Both WAVs are built as loops: notes and echoes that cross the end are added at
the start, so the last sample meets the first. `GameAudio` duplicates each
stream, sets `loop_mode` to `LOOP_FORWARD`, `loop_begin` to 0 and `loop_end` to
the full length. `play_music(id)` fades a loop up over 0.6 s; `stop_music()`
stops at once.

- Starting from the title unpauses the tree; the Audio node reads that change
  from `GameState.paused_changed` and swaps the title loop for the combat loop.
- A reloaded scene in a live run (restart) starts the combat loop at once. A
  reload that returns to the title starts the title loop.
- The Audio node runs in `PROCESS_MODE_ALWAYS`, so music keeps playing under
  the paused title, pause menu and Settings card. While a live run is paused,
  the music gain moves to 0.35 (about -9 dB), then back to 1 on resume.
- When the stage finishes, the win or loss sting plays and the run music fades
  out over 0.5 s. `music_target` is empty during that fade and `current_music`
  becomes empty when the player stops.
- `music_level()` returns the live linear level from 0 to 1.

## Buses and mix

`GameAudio._ensure_buses()` creates the `SFX` bus (0 dB) and the `Music` bus
(-7 dB) when they are missing and both send to `Master`. The Settings volume
row and its mute still act on `Master`, so they control music and effects
together.

Each effect is normalised to the same peak by the build script, then trimmed
in dB on its player: steps sit at -14 dB, menu ticks at -10 to -6 dB, swings
at -5 to -4 dB, and hits, kills, hurt, wave, win and loss at -3 to -1 dB. The
title loop measures about 7 dB louder than the combat loop at equal peak, so
it plays with a -6 dB track trim. Both loops then sit near the same RMS under
the effects.

Measured from the generated WAVs: `title_music.wav` peaks at 0.80 and RMS
0.252; `combat_music.wav` peaks at 0.84 and RMS 0.113; all sound effects peak
at 0.86 with RMS from 0.17 to 0.33. The boundary between the last and first
sample of each music loop is smaller than normal sample-to-sample moves inside
the files (title 290 of 32768, combat 4032 of 32768 against peaks of 2402 and
13988 inside the loop).

## Checks run

```sh
python3 tools/build_audio.py
godot --headless --import
godot --headless --fixed-fps 60 --script tests/audio.gd
godot --headless --fixed-fps 60 --script tests/title.gd
godot --headless --fixed-fps 60 --script tests/pause.gd
godot --headless --fixed-fps 60 --script tests/settings.gd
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
godot --headless --fixed-fps 60 --script tools/playtest_bot.gd -- --profile=aggressive
godot --headless --fixed-fps 60 --script tools/playtest_bot.gd -- --profile=cautious
godot --headless --fixed-fps 60 --script tools/playtest_bot.gd -- --profile=masher
```

Results:

| Suite | Result |
|---|---|
| import | 0 errors |
| `tests/audio.gd` | 69 pass, exit 0 |
| `tests/title.gd` | 30 pass, exit 0 |
| `tests/pause.gd` | 20 pass, exit 0 |
| `tests/settings.gd` | 44 pass, exit 0 |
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
| bot aggressive | STAGE CLEAR, 43.6 s, 11 kills, 1 down |
| bot cautious | STAGE CLEAR, 46.6 s, 11 kills, 1 down |
| bot masher | STAGE FAILED, 63.6 s, 0 kills, 3 downs |

`tests/audio.gd` runs the real scene headless. It checks: 21 sounds (19
effects, 2 loops) have WAV streams with a length; both music streams loop
forward with a full-length loop end and are longer than ten seconds; the `SFX`
and `Music` buses send to `Master` and the Music bus sits at its mix level;
`play()` refuses a music id; the title screen starts `title_music`; moving and
confirming the title menu plays its sounds; starting the run switches to
`combat_music`; the Settings card plays its move and back sounds; step,
landing, respawn, enemy wind-up and melee swing hooks play their sounds before
the first combat swing; typed swings, hits, player damage, upgrade buy, kill,
down and wave start play their sounds; every enemy spawn in the run adds one
wind-up sound (11), every melee attack adds `enemy_swing` (10) and the ranged
attack adds `bolt_fire` (1); a win plays `win` and fades the music target out;
a reloaded live scene starts `combat_music` with one wave sound; pausing keeps
the combat music player playing, moving and opening/closing pause sheets and
resuming play their menu sounds; and the last down plays `down` and `loss`
and sets the music target to fade out.

## Unverified

- No sound was heard. All checks ran headless or with the dummy audio driver,
  so they prove the files load, the hooks fire, the loops are set and the
  levels are measured, not how the mix sounds to a listener.
- The music and sound effects are synthesised to fit the dark industrial
  mood. They are not recordings or a composer's soundtrack; replace any WAV
  under `audio/` or edit the recipes if a different feel is wanted.
- Real audio output on the owner's machine was not tested; the Settings
  volume row still only proves the Master bus level and mute state.
