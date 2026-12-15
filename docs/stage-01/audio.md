# Audio hooks and bot upgrades

Branch `feature/audio`, cut from `feature/essence` in its own worktree.
Engine 4.8.stable.official.6b1d9928d.
No file in `art/` was changed. No sprite, scale, position or shader was touched.

Phase 6 of the plan. Gameplay events now play a short placeholder tone, and the
playtest bot buys upgrades with the essence it earns.

## What was added and changed

| File | Status | Role |
|---|---|---|
| `audio.gd` | new | Class `GameAudio`: ten tones generated in memory; listens to the gameplay signals |
| `city_breach.tscn` | changed | `Audio` node at the scene root, before `Stage` so wave 1 is caught |
| `tests/audio.gd` | new | Headless checks that every event plays the right sound |
| `tools/playtest_bot.gd` | changed | Buys upgrades with keys 1 and 2; reports essence and upgrades bought |
| `docs/stage-01/playtest-*.md` | changed | New rows: essence earned, spent, left; upgrades bought |
| `docs/stage-01/audio.md` | new | This note |
| `README.md` | changed | One sentence on the tones; `tests/audio.gd` in the verify list |

## Sounds (`audio.gd`)

A `Node` named `Audio` at the scene root. It connects to the signals that
gameplay already emits, so gameplay never waits on audio. Each missing piece
(the player, the stage, the upgrades) just turns off the sounds that need it.

| Id | Trigger | Signal | Tone (hertz, seconds, shape) |
|---|---|---|---|
| `swing_light` | Player light swing starts | `Attack.swung` (heavy false) | 760 → 420, 0.09, sine |
| `swing_heavy` | Player heavy swing starts | `Attack.swung` (heavy true) | 420 → 150, 0.20, saw |
| `hit` | Player swing lands on a body | `Attack.hit_landed` | 220 → 80, 0.13, square |
| `kill` | An enemy dies | `Stage.enemy_killed` | 520 → 1040, 0.18, triangle |
| `hurt` | The player takes damage | `Health.damaged` (player) | 260 → 110, 0.22, saw |
| `down` | The player goes down | `Respawn.death_started` | 180 → 50, 0.50, saw |
| `upgrade` | An upgrade is bought | `Upgrades.bought` | 520 → 1040, 0.28, triangle |
| `wave` | A wave starts, including wave 1 | `Stage.wave_started` | 392, 0.24, square |
| `win` | The stage is cleared | `Stage.finished` (won) | 523 → 1046, 0.55, triangle |
| `loss` | The last down ends the run | `Stage.finished` (lost) | 392 → 131, 0.65, saw |

No sound file exists yet, so `_ready` builds one in-memory `AudioStreamWAV`
per id: 16-bit mono at 22050 samples per second, a short attack and a fall to
zero at the end. The gain stays under 0.4. Eight `AudioStreamPlayer` voices
take turns, so two sounds in the same frame both play. `play(id)` returns false
for an unknown id, `stream_for(id)` gives the stream, `count_of(id)` gives how
many times the sound played, and `played(id)` is a signal for tests. A real
sound file can replace a stream later without touching the connections.

The node sits before `Stage` in the scene, so its `_ready` connects before
`Stage._ready` starts wave 1. It inherits pause like the gameplay nodes.

## Playtest bot changes

`tools/playtest_bot.gd` now buys the first affordable upgrade in the order the
profile prefers: aggressive BLADES then IRON SKIN, cautious IRON SKIN then
BLADES, masher alternates the order over time. It taps key 1 or key 2 through
real input events, with an eight-tick gap between taps, and records each
purchase from `Upgrades.bought`. The report adds four rows: essence earned,
spent, left, and the upgrades bought. The review notes when a run earned 30 or
more essence but bought nothing, or ended with 30 or more unspent.

A full run pays 90 essence (9 kills at 10 each). With prices 30 and 60, a
clear run can buy one level of each upgrade (60 spent) and leaves 30 unspent;
a second level of either costs 60 and is never affordable before the last
kill ends the run. With no kills, a profile buys nothing.

## Checks run

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script tests/audio.gd
godot --headless --fixed-fps 60 --script tests/upgrades.gd
godot --headless --fixed-fps 60 --script tests/stats.gd
godot --headless --fixed-fps 60 --script tests/stage.gd
godot --headless --fixed-fps 60 --script tests/enemy.gd
godot --headless --fixed-fps 60 --script tests/attack.gd
godot --headless --fixed-fps 60 --script tests/health.gd
godot --headless --fixed-fps 60 --script tests/game_flow.gd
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
| `tests/audio.gd` | 36 pass, exit 0 |
| `tests/upgrades.gd` | 70 pass, exit 0 |
| `tests/stats.gd` | 49 pass, exit 0 |
| `tests/stage.gd` | 43 pass, exit 0 |
| `tests/enemy.gd` | 16 pass, exit 0 |
| `tests/attack.gd` | 22 pass, exit 0 |
| `tests/health.gd` | 43 pass, exit 0 |
| `tests/game_flow.gd` | 21 pass, exit 0 |
| `tests/facing.gd` | 8 pass, exit 0 |
| `tests/depth.gd` | 44 pass, exit 0 |
| `tests/route.gd` | 18 pass, exit 0 |
| bot aggressive | STAGE CLEAR, 48.2 s, 9/9 kills, BLADES LV 1 then IRON SKIN LV 1, 30 unspent |
| bot cautious | STAGE CLEAR, 40.1 s, 9/9 kills, IRON SKIN LV 1 then BLADES LV 1, 30 unspent |
| bot masher | STAGE FAILED, 0 kills, no essence, no upgrades |

`tests/audio.gd` runs the real scene headless. It checks: ten sounds with a
WAV stream and a length, wave 1 plays `wave` when the run starts, a light swing plays
`swing_light`, a heavy swing plays `swing_heavy`, landed swings play `hit`,
player damage plays `hurt` and not `down`, key 1 buying BLADES plays `upgrade`,
a kill plays `kill` and not `win`, a down plays `down` and not `loss`, all nine
kills play `kill`, three waves play `wave`, a win plays `win` once, a reload
starts fresh and plays `wave` once, and the last down plays `down` and `loss`.

## Unverified

- No sound was heard. The checks ran headless with the dummy audio driver, so
  they prove the hooks and the stream lengths, not how the tones sound.
- The tones are placeholders. Volume, pitch and timbre need a pass by ear, and
  real sound files should replace them.
- The bot runs headless; no human listened to a live run with audio on.
