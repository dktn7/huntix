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

## Proposals for pose 04

The repository is public, so generation could use the real art as a reference. Two proposals are in [proposals/](proposals/) and compared in [rear-3q-proposal.png](rear-3q-proposal.png):

| Proposal | Good | Off |
|---|---|---|
| A | reads as Dabik at a glance | long coat, holster, big head, tall boots |
| B | hair spikes | long coat, slim body, tall boots |
| C | fitted armour, no coat, ankle boots with purple soles, shoulder rune, gloves, belt and pouch | body and arms a little slim, head slightly small, fewer plate seams |

A and B used a wrong reference: three small atlas poses, which read as a coat. The full-size legacy sheet shows a fitted suit, so C is the first proposal built on the right reference and is the closest.

All three are keyed with no magenta fringe, on the 320 x 384 canvas, boots on y 373. [pose-preview-rear-3q.png](pose-preview-rear-3q.png) shows proposal C in the real scene with the other four poses.

These are proposals. They are not in `art/`, and the game does not use them.

## Decision needed

Step 5 stops here. Choose one:

1. **Approve C** as the rear three-quarter direction, and I start the idle cycle from it.
2. **Send corrections** to C, such as arm thickness, body width, head size or more plate seams, and I regenerate from the same sheet. A 1 to 1 pixel match cannot be guaranteed by generation; hand art or a 3D model remain the exact routes.
3. **Approve the four original poses only** and drop pose 04 for now, so the idle cycle can start on four views.
4. **Send hand-drawn or commissioned files** for pose 04, and I key, normalise, anchor and validate them the same way.

No animation cycles were generated, as the brief asks.
