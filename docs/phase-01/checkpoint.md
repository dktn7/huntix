# Phase 01 checkpoint: Dabik directional poses

Branch `feat/dabik-directional-art`, cut from `feat/directional-movement`. Nothing is merged. `art/` is untouched, so the game still runs on the approved sheet.

## What is done

| Step | Result |
|---|---|
| 1. Asset audit | [asset-audit.md](asset-audit.md) and raw numbers in [audit-data.json](audit-data.json). |
| 2. Tool capability | [tool-capability.md](tool-capability.md). |
| 3. Master reference | [master-reference.png](master-reference.png), built by `tools/build_reference.sh`. |
| 4. Directional poses | [poses/](poses/): five files on one canvas. Built by `tools/prepare_poses.gd`. |
| 5. Visual validation | [directional-poses.png](directional-poses.png) and [pose-preview-gameplay.png](pose-preview-gameplay.png), rendered in the real scene by `tools/pose_preview.gd`. |

## The five poses

| Slot | File | Source | State |
|---|---|---|---|
| 01 Front | `poses/pose-01-front.png` | atlas frame 25, unchanged | Ready |
| 02 Front three-quarter | `poses/pose-02-front-3q.png` | atlas frame 24, unchanged | Ready |
| 03 Side | `poses/pose-03-side.png` | legacy profile, keyed and scaled 0.49 | Ready |
| 04 Rear three-quarter | `poses/pose-04-rear-3q.png` | none | **Empty placeholder** |
| 05 Back | `poses/pose-05-back.png` | atlas frame 26, unchanged | Ready |

Canvas rules for every file: 320 x 384, transparent, boots on y 373, character height 360 px, uniform scale only. That is the same grid and anchor the game already uses.

## What the validation shows

The gameplay preview places the five files in the City Breach scene at the game's own pixel size, with the boot anchor the game uses. Four figures stand on the road with their contact shadows. The fifth slot is empty because the art does not exist.

The side profile scaled down from the legacy sheet matches the height and boot line of the atlas frames. Its key is clean; no green fringe is visible at gameplay scale.

## What is still missing

- **Rear three-quarter pose.** Not in any original file. The directional sheet jumps from side to back.
- **Unarmed appearance.** Every original pose, including the weapon-swap sheet, keeps the daggers in hand. Removing them would be new art, not a cleanup.
- **Walk and run cycles for front, back and the three-quarters.** Only the side run exists.
- **A mirrored side profile.** The legacy sheet has one profile, facing left. Mirroring is a flip, not new art, but it is a decision you should approve.

## Decision needed

Step 5 stops here. Choose one:

1. **Approve the four ready poses** as the base for the idle cycle, and I proceed with the idle animation on these four.
2. **Unblock new art** by giving me a public reference link, or making the repository public for a short time, so generation can see the real Dabik. I would then attempt pose 04 only, show it against the original, and stop again.
3. **Send hand-drawn or commissioned files** for pose 04, and I will key, normalise, anchor and validate them the same way.

No animation cycles were generated, as the brief asks.
