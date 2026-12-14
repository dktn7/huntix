# Pull request notes: directional movement

Branch: `feat/directional-movement`
Commit: `7dc94d5` (plus a later docs commit for this file)
Base: `feat/stage-01`. AGENTS.md says to target the feature branch this work came from while Stage 01 is pending. Retarget to `dev` after Stage 01 lands.

## What changed

Dabik now shows depth. Moving up turns him away from the camera and plays a back walk cycle. Moving down turns him toward the camera and plays a front walk cycle. Left and right keep the original side run. Diagonals blend between the two instead of snapping.

- `hunter.gdshader`: new `yaw` and `squash` values. They tilt and squash the billboard during a turn. They also fix the sprite reading its own atlas.
- `dabik.gd`: `Facing` gains `BACK`. Front and back poses use `art/dabik-depth.png`. A 0.1 s pivot plays on each facing change. A 1.15 ratio keeps stick noise on the diagonals from flipping the pose.
- `art/dabik-depth.png`: new sprite sheet, 8 columns by 2 rows. Tools make it from the original `art/dabik.png` poses. No new character design.
- `tools/derive_depth_sheet.gd`: the generator. Run it with `--headless --script tools/derive_depth_sheet.gd`.
- `tests/depth.gd`: new test, eight directions, 44 checks.
- `tests/facing.gd`: updated for the new facing values.
- `tests/cloud.sh`: adds the depth test.
- `README.md`, `docs/stage-01/results.md`: describe the depth cycles.

The original art, proportions and branding are unchanged. `art/dabik.png` is not touched.

## Engine version

`4.8.stable.official.6b1d9928d`, as required by `.godot-version`. Check with:

```bash
test "$(godot --version)" = "$(cat .godot-version)"
```

## Checks run

All on `7dc94d5`:

```bash
godot --headless --import                                  # 0 errors
godot --headless --fixed-fps 60 --script tests/route.gd    # exit 0, 18 PASS, 0 FAIL
godot --headless --fixed-fps 60 --script tests/facing.gd   # exit 0,  8 PASS, 0 FAIL
godot --headless --fixed-fps 60 --script tests/depth.gd    # exit 0, 44 PASS, 0 FAIL
```

No `ERROR:` lines in any run.

## Reproduction steps

1. Run `godot --path .` on the build above.
2. Hold the stick or a key up. Dabik turns away and shows the back walk cycle.
3. Hold down. He turns toward the camera and shows the front walk cycle.
4. Hold left or right. He shows the original side run, mirrored on the left.
5. Move on a diagonal. The pose blends through the 0.1 s pivot. Small stick drift does not flip the pose.
6. Jump and land while facing the camera and while facing away.

Keys: `W A S D` or `Arrows`. Jump: `Space`. Blink: `Shift`.
Pad: left stick or D-pad. Jump: `A`. Blink: `B`.

## Expected and observed

Expected: the eight directions each show the right facing, the right sheet, a moving cycle and a turn on the diagonals. Speed stays at or below `SPEED`.

Observed: `tests/depth.gd` passes all 44 checks on the eight directions. I also launched the game with a display and watched the poses. The stills and the clip below are from that run.

Review found one defect after the first push. Walking toward the camera drew the back row, because the depth frames stayed in `0`-`7` and row 1 was never used. The test passed anyway, because it checked the sheet and the frame range but not the row. `dabik.gd` now adds the front row, and `tests/depth.gd` asserts `frame / hframes` for each depth direction, which is the 4 new checks.

A real defect turned up in this cycle. The shader sampled its own `sheet` value, so the depth pose drew the wrong atlas frames. `use_depth_sheet()` now sets `sheet` too. The stills after the fix show the correct frames.

## Evidence

- `docs/stage-01/directional/eight-directions.png`: all eight directions in one image, captured after the row fix. Top row: away, away-right, right, right-down. Bottom row: toward, toward-left, left, left-up. Away shows his back, toward shows his face.
- `docs/stage-01/directional/depth-cycle.png`: front and back walk cycles, air and landing.
- `docs/stage-01/directional/directions.mp4`: 60 fps clip of the turns and the diagonals.

## Not verified

- **Graphical and runtime cloud checks:** `tests/cloud.sh` needs `/workspace/huntix-tools`. It is missing on the machine that ran these checks, so the Godot QA, MCP and export steps did not run. Run them in the cloud environment before integration.
- **Physical gamepad:** no pad was connected. Pad input is simulated in `tests/depth.gd` and reads the same actions as the keys, but nobody played with real hardware.
- **Audio:** not checked. This change does not touch sound.
- **Unarmed poses:** all the source art holds daggers, and the legacy repo has none unarmed. Unarmed looks need new owner-approved art.
- **Keyboard depth:** `tests/depth.gd` drives the stick only. Keyboard depth movement works in the game, but the keyboard path has no test yet.
- **Other characters:** this change covers Dabik. Hunter and the other characters keep their current facing.

## Open questions for the owner

- Is the 0.1 s pivot the right feel, or should it be faster or slower?
- Do you want dedicated front and back art later, in place of the frames derived from the sheet?
