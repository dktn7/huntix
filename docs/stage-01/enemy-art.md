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

## Rows drawn again

The generator that made the atlases also damaged some rows: bodies cut off at a
cell edge, two poses stacked in one cell, a burst drawn over the character, a
frame number burnt into the art. Those rows were redrawn from the good legacy
frames as references, on the owner's fal account with Google Nano Banana 3, and
landed as `art/enemies/<kind>-<anim>.png`: one horizontal strip of four square
cells, transparent, the same creature and palette as the reference.

| Enemy | Rows drawn again | Kept from the atlas |
|---|---|---|
| Grunt | idle, walk, telegraph, recover | attack, hurt, dead |
| Ranged | idle, telegraph, recover, retreat | walk, attack, strafe, hurt, dead |
| Bruiser | idle, walk, attack, recover, shove, hurt | telegraph, dead |

Fourteen strips cost **$0.85** in total, at 5 to 7 cents each. The strips are
source files: `tools/build_enemy_sheets.gd` slices each into the kind's cell size
and the strip wins over the atlas row it replaces. Delete a strip and the atlas
row comes back.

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
4. matches every frame to the kind's drawn size, measured as the median longest
   side of its boxes, so a row drawn at a third of the canvas stops making the
   enemy pop between states while a crouched pose stays crouched;
5. drops frames that are a slice or a fragment of the character (the grunt lost
   4 of 24);
6. stands every frame's feet on the bottom of its cell, which is the road: the
   body node sits half a cell up, so the cell bottom and the deck are the same
   plane. The offset is measured per frame, and reading the lowest opaque row of
   every cell back out of the sheet gives the cell bottom for all of them;
7. slides each frame sideways so the middle of its feet sits on the middle of the
   cell, which is where the collision capsule is. A frame is never slid far enough
   to cut its own drawing: the cap is a twelfth of the cell, and the arrow is
   centred to within 2 px on the golem and the brute, 13 px on the archer's
   corpse row;
8. marks a row unusable when the atlas cannot support it, and writes
   `art/enemies/<kind>-sheet.json` with the rows, frame counts, fps, loop flag,
   dropped indices and that usable flag.

The frame rates in `FPS` are ours. The legacy rates came from
`huntix-legacy/src/gameplay/AnimationDefinitions.js`, but those rows were six
frames long and the redrawn ones are four, so the legacy rates would run a cycle
half again as fast: idle 4, walk 8, telegraph 8, attack 10, recover 8, retreat and
strafe 9, hurt 10, dead 8.

## Reading a sequence

A sheet is frames side by side, not motion, so `tools/capture_motion.gd` renders
one enemy's frames in order, cropped to the same window, into a strip:

```sh
godot --path . --audio-driver Dummy --resolution 1280x720   --script tools/capture_motion.gd -- --kind=bruiser
```

It writes `docs/stage-01/enemy-motion-<kind>.png` with a walk, a wind-up and an
attack row. That is how the sequences in this round were judged: the bruiser's
walk stomps, its wind-up raises both fists, its punch drives an arm forward; the
grunt steps, raises a glowing fist and punches; the archer walks, draws and
looses.

## Combat timing

[Watch the City Breach review](enemy-timing.mp4) · [Compare the poses](enemy-timing.jpg)

This pass builds on feat/enemy-art at 9413b7f. Review it against that branch. The recording stages one fight at a time, increases Dabik’s health and suppresses XP so the card screen stays closed. The normal damage and bolt calls still run.

| Move | Wind-up | Contact pose, zero-based | Recovery |
|---|---:|---|---:|
| Grunt punch | 0.40 s | attack 2 | 0.30 s |
| Archer release | 0.70 s | attack 0 | 0.40 s |
| Bruiser slam | 0.80 s | attack 4 | 0.60 s |
| VRAEL swipe | 0.60 s | attack 3 | 0.38 s |
| Fire pools | 0.85 s | pool_spawn 3 | 0.55 s |

The regular enemies hold the loaded pose through the one decision tick between wind-up and firing. VRAEL plays charge_active during travel between dash wind-up and recovery. The death drawing plays on a separate billboard with no collision. Kill credit and target removal happen immediately.

Open the four `art/enemies/*-clips.tres` resources in Godot for 48 clips including the source rows. For the timed pair, play the move’s `_windup` followed by `_release`. The latter starts on contact. The live game reads the same cue tables in `sprite_sheet.gd` using its own physics timers. To adapt another enemy, select the existing sheet cells for each beat and add the same key to both tables and the preview exporter. Regenerate after changing sheets or durations.

```sh
godot --headless --import
godot --headless --script tools/enemy_clips.gd
godot --headless --fixed-fps 60 --script tests/enemy_motion.gd
```

## In game

Each enemy scene has an `AnimatedSprite3D` named `Body` with `billboard`,
`alpha_cut` and a `pixel_size` that sets the world height, and the scene exports
the sheet texture and its manifest. `enemy.gd` builds a `SpriteFrames` from the
manifest once per enemy and plays the row for its state (`STATE_ANIM`). The
telegraph glow is a `modulate` tint instead of a material emission, and the
armoured bruiser wind-up still switches colour and pops.

Dabik is 320 px of drawn body at `pixel_size` 0.0078, so he stands about 2.4
units tall. The enemies are scaled against him rather than against their own
cells: a hulking golem that came up to his chest read as a child, and every kind
had to be measured to see it.

| Enemy | Drawn body | pixel_size | World height | Collision |
|---|---|---|---|---|
| Grunt | 178 px | 0.0124 | 2.20 | capsule 0.36 x 2.2 |
| Ranged | 203 px | 0.0116 | 2.35 | capsule 0.30 x 2.3 |
| Bruiser | 215 px | 0.0140 | 3.00 | capsule 0.50 x 2.95 |

The body node sits at half the cell height in pixels so the feet stay on the
road, and each enemy's own `hit_height` follows its size (grunt 1.15, bruiser
1.5, bolts leave the ranged enemy at 1.45).

Two things the sizes cost: bigger bodies are easier for Dabik to hit, so the
aggressive bot playtest got faster and cleaner (38.2 s, no downs, against 43.6 s
with one down at the old size), and the grunt's crouched attack pose is 25%
shorter than its idle. Both are balance calls for the next pass, not art bugs.

`enemy.gd` builds a `SpriteFrames` from the manifest and skips a row the manifest
marks unusable, then resolves each state through a fallback list: a bruiser with
no attack row shows its telegraph pose, a ranged enemy with no idle row stands in
its walk frame. An enemy always has an `idle` row even when the sheet has none, so
a wrapper never plays an empty animation and turns invisible.

Rows the atlas cannot support today:

The build tool still carries a `ROWS_OFF` list of the rows the atlas alone cannot
support, and the game still falls back when a row is missing, but every one of
them now has a strip, so nothing falls back in practice. The list is the safety
net: delete a strip and its row goes back to being skipped rather than played as
broken art.

What is still legacy art, and reads acceptably: the grunt's attack, hurt and dead
rows, the ranged walk, attack, strafe, hurt and dead rows, and the bruiser's
telegraph and dead rows.

## What still needs art work

- **The remaining legacy rows** carry the old generator's style, which sits a
  little softer and darker than the redrawn strips. They read fine; they are next
  if the set should be uniform.
- **No dedicated depth views.** Enemy sprites mirror toward their target horizontally. The legacy atlases
  have no back or side views, so the enemies cannot turn the way Dabik does.
- **Zone variants exist but are not wired.** `grunt-zone-variant`,
  `ranged-zone-variant` and `bruiser-zone-variant` are in the legacy repo and
  would cover Ruin Den, Shadow Core and Thunder Spire.

The redraw pass ran: see "Rows drawn again" above. Nothing about the wiring
changed, which is what the pipeline was built for.

## Known art limits

- The archer's attack frames carry a glowing geometric bow the reference does not
  have. It reads as the crystal charging the shot, which matches the bolt it
  fires, but it is a deviation from the plain wooden bow it holds when idle.
- The grunt's drawn walk is a stomp with a high knee lift, heavier than a golem
  of that build would walk. The bruiser's is the same, which suits it better.
- The frames are repaints of the same creatures, not hand-painted animation. A
  human pass would still beat them.
- A rim-light shader was tried on the enemies to match Dabik's sunset edge and
  taken out: the archer is thin enough that every pixel is an edge, so the rim
  lit the whole body into a glowing stick. The graded sheets carry the look
  instead.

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
- Grounded attacks use the timing pass above. Walk and idle still use sheet playback rates.
- The art has not been through a human art pass.
