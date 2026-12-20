<div align="center">

<img width="400" alt="HUNTIX" src="art/huntix-logo-hd.png" />

# HUNTIX

### *Hunt. Enter. Survive.*

> A 2.5D action brawler reborn in Godot. One hunter. One burning district.

[![Vibe Jam 2026](https://img.shields.io/badge/Vibe%20Jam-2026-blueviolet?style=for-the-badge)](https://vibej.am/2026/)
[![Engine](https://img.shields.io/badge/Godot-4.8-478cbf?style=for-the-badge&logo=godotengine)](https://godotengine.org/)
![Style](https://img.shields.io/badge/Style-2.5D%20Brawler-ff69b4?style=for-the-badge)
![Status](https://img.shields.io/badge/Stage%2001-Playable%20prototype-orange?style=for-the-badge)

</div>

[Build or review a zone](docs/zones/README.md) · [World-building skill](.agents/skills/huntix-world-building/SKILL.md) · [Zone handoff template](docs/zones/template.md)

---

## 🎮 City Breach
[World building workflow and open work](docs/world-building.md)

[Walk the three City Breach crossings](docs/stage-01/crossings.md)

[Watch Dabik strike in eight directions](docs/stage-01/strikes.md)

[Review free movement and environmental damage](docs/stage-01/impact.md)

Gates have opened. Elite hunters are the only answer.

A containment experiment failed in the industrial district. Gate energy spread through the pipes and ventilation shafts. The city sealed the streets months ago. The fire still burns.

![Dabik on the City Breach overpass](docs/stage-01/street.png)

[Watch the gameplay capture](docs/stage-01/city-breach.mp4) · [Inspect the animation poses](docs/stage-01/poses.png) · [Jump and landing](docs/stage-01/jump-reactions.png)

The game opens on the legacy HUNTIX title screen: Up/Down picks Enter the Hunt, Settings or Quit, Enter, Space, Z or gamepad A/Start begins Stage 01 or opens the selected row, and Esc or gamepad B quits. Wave starts and the Zone Clear / Stage Failed endings use HUD-style text over the live scene, and the legacy pause art sits behind the pause menu. Stage 01 puts **Dabik** on the overpass. Run across the street, move between lanes, jump and chain a landing into a shadow blink. Movement away from the camera shows Dabik’s back, and movement toward it shows his front. Facing persists when he stops. The purple meter shows when Blink is ready again, and the bar under the nameplate shows health. Esc opens the pause menu (Resume, Run Stats, Controls, Settings, Abandon Run, Quit to Title), R starts the stage again, and a downed overlay counts the seconds until Dabik returns. Settings sets the Master volume in 10% steps and toggles fullscreen; the game saves them with best records (runs, clears, fastest clear, most kills, most essence) in `user://save.cfg`, and Run Stats shows the records with the live run cards. J and K swing the daggers; a hit on a body with a `Health` node removes health and shows a violet burst. Dabik has 120 mana that regenerates at 8 per second, and each light hit adds 5 mana. Tap E (or RB/R1) for Shadow Step: 15 mana and a 3.5 s cooldown blink behind the nearest enemy within 6 m, striking it for 30 damage. Kills give XP: grunts 15, the ranged unit 25, the bruiser 45. Level 2 at 60 XP adds 20 maximum mana and opens a pick-one-of-three card screen over the paused fight. Level 3 at 160 XP unlocks Shadow Clone (hold E for 0.35 s, 40 mana, 9 s cooldown), a violet decoy that taunts enemies for 3 seconds, and opens a second card pick. Level 4 at 205 XP (the wave clear, before VRAEL) adds 20 maximum mana and opens a last card pick. The card pool holds 9 cards, each with rank 1 and rank 2. Each pick shows up to three different cards you can use at that level: an unowned card at rank 1, or an owned rank 1 card at rank 2. Rank 1 cards are Sharpened Edge (+12% attack damage), Swift Soles (+12% movement speed), Iron Skin (+20 max HP and restore 20 HP), Mana Shard (+30 max mana and restore 30 mana), Phantom Trail (Shadow Step leaves a 2 s bleed zone that deals 6 damage every 0.5 s), Double Blink (two Shadow Step charges), Soul Siphon (each Shadow Step restores 8 HP), Lingering Shade (Shadow Clone taunts for 5 s instead of 3 s) and Veiled Shade (Shadow Clone cooldown drops from 9 s to 5 s). Rank 2 upgrades the same cards: +24% attack damage or movement speed, +40 max HP and restore 40 HP, +60 max mana and restore 60 mana, a 2.5 s bleed zone at 9 damage every 0.5 s, three Shadow Step charges, 16 HP from Shadow Step, a 7 s clone taunt and a 3 s clone cooldown. The climb has 12 picks across 4 zones, 3 per zone, up to level 13, and cards carry from zone to zone until the climb ends. Esc does not close the pick: Left/Right or A/D moves it, Enter confirms and 1/2/3 picks at once. See [docs/stage-01/cards.md](docs/stage-01/cards.md). Kills pay essence: grunts 10, the ranged unit 15, the bruiser 30. Press 1 to buy BLADES (+4 light and +8 heavy damage per level) and 2 to buy IRON SKIN (+25 maximum and current health per level), each up to level 5 for 20, 25, 30, 30 and 30 essence (135 for a full track, the full wave clear). The stage runs three waves of 4, 4 and 3 enemies: grunts, a ranged unit that keeps its distance and fires energy bolts, and a bruiser that soaks light hits. At most two enemies attack at once, each waits for its own slot around Dabik instead of piling on, and every attack is telegraphed by a glow and a wind-up. Grunts and the bruiser are a threat up close; the ranged unit backs away when Dabik closes in. After each clear, follow the green road lights east. Enter the Freight Yard for wave two, Cooling Works for wave three, then cross into Containment to face the zone boss **VRAEL** (600 HP, two phases, Flame Charge, Swipe, Fire Pools and Flame Charge+). The boss has its own bar and banner. It counts as one kill (the twelfth) and pays 200 essence and 500 XP plus a drop bonus from its kill rank: S to C scores clear speed, how many different moves (light, heavy, Shadow Step, Phantom Trail) hit it, and downs during the fight. **ZONE CLEAR** shows kills, time, downs, damage dealt, damage taken, essence and the VRAEL rank line; three downs show STAGE FAILED, and R restarts. Zone 1 is the baseline; `Stage.zone` (1 to 4) raises enemy health and damage and enemy, boss and rank XP and essence through `ZoneCurve` for later zones. See [docs/stage-01/boss.md](docs/stage-01/boss.md), [docs/stage-01/progression.md](docs/stage-01/progression.md) and the movement/environment audit in [docs/stage-01/audit.md](docs/stage-01/audit.md). Sound files mark swings, hits, kills, damage, downs, steps, landings, respawns, enemy wind-ups and shots, wave starts, upgrades, menu moves, a win and a loss. A title loop and a combat loop play behind the screens and the run; combat music drops while paused and fades out with the result. Rebuild the WAV files with `python3 tools/build_audio.py`. [Review the enemy animation timing](docs/stage-01/enemy-art.md) for the grunt, archer, bruiser and VRAEL. Dabik now draws from the animation kit's weaponless movement base (`base/`): idle, side/front/back run, jump, landing and blink sheets, plus attack, Shadow Step, Shadow Clone, hurt, downed and revive clips played from the existing gameplay signals. Dabik tucks his legs near the jump apex and settles into a short crouch on landing. Distance-based footfalls and impact-driven dust help ground him on the asphalt. See [docs/stage-01/animation.md](docs/stage-01/animation.md).

The original [Vibe Jam game](https://github.com/dktn7/huntix-legacy) used Three.js. This Godot build focuses on single-player movement and presentation. Combat, co-op, other hunters and the full portal loop remain future work.

## 🛡️ Meet the hunters

| Hunter | Class | Affinity | Godot status |
|---|---|---|---|
| 🌑 **Dabik** | Shadow Striker | Shadow | Playable |
| 🔥 Vesol | Ember Mage | Flame | Legacy roster |
| 🔴 Benzu | Iron Breaker | Thunder / Earth | Legacy roster |
| ⚡ Sereisa | Storm Chaser | Lightning | Legacy roster |

> *“Silence is the last thing you hear.”* — Dabik

## 🕹️ Controls

| Action | Keyboard | Gamepad |
|---|---|---|
| Move title menu | Up / Down or W / S | D-pad up / down |
| Begin from the title screen (Enter the Hunt) or open Settings | Enter, Space or Z | A / south or Start |
| Quit from the title screen (Quit or any time) | Esc | B / east |
| Move across the street and in depth | WASD or arrows | Left stick or D-pad |
| Jump | Space | A / south |
| Blink in movement direction | Shift | B / east |
| Light attack | J | X / west |
| Heavy attack | K | Y / north |
| Shadow Step (tap) / Shadow Clone (hold, level 3) | E | RB / R1 |
| Pick a level-up card (move / confirm) | Left / Right or A / D, then Enter (or 1 / 2 / 3) | D-pad left / right, then A |
| Buy the BLADES upgrade | 1 | — |
| Buy the IRON SKIN upgrade | 2 | — |
| Pause and resume | Esc or P | Start |
| Open Settings from the pause menu | Enter, Space or J on the Settings row | A / south |
| Change the setting (Settings) | Left / Right or A / D | D-pad left / right |
| Close Settings | Esc or P | B / east |
| Pause menu rows | Up / Down or W / S | D-pad up / down |
| Confirm or open a sheet | Enter, Space or J | A / south |
| Close a sheet or the confirm | Esc or P | B / east |
| Confirm Yes / No | Left / Right | D-pad left / right |
| Restart the stage | R | Back / select |

## 🔧 Run the prototype

Use the standard GDScript build of **Godot 4.8 stable**. The editor and runtime must report the build in [.godot-version](.godot-version). Use 4.8.stable templates for exports. In the prepared cloud shell, first run `source /workspace/huntix-tools/activate`.

From the repository root run

```sh
test "$(godot --version)" = "$(cat .godot-version)"
godot --headless --import
godot --editor --path . city_breach.tscn
```

Press F5 or run `godot --path .`. On the cloud display use `godot --audio-driver Dummy --path .`. The scene combines an orthographic follow camera, a collision deck, billboard art, parallax, dynamic lights and a contact shadow.

## 🧪 Replay and verify

```sh
godot --headless --fixed-fps 60 --script tests/route.gd
godot --headless --fixed-fps 60 --script tests/facing.gd
godot --headless --fixed-fps 60 --script tests/depth.gd
godot --headless --fixed-fps 60 --script tests/health.gd
godot --headless --fixed-fps 60 --script tests/game_flow.gd
godot --headless --fixed-fps 60 --script tests/pause.gd
godot --headless --fixed-fps 60 --script tests/title.gd
godot --headless --fixed-fps 60 --script tests/settings.gd
godot --headless --fixed-fps 60 --script tests/attack.gd
godot --headless --fixed-fps 60 --script tests/enemy.gd
godot --headless --fixed-fps 60 --script tests/enemy_ai.gd
godot --headless --fixed-fps 60 --script tests/stage.gd
godot --headless --fixed-fps 60 --script tests/stats.gd
godot --headless --fixed-fps 60 --script tests/upgrades.gd
godot --headless --fixed-fps 60 --script tests/magic.gd
godot --headless --fixed-fps 60 --script tests/cards.gd
godot --headless --fixed-fps 60 --script tests/audio.gd
godot --headless --fixed-fps 60 --script tests/boss.gd
godot --headless --fixed-fps 60 --script tests/zone.gd
godot --headless --fixed-fps 60 --script tests/animation.gd
godot --headless --fixed-fps 60 --script tests/elements.gd
godot --headless --fixed-fps 60 --script tests/fx.gd
godot --headless --fixed-fps 60 --script tests/hazard_look.gd
godot --headless --fixed-fps 60 --script tests/world_fx.gd
godot --headless --fixed-fps 60 --script tests/zone_content.gd
godot --headless --fixed-fps 60 --script tests/ruin_den.gd
godot --headless --fixed-fps 60 --script tests/zarth.gd
godot --path . --fixed-fps 60 --audio-driver Dummy --script tools/capture_ruin_world.gd
python3 tools/build_audio.py
godot --headless --fixed-fps 60 --script tools/playtest_bot.gd -- --profile=aggressive
tests/cloud.sh
mkdir -p .godot/capture
xvfb-run -a godot --audio-driver Dummy --fixed-fps 30 --script tests/route.gd --write-movie "$PWD/.godot/capture/f.png"
ffmpeg -framerate 30 -i .godot/capture/f%08d.png -pix_fmt yuv420p -crf 17 .godot/capture/replay.mp4
```

The first command runs the real scene with injected keyboard and virtual controller events. The cloud suite adds Godot QA and MCP in a disposable project under `.godot`. The last two commands require Xvfb and FFmpeg. Use a fresh capture directory for each run. The test and review directories are excluded from Godot imports. Never export the instrumented copy.

### Artwork

Source revision [b02d573](https://github.com/dktn7/huntix-legacy/tree/b02d573976b073a5136de0072de5d4c1bb86c49f) supplies both logos, the City Breach skyline, Road007 and the original Dabik sheets from `assets/flow-output/dabik`. The older `art/dabik*.png` atlas files stay in the repository for reference tools.

Dabik's in-game presentation now uses the animation kit from `origin/feat/dabik-animation-kit`, merged under [tools/dabik](tools/dabik/README.md). Its weaponless movement base, combat atlas and skill atlas are copied to `base/`; `dabik.gd` draws from those sheets and plays clips from the existing gameplay signals without changing the movement, attack, spell, health or respawn rules. Movement and [directional melee](docs/stage-01/strikes.md) use weaponless artwork. Shadow Step, Shadow Clone, hurt, downed and revive clips come from the kit. Some spell art still contains the original daggers. The kit also holds the generation pipeline, combat studies and a standalone sparring lab that is not used by the root game. See [docs/stage-01/animation.md](docs/stage-01/animation.md) and the frames in `docs/stage-01/anim-*.png`.

The older gallery frames below were captured with the previous sheets: [Eight directions](docs/stage-01/directional/eight-directions.png) · [Directional gameplay replay](docs/stage-01/directional/directions.mp4) · [Derived cycles](docs/stage-01/directional/depth-cycle.png) · [Front and back comparison](docs/stage-01/front-back.png)

## Running on a cloud machine

The build pins its Godot in `.godot-version`. To put that exact build on a Linux box
(the cloud machines this project runs on), with a virtual display so captures work:

```sh
bash tools/cloud_godot.sh
```

It installs Godot 4.8, the X/GL/audio libraries Godot expects on a bare image, imports
the project, and prints the two commands that matter: a headless test run, and an
`xvfb-run` capture through a zone's own camera. Idempotent, so it is safe on every
new machine.

