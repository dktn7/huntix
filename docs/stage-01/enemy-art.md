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

1. puts the trimmed rect back on its source canvas, so a trimmed frame keeps
   its place;
2. removes a background panel by flood filling the dominant dark border colour
   (24 of 27 bruiser frames and 17 of 38 ranged frames carried one);
3. drops frames that are a slice or a fragment of the character (the grunt lost
   4 of 24, the ranged 1 of 38);
4. stands every frame on one ground line per kind, taken from the idle row, so
   a walk cycle does not bob and an effect frame does not lift the body;
5. writes `art/enemies/<kind>-sheet.png` and `<kind>-sheet.json`, which lists
   the rows, frame counts, fps, loop flag, dropped indices and whether a row is
   usable.

fps comes from `huntix-legacy/src/gameplay/AnimationDefinitions.js`.

## In game

Each enemy scene has an `AnimatedSprite3D` named `Body` with `billboard`,
`alpha_cut` and a `pixel_size` that sets the world height, and the scene exports
the sheet texture and its manifest. `enemy.gd` builds a `SpriteFrames` from the
manifest once per enemy and plays the row for its state (`STATE_ANIM`). The
telegraph glow is now a `modulate` tint instead of a material emission, and the
armoured bruiser wind-up still switches colour and pops.

| Enemy | pixel_size | World height | Collision |
|---|---|---|---|
| Grunt | 0.0097 | ~1.8 | capsule 0.3 x 1.75 |
| Ranged | 0.0095 | ~1.9 | capsule 0.28 x 1.8 |
| Bruiser | 0.0122 | ~2.5 | capsule 0.45 x 2.4 |

## What still needs art work

- **Grunt idle and recover** lost two frames each (a 32 x 34 fragment, a 17 x 189
  slice, a 31 x 188 slice and a 6 x 2 speck), so those rows are two frames.
- **Telegraph rows are composed oddly.** The grunt's wind-up frame carries the
  arm away from the body and the bruiser's carries a ground aura under a lifted
  body. The build flags a row unusable when its content would leave the cell, and
  `enemy.gd` falls back to `idle` for such a row; both telegraph rows currently
  pass the check but read badly.
- **Faint panels remain** on a few bruiser frames where the character covers more
  than two thirds of the frame border, so the panel colour is not the dominant
  one.
- **No directional variants.** Every enemy faces the camera. The legacy atlases
  have no back or side views, so the enemies cannot turn the way Dabik does.
- **Zone variants exist but are not wired.** `grunt-zone-variant`,
  `ranged-zone-variant` and `bruiser-zone-variant` are in the legacy repo and
  would cover Ruin Den, Shadow Core and Thunder Spire.

The next pass regenerates the broken frames with `image.generate` / `image.edit`
against the good frames as references, then re-runs the build tool. Nothing about
the wiring changes.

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
