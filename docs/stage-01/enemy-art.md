# Enemy art

Branch `feat/enemy-art`, cut from `dev` after the enemy AI merge.
Engine 4.8.stable.official.6b1d9928d.

The enemies were plain capsules. The legacy repository has the real art:
TexturePacker atlases for grunt, ranged and bruiser, with a row per animation
that matches the enemy state machine one for one. This branch wires that art
into the stage and fixes what the generator got wrong on the way.

## Where the art comes from

`huntix-legacy/assets/sprites/enemies/packed/<kind>/<kind>-atlas.{json,webp}`,
copied to `art/enemies/`. Three source atlases:

| Enemy | Source cell | Frames | Animations |
|---|---|---|---|
| Grunt | 192 x 192 | 24 | idle, walk, telegraph, attack, recover, hurt, dead |
| Ranged | 224 x 224 | 38 | the same plus retreat and strafe |
| Bruiser | 320 x 320 | 27 | the same plus shove |

The legacy repo has **no 3D models**: no `.glb`, `.gltf`, `.fbx`, `.obj` or
`.blend` anywhere, and `huntix-legacy/docs/SPRITES.md` states that everything is
a 2D billboard sprite with UV frame stepping. The zone backgrounds are parallax
layers, not geometry.

## The pipeline

`tools/build_enemy_sheets.gd` turns one atlas into the grid sheet the scenes
use, and fixes the frames on the way:

```sh
godot --headless --script tools/build_enemy_sheets.gd -- --kind=grunt
godot --headless --script tools/build_enemy_sheets.gd -- --kind=ranged
godot --headless --script tools/build_enemy_sheets.gd -- --kind=bruiser
godot --headless --import
```

Per frame it:

1. puts the trimmed rect back on its source canvas, so a trimmed frame keeps its
   place, and undoes the quarter turn TexturePacker applied to the eight frames
   it packed on their side (three on the grunt, five on the ranged). Without
   that turn those frames were cropped the wrong way round, which is why the
   ranged walk used to be one frame short;
2. removes a background panel by flood filling the dominant dark border colour
   (24 of 27 bruiser frames and 17 of 38 ranged frames carried one);
3. keeps one pose when a cell holds two complete ones stacked, the lower pose,
   because the upper one reads in game as a second enemy floating over the
   first;
4. grows a pose that was drawn at a fraction of the call canvas back to the
   height of the standing row, never past the cell;
5. drops frames that are a slice or a fragment of the character (the grunt lost
   4 of 24);
6. stands every frame on one ground line per kind, taken from the first usable
   standing row, so a walk cycle does not bob and an effect frame does not lift
   the body;
7. marks a row unusable when the atlas cannot support it, and writes
   `art/enemies/<kind>-sheet.json` with the rows, frame counts, fps, loop flag,
   dropped indices and that usable flag.

fps comes from `huntix-legacy/src/gameplay/AnimationDefinitions.js`.

## In game

Each enemy scene has an `AnimatedSprite3D` named `Body` with `billboard`,
`alpha_cut` and a `pixel_size` that sets the world height, and the scene exports
the sheet texture and its manifest. `enemy.gd` builds a `SpriteFrames` from the
manifest once per enemy and plays the row for its state (`STATE_ANIM`). The
telegraph glow is a `modulate` tint instead of a material emission, and the
armoured bruiser wind-up still switches colour and pops.

| Enemy | pixel_size | World height | Collision |
|---|---|---|---|
| Grunt | 0.0097 | ~1.8 | capsule 0.3 x 1.75 |
| Ranged | 0.0095 | ~1.9 | capsule 0.28 x 1.8 |
| Bruiser | 0.0122 | ~2.5 | capsule 0.45 x 2.4 |

`enemy.gd` builds a `SpriteFrames` from the manifest and skips a row the manifest
marks unusable, then resolves each state through a fallback list: a bruiser with
no attack row shows its telegraph pose, a ranged enemy with no idle row stands in
its walk frame. An enemy always has an `idle` row even when the sheet has none, so
a wrapper never plays an empty animation and turns invisible.

Rows the atlas cannot support today:

| Enemy | Rows off | Why |
|---|---|---|
| Grunt | idle, recover | two drawn half-bodies per cell instead of one pose |
| Ranged | idle, telegraph, recover | idle is two miniatures side by side, the other two put a burst over the character |
| Bruiser | attack, recover, shove, hurt | effect fragments in place of the body, and a frame number burnt into the art |

Every one of those falls back to a neighbouring row, so no state renders as
broken art. They are what the next pass regenerates.

## What still needs art work

- **The rows in the table above** need their frames drawn again: a complete
  grunt idle and recover, a ranged idle, wind-up and recover, and a bruiser
  attack, recover, shove and hurt.
- **No directional variants.** Every enemy faces the camera. The legacy atlases
  have no back or side views, so the enemies cannot turn the way Dabik does.
- **Zone variants exist but are not wired.** `grunt-zone-variant`,
  `ranged-zone-variant` and `bruiser-zone-variant` are in the legacy repo and
  would cover Ruin Den, Shadow Core and Thunder Spire.

The next pass draws those rows again against the good frames as references, then
re-runs the build tool and drops the row from `ROWS_OFF`. Nothing about the wiring
changes.

## Checks run

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script tests/enemy.gd
godot --headless --fixed-fps 60 --script tests/enemy_ai.gd
godot --headless --fixed-fps 60 --script tests/stage.gd
godot --headless --fixed-fps 60 --script tests/stats.gd
```

430 checks pass across 14 suites. The three bot playtests are unchanged by the
art swap, which is the point: aggressive CLEAR 43.6 s, cautious CLEAR 46.6 s,
masher FAILED, same hits and downs as before the art.

## The build log says what it did

Each run prints every pose it trimmed, every pose it grew and every frame it
dropped, so a sheet can be audited without opening it. `ROWS_OFF` in the tool is
the one hand-written list: it names the rows a visual check found broken, and it
is meant to shrink to nothing as rows are redrawn.

## Frame capture

```sh
godot --path . --audio-driver Dummy --resolution 1280x720 --script tools/capture_enemies.gd
```

`enemy-roster.png`, `enemy-telegraph.png` and `enemy-armour-glow.png` are from
that run. I looked at all three. The roster shows the three enemies on the road
at their new scale; the telegraph frame shows the wind-up tint; the armour frame
shows the bruiser's red glow.

## Unverified

- Rendered on a laptop GPU, not the AYN Thor.
- No physical gamepad.
- Animation timing is the legacy fps, not retimed against the new state lengths.
- The art has not been through a human art pass.
