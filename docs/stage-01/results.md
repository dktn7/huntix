# Stage 01 verification

Godot 4.8.stable.official.6b1d9928d ran City Breach on Mesa llvmpipe with Compatibility rendering. The editor and standalone game opened on the cloud desktop. The editor reported unavailable audio output and unsupported V-sync. The capture uses dummy audio. The fixed 30 fps recording took 98 seconds to render 184 frames at 1280 × 720. Timing on hardware and physical gamepads remains unverified.

## Route

Both headless and rendered replays produced the same 18 gameplay checks. Each line gives the physics tick, check and world position in metres.

```
10 PASS grounded spawn (0.0, 0.0, 0.0)
20 PASS stick deadzone (0.0, 0.0, 0.0)
54 PASS controller run (3.879166, 0.000834, 0.0)
75 PASS controller jump (6.504224, 1.600882, 0.0)
75 PASS camera follows (6.504224, 1.600882, 0.0)
108 PASS single landing reaction (10.62922, 0.000834, 0.0)
108 PASS landing (10.62922, 0.000834, 0.0)
114 PASS blink (12.67089, 0.000833, 0.0)
119 PASS cooldown (14.32922, 0.000834, 0.0)
132 PASS no running at wall (15.5, 0.000829, 0.0)
132 PASS right boundary (15.5, 0.000829, 0.0)
190 PASS back lane skyline (10.6357, 0.000842, -4.1)
190 PASS depth clamp (10.6357, 0.000842, -4.1)
190 PASS turn left (10.6357, 0.000842, -4.1)
260 PASS stop and idle (6.219225, 0.000838, 0.143473)
300 PASS front boundary (6.219225, 0.000838, 4.1)
300 PASS front lane skyline (6.219225, 0.000838, 4.1)
365 PASS distance based foot contacts (6.219225, 0.000834, -0.274999)
```

## Godot QA and MCP

Godot QA 0.1.0 profiled the staged game with 57 headless samples, zero logged errors and exit code 0. MCP checked live tree membership, paused stepping and input delivery. Gameplay assertions above come from the route.

```
start PASS
tree PASS
pause PASS
step PASS
resume PASS
key PASS
right PASS
button PASS
tree PASS
stop PASS
```

## Visual checks

[Street](street.png) · [Blink](blink.png) · [Same-scale pose crops](poses.png) · [Gameplay](city-breach.mp4)

The pose comparison uses unscaled 320 × 320 crops of frames 7, 21 and 36. The revised camera keeps the skyline above the viewport at both lane limits. Review stride transitions and the static idle before approving final animation.

## Movement response pass

Jump frames now follow ascent, apex and descent. Landing holds a crouch for 120 ms. Footfall dust follows distance travelled, and landing dust uses downward impact speed. The route verifies a single landing reaction and repeated foot contacts. The cloud suite, Godot QA profile and MCP live inspection passed again.

[Jump and landing detail](jump-reactions.png). The original weapon-swap sheet still holds daggers in each pose. A relaxed stance remains pending suitable original artwork.

## Front and back facing

The original directional sheet supplies front and back poses. Movement into the street selects back, movement toward the camera selects front, and idle preserves the last facing. A 15% axis preference keeps diagonal input from flickering between poses. Eight direction checks passed both headlessly and graphically, including left/right running, diagonal speed and back-facing jumps. The 18-check route, Godot QA profile and MCP suite also passed. Front/back remain single poses pending dedicated walking and jumping artwork.

[Comparison](front-back.png) · [Recorded directional test](directions.mp4)

```
PASS away uses original back pose

PASS back facing persists at rest

PASS forward uses original front pose

PASS left uses mirrored run

PASS right uses forward run

PASS diagonal retains depth facing without flicker

PASS diagonal speed normalized

PASS jump retains back facing

```

## Derived depth cycles

The single front and back poses were the whole depth animation. `tools/derive_depth_sheet.gd` now builds `art/dabik-depth.png` from frames 25 and 26 of the original sheet. Every pixel comes from that sheet. The generator compresses each leg about the hip line, shears the boot into a short stride and bobs the body two pixels. Row 0 is the back cycle, row 1 is the front cycle. Columns 0-5 walk, column 6 is the air tuck, column 7 is the landing crouch.

`dabik.gd` swaps to that sheet when Dabik faces into or out of the street and returns to the side sheet for lateral movement. A facing change starts a 100 ms pivot that narrows the card, so the swap reads as a step instead of a snap. Diagonal input also turns the card toward the movement side.

Checks on 4.8.stable.official.6b1d9928d: route 18/18, facing 8/8, depth 44/44. The depth test drives eight directions in order and checks facing, sheet, atlas row, animation range, turn amount and normalised speed for each one. The row check keeps the front and back cycles apart: without it, both facings used the back row and the test still passed.

[Eight directions](directional/eight-directions.png) · [Recorded run](directional/directions.mp4) · [Derived cycles](directional/depth-cycle.png)

Limits. The depth cycles are a limb-lift synthesis, not drawn artwork. The arms do not swing, so the walk reads at the boots, the bob and the pivot. The diagonal turn narrows the billboard instead of showing new angles. Dedicated depth artwork remains the better long-term answer.
