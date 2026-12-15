# Task note: death and revive art for Dabik

Written 2026-12-14 on branch `feature/player-health`.

Who does it: the art task. The owner asked the health developer to keep out of
all sprite work, so this note is the hand-off. Do not paste these steps into the
health branch as code.
The health, damage, death and respawn code is done and tested. The one missing
piece is the art: Dabik keeps his standing pose while he dies and comes back.
This note lists what art exists, what is missing and the steps to connect it.

## The sprites exist in the legacy repo

Source: `huntix-legacy`, revision `b02d573`, folder `assets/flow-output/dabik/`.
Read that repo only, never write to it.

| File | Size | Grid | What it shows |
|---|---|---|---|
| `dabik-downed_202604250050.jpeg` | 1376 × 768 | 6 × 4, about 230 wide | The death: 24 numbered poses. Hit, buckle, kneel, then fall. A bottom row of 12 smaller lying poses shows the body settling |
| `dabik-revive_202604292130.jpeg` | 1536 × 1024 | no gutters, cut 6 × 3 | The way back: 18 poses. Lying, push up, kneel, then stand |
| `dabik-hurt_202604250050.jpeg` | 1376 × 768 | 5 × 2 | Ten hurt poses, for the hit reaction before a death |
| `dabik-dead_202604250050.jpeg` | 1376 × 768 | one pose | Dabik flat on the ground, eyes closed, right hand forward with dark energy. About 1290 × 430 |

The grid columns and rows came from a scan for green gutters. The `revive`
file has no gutters, so cut it by even division: 256 × 341 per cell.

Earlier revive files are `dabik-revive_202604251941.jpeg` and
`dabik-revive_202604250050.jpeg`. The `202604292130` file is the newest, so
use it.

All four have a flat green background. The death, revive and dead poses are a
side view.

## Why the game does not show them yet

- `art/dabik.png` is 1920 × 1920: 6 × 5 cells of 320 × 320, so 30 frames.
  Rows 0 and 1 are the run, row 2 the jump and landing, rows 3 and 4 the idle
  and the front and back poses. There is no death cell and no revive cell.
- `art/dabik-depth.png` is 2560 × 768: 8 × 2 cells. It has walk, air and landing
  only. It has no death row either.
- `dabik.gd` has `use_depth_sheet()` to switch sheets. There is no death or
  revive switch.
- `health.gd` and `respawn.gd` already send the signals. Nothing listens to
  them for art.

So the work is: cut the legacy poses into the same grid, add a sheet, add a
pose switch and connect the two signals. No new character design is needed.

## Steps

1. **Key the green out.** Take the alpha from the green background of the four
   source images. Keep soft edges and remove the green fringe. Some death poses
   carry dust puffs; keep them, but check that no green edge stays.
   `tools/derive_depth_sheet.gd` shows the image handling used before.
2. **Match the size.** Measure Dabik's head-to-boot height in cell 24 of
   `art/dabik.png` and scale each death pose to the same height. Keep the boots
   on the same bottom line as the other frames.
3. **Cut on the 320 × 320 grid.** Put each pose in its own cell with the same
   padding as the run and idle frames. The lying poses are wide, so they need
   the full cell width.
4. **Build two sheets, `art/dabik-death.png` and `art/dabik-revive.png`.**
   Three rows of 6 fits the 24 death poses. Keep the lying row as the hold. The
   revive sheet is 6 × 3 = 18 poses, or drop poses to fit a 2.0 s delay.
   Write the real layout in a comment at the top of each generator.
5. **Add `tools/build_death_sheet.gd` and `tools/build_revive_sheet.gd`.** Build
   the sheets from the source files, like `tools/derive_depth_sheet.gd` does for
   the depth sheet, so every pixel comes from the original art. Run them with
   `--headless --script`.
6. **Add `use_death_sheet()` and `use_revive_sheet()` to `dabik.gd`.** Copy the
   pattern of `use_depth_sheet()`: set `sprite.texture`, `hframes`, `vframes`,
   `frame` and `sheet`, and the same values on the echo sprite.
7. **Connect the signals.** In `_ready()` of `dabik.gd`:
   - `Health.died` or `Respawn.death_started` → play the fall, then hold the
     dead pose.
   - `Respawn.respawned` → play the revive, then return to the idle sheet.
   The signals are `$Dabik/Health.died`, `$Dabik/Respawn.death_started` and
   `$Dabik/Respawn.respawned`.
8. **Fit the timing.** `Respawn.respawn_delay` is 2.0 seconds. Make the fall and
   the revive fit inside 2.0 seconds, or change the export and say why.
9. **Decide when control returns.** Either the player moves as soon as the
   revive starts, or only when it ends. Test the one you pick.
10. **Test it.** Add checks to `tests/health.gd` or a new `tests/death_anim.gd`:
    the sheet and the frame after the death signal, the hold frame during the
    wait, the revive frame after the respawn, and the idle sheet after that.
    Run the four suites in `docs/stage-01/health-system.md` again.

## Rules to keep

- Preserve the original Dabik: same character, same colours, same proportions.
  Do not redraw him. Every frame comes from the legacy art.
- Do not change the 30-frame order of `art/dabik.png`, the sprite `scale`,
  `offset` or `hunter.gdshader`. The health work kept them as they were.
- A headless test proves the frames change, not that the art looks right.
  Look at real frames and say so in the pull request.
- The legacy repo is read-only.

## Known gap

The death and revive art is a side view only. When Dabik dies while facing the
camera or facing away, the side pose will not match the front and back cycles.
Two options: accept the side view for now, or derive front and back rows from
the side pose. Say which one you did in the pull request.

## Questions for the owner

- Is the side view acceptable for the first pass?
- Is the 1376 × 768 dead pose the right final pose, or should it be a new pose?
- Should the revive take the full 2.0 seconds, or be shorter?
