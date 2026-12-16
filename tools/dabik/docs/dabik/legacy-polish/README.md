# Dabik · Legacy animation restoration

Source artwork comes from dktn7/huntix-legacy at b02d573, assets/flow-output/dabik. The ten Legacy character source files are unchanged. Frame 22 of the City Breach atlas supplies a transitional knee bend. The atlas uses 70 cells across 115 playback frames. Shared poses and holds are intentional.

## Playtest

Extract playtest.zip and open project.godot in Godot 4.8. Press F5 for a one-on-one sparring round against a violet echo of Dabik. This is a standalone prototype using the City Breach scene. The main project still starts with the movement stage.

| Action | Keyboard | Gamepad |
|---|---|---|
| Move | WASD or arrows | Left stick |
| Light | J | X |
| Heavy | K | Y |
| Blink | Shift | B |
| Jump | Space | A |
| Plunge | J during a jump | X during a jump |
| Shadow Step | Q | Left bumper |
| Shadow Clone | E | Right bumper |
| Monarch’s Domain | F | Right stick click |
| Swap | Tab | Left stick click |
| Restart | R | Start |

Tap Light once per beat. Stop at one or two, continue into a third, or queue Heavy. Blink cancels an attack when the purple bar is full. Red signals the echo's wind-up. Leave its lane, interrupt it or Blink through it. Both sides have 100 health. Each round ends on defeat. Restart to try again.

Grounded attacks face the opponent automatically. The game checks facing, depth and reach on each visual contact. Light hits deal 9, 11 and 18 damage. A heavy deals 29. Contact pauses both actors for 2 or 5 ticks. A full chain takes 46 ticks on a miss and 55 on contact before any delayed input. The buffer accepts one upcoming action. A late follow-up can link during the first 6 or 8 ticks of recovery. Tuning is provisional. The opponent uses mirrored player poses and one counter pattern. No progress or equipment is saved between rounds.

## Animation viewer

Open legacy/preview.tscn and press F6. Use WASD or arrows to move. On the ground, press 1 or J for light, 2 or K for heavy, 3 for hurt, 4 to collapse into the downed loop, 5 to revive, 6 for death, or 7 for the new three-hit chain. R returns to movement. P pauses. F2 switches timing and restarts the current clip. F3 toggles quarter speed. During either attack, one follow-up input can be queued. The most recent attack input wins. Interrupting with another state clears the queue.

Only the viewer uses these preview controls. The keys preview poses and do not apply damage, change health, implement co-op or reset a run. Revive is the co-op rise. A solo wipe returns to the hub in Legacy.

## Sprite library

Extract sprites.zip at a Godot project root. Assign legacy/polished.tres to an AnimatedSprite node. The transparent atlas has 8 columns and 9 rows of 512 × 448. The foot anchor is (256,420). On a centered AnimatedSprite3D use a vertical offset of 196 and pixel size 0.0078 at lane centre. Mirror horizontally for the opposite facing.

The polished version varies hold lengths. legacy_timing.tres retains the previous attack sequence with the Legacy profile of 60 fps for one-shots and 8 fps for downed. Only downed loops. Play collapse before downed. Keep the last death pose until reset. Use original timing where gameplay still assumes the old durations.

| Clip | Frames | Polished timing |
|---|---:|---:|
| attack_chain | 15 | 0.767 seconds |
| attack_light | 8 | 0.60 seconds |
| attack_heavy | 14 | 1.00 second |
| hurt | 8 | 28 fps with holds |
| collapse | 16 | 26 fps |
| downed | 12 | 8 fps |
| dead | 24 | 26 fps |
| revive | 18 | 18 fps |

The numbered downed source supplies the fall. Frames after the forward collapse reverse body direction and were omitted. The single high-resolution dead drawing supplies the final hold. The violet revive sheet supplies the prone loop and recovery. Some source poses change equipment visibility, and adjacent heavy effects overlap on the original sheet. Contour masks separate those arcs. The clips are side and three-quarter artwork only.

## Rebuild

Extract pipeline.zip at the root of a copy of the City Breach project. In tools/illustrated run npm ci --ignore-scripts and node legacy/build.js followed by node legacy/skills.js. For the optional playtest build, use the pinned Godot on PATH and run bash legacy/stage.sh. The standalone atlas generator only requires Node and the pinned canvas package. Generated files go to docs/dabik/legacy-polish.

## Revised attack timing

At 60 physics ticks per second the light clip lasts 36 ticks and the heavy clip lasts 60. The SpriteFrames weights specify ticks per drawing. The brief motion streaks last two ticks, and each main flash holds for six. The heavy sequence steps down through a transitional pose before the crouch. The revised anchors keep the supporting boot closer to the same screen position. For a Godot preview, use the supplied SpriteFrames durations directly. Do not multiply by another fixed animation rate.

The original Legacy timing option has 8 and 14 ticks respectively. The comparison movie uses the previous polished pass as its baseline, which was slower than Legacy.

## Chain study

Press 7 to use polished timing. There is no Legacy version of this combo. F2 exits the chain to switch libraries. The opening sweep peaks at tick 8, the low return at 16 and the cross at 30. The final pose releases at tick 46. These are visual cues measured from zero at 60 Hz. Six additional cells carry custom violet trails over original poses. The return dips into a crouch and the crossing point sits ahead of the torso. The new atlas needs nine rows, including when loading the old timing library.

The Legacy design brief calls for three hits in under 0.8 seconds. Reference footage came from the Steam trailers for [Dead Cells](https://store.steampowered.com/app/588650/) (contact reaction), [Castle Crashers](https://store.steampowered.com/app/204360/) (held silhouettes) and [Hades](https://store.steampowered.com/app/1145360/) (short, distinct arcs). The timings here are Huntix design choices. Edited footage cannot establish input latency or damage windows.

## Combat stance

The duel enters a low stance within 4 world units of a live rival. The outer threshold is 4.8 to prevent flicker. Dabik keeps his guard for 1.2 seconds after disengagement or a win. Jumping, movement and Blink take priority. The last two attack drawings blend back through a wider stance with their existing durations. Preview mode preserves the original attack frames.

The generator builds legacy/guard.png separately from the 70-cell attack atlas. Its 4 × 3 grid uses 512 × 448 cells with foot origin (256,420). Cells 0–7 play for 12 ticks each at 60 Hz. Cell 8 replaces the first six ticks of cell 0 on alternate cycles for a blink. Cell 9 bridges entry and exit. Cells 10 and 11 are unused. The stance derives from the first coiled Legacy pose. Boots remain pixel-identical through breathing.

The current art includes the daggers. For future equipment, select a compatible stance and attack set together. A purely cosmetic swap will need clean body drawings and separate held-item layers, including per-frame hand placement and foreground fingers. The test profiles below share the movement drawings.

Run stance_check.gd in the staged project to test stance transitions. The demonstration script stance_reel.gd starts the opponent farther away and pauses its approach briefly so the full breathing cycle can be seen. Neither test script is included in the playable build.


## Jump, spell and equipment playtest

Press J after takeoff. The new eight-frame plunge combines the original action poses with violet trails and a landing ring. It checks for contact once at floor level in both horizontal axes. The 1.5-unit radius includes overlaps with the echo's 0.24-unit footprint. A hit deals the equipped first light attack's damage. Free jumping retains the original directional art. The attack itself uses a mirrored side pose.

Dabik starts with 120 mana and regenerates 8 per second. Shadow Step spends 15 mana to cross a gap of up to 6 units and prime the next physical hit for three bleed ticks. A wall can prevent a side change. Shadow Clone spends 40 to draw the opponent for three seconds. These abilities recharge in 2.5 and 6 seconds of active play. Five physical hits fill Surge in this single-opponent mode. Monarch’s Domain spends it to freeze the rival for four seconds and deliver six automatically timed hits. Hit-stop pauses game clocks. Tuning and the two equipment profiles are specific to this test.

Tab switches between the original daggers and a temporary Frost twins variant halfway through the four-pose swap. Frost has cyan guard artwork and effects, 8/10/16/25 damage and 10 mana back on light contact. The original gives 9/11/18/29 and 5 mana back. Movement, attacks and spell frames now support independent Frost overlays. The original weapons remain in the underlying drawings. The equipment manager selects a stance, attack library and stats. Fully independent weapons and an inventory remain future work.

The new skills.png sheet uses 8 columns by 6 rows of 512 × 448 with the same foot anchor. Cells 0–7 cover the plunge, 8–15 Shadow Step, 16–23 Shadow Clone and 24–43 the ultimate. The last four cells are the swap. skills.json records sources. The casts use selected full-body artwork from Legacy. The clone uses the existing echo shader. Run powers_check.gd in the staged project for scripted gamepad and keyboard checks. powers_reel.gd records a scripted round with normal resource costs.

Run python3 catalogue.py /path/to/huntix-legacy from the legacy tool directory to regenerate artwork.csv. The index covers tracked Legacy images at b02d573 and current Godot art and tool sources, excluding dependencies and dist directories. Legacy blob sizes are omitted to avoid fetching missing content in a partial checkout.

## Recovery and equipment layers

Press J or K during the last nine active ticks (150 ms at 60 Hz) of landing, casting or swapping to link directly to a light or heavy attack. The most recent choice wins. Blink during this window cancels the queued attack when Blink is available. Damage interrupts a queued action. The opening anticipation also accepts Jump during its first three ticks, covering near-simultaneous Jump and Light input. The aerial attack accelerates through the descent, so the time of impact follows the actual jump height. The last landing pose uses the City Breach knee bend.

Frost uses separate transparent overlays in legacy/layers. The shader samples the same UVs, mirrors and anchor as the character sheet. The equipment script selects the matching texture whenever Dabik changes sheets. Landmarks in layers.js use local coordinates on 160 × 192 movement thumbnails or 160 × 140 combat thumbnails. Each group of four numbers defines the visible start and end of a coloured accent. The generator saves these coordinates in layers/landmarks.json. The original drawings remain intact under these overlays. Occluded, blurred and effect-heavy poses may only have tinted energy or original art. Full replacement of baked-in items with an unarmed body remains unfinished.

The links.gd script checks cancel windows, attack links and layer registration in the staged project. For the gameplay recording, powers_reel.gd queues Light during the recovery of Shadow Step and Monarch’s Domain. The recording uses simulated input.
