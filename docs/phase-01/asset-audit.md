# Phase 01, Step 1: Dabik asset audit

All numbers below come from `tools/audit_art.gd`, which measures the art without changing it. Raw output: [audit-data.json](audit-data.json). The legacy repository was opened read-only at `C:\Users\dktk\AppData\Local\Temp\legacy`.

## What art exists

| Source | Size | Poses | Notes |
|---|---|---|---|
| `art/dabik.png` | 1920 x 1920, 6 x 5 cells of 320 x 384 | 27 | The build sheet. Keyed, boot aligned, used by the game. |
| legacy `dabik-directional` | 1376 x 768 | 4 | Green-screen JPEG. Front 3/4, side, front 3/4 with dagger, back. |
| legacy `dabik-idle` | 768 x 1376 | 1 | One tall standing pose. |
| legacy `dabik-run` | 1376 x 768 | 2 | Side run, merged by the splitter. |
| legacy `dabik-jump` | 1376 x 768 | 6 | Full jump arc. |
| legacy `dabik-weapon-swap` | 1376 x 768 | 4 | Sheathing with purple energy. The blade is still in hand. |
| legacy sheets also present | - | - | attack light and heavy, hurt, dead, downed, dodge, spell minor and advanced, ultimate, revive. All green-screen JPEG, none unarmed. |

## Frame map of the build sheet

| Frames | Content |
|---|---|
| 0-11 | Side run, 12 poses |
| 12-17 | Jump, 6 poses |
| 18-23 | Landing, 6 poses |
| 24 | Front three-quarter idle |
| 25 | Front idle |
| 26 | Back idle |
| 27-29 | Empty |

## Measured proportions

- Cell: 320 x 384. Boot line: y 373 on every standing frame, 372 on three frames. This is the anchor the game uses.
- Standing height: 360 px (frames 24, 25), 359 px (frame 26). Run frames 340-344. Jump frames 274-358.
- Width varies by pose: 139 px (frame 14, tucked) to 241 px (frame 0).
- Legacy standing height: 724-732 px, so the build sheet is a near 2:1 reduction (731 / 360 = 2.03).
- Nothing in the current art is drawn for a three-quarter rear view.

## Silhouette and design facts to preserve

- Spiky white hair, swept up and back, with a widow's peak at the brow.
- Dark brown skin. Eyes are narrow and level, with a small bright pupil.
- Fitted dark grey armour suit, not a coat. Hooded high collar folded on the shoulders. The right shoulder plate carries a small dark rune mark.
- Layered chest and abdomen plates over a black undersuit, segmented arm guards, purple gauntlets and gloves. Wide belt with a square buckle, thigh straps and a pouch on the left.
- Short lace-up ankle boots with a purple sole trim. Knee guards.

The 320 px atlas hides these details. The full-size legacy sheet at 730 px shows them, so the audit was corrected against it. See [refs/reference-full.png](refs/reference-full.png).
- Dark trousers with knee guards. Tall boots with a hard toe cap.
- Two curved daggers with purple glow near the grip. One reversed in the left hand.
- Rim light from the upper left. Fill is cool, shadow is near black.
- Palette: `000000`, `181818`, `242424`, `303030`, `3c3c3c`, cool tint `243030`, `181824`, accent `6b6280`.

## Inconsistencies in the current art

1. **Two different front poses.** The build sheet frames 24 and 25 are both front, and they differ in stance width and arm position. Frame 24 is three-quarter, frame 25 is square on.
2. **Scale jumps between sources.** Legacy poses are about 731 px tall, build sheet frames about 360 px. Mixing them in one scene needs an exact 2.03 factor, or the character changes size.
3. **Foot lines do not agree.** Legacy sheets end at y 756, y 764 and y 765 depending on the sheet. The build sheet uses 373 in every cell.
4. **The side run is the only lateral motion.** There is no walk cycle, no lateral idle, and no three-quarter lateral pose.
5. **Every pose is armed.** The weapon-swap sheet animates sheathing but the hand still holds a blade. An unarmed appearance does not exist in any original file.
6. **The directional sheet has no rear three-quarter.** It jumps from side to back.
7. **Background key is green, not transparent.** Legacy files are JPEG, so edges carry key colour fringe. The build sheet is already keyed and clean.

## What is missing for 2.5D movement

- Rear three-quarter standing pose.
- Unarmed relaxed pose in any direction.
- Walk cycles for front, back and the two three-quarters.
- Diagonal transitions as drawn art, not a turned billboard.

## Decision this audit supports

New directional art cannot come from the old sprites. The five poses in Step 4 must be drawn or generated as new frames that keep the measured anchor, height and palette above. Skewing or stretching the old cells is ruled out by the brief.
