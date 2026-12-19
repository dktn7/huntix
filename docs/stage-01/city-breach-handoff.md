# City Breach | handoff, and the process to finish it

Written for whoever is working the city and environment geometry (codex). It says
what exists, what is mine and removable, what is missing, and the order to do it in.
Nothing here changes ownership: `city.gd`, `district.gd` and `city_breach.tscn` are
yours.

## Where City Breach is today

| | State |
| --- | --- |
| Street, rail, blocks, district signage | built (`city.gd`, `district.gd`) |
| Painted parallax backdrop | built — `art/city-breach-bg.webp` on the `skyline` sprite |
| Painted fire, debris, street dressing | built — sprite art |
| Boss (VRAEL), fire pools, arena breakaway | built |
| The containment-failure story | **added by me, additive** — `city_story.gd` |
| Layout pipeline (the Ruin Den has it) | **not done** |
| Art matching between props and the painted street | **not done** |

### The camera lens

`city.gd` now has `@export var perspective := true` with `LENS_FOV`/`LENS_PITCH`, and
`lens_target()` converts the rig's orthographic framing into a perspective camera:
same aim, distance derived from the framing height the rig already asks for. It is
applied in `follow_hunter` and `_duel_frame`, so the duel keeps its framing.

Set `perspective = false` in `city_breach.tscn` to get the original orthographic
camera back exactly. `tests/district.gd` now asserts the camera is behind the hunter
and travels with him rather than testing a literal orthographic z, because that
literal is lens-specific.

### What I added and how to remove it

`city_breach.tscn` has one extra node:

```
[node name="CityStory" type="Node3D" parent="."]
script = ExtResource("story")
```

All the geometry is in `city_story.gd` (mine). Delete the node and the ext_resource
line and the zone is exactly as it was. It adds no collision and touches no gameplay.

It places, from `huntix-legacy/docs/zones/CITY-BREACH.md`:

- the facility door frame, door off its track, access panel blinking green (`AccessPanel`)
- containment cylinders, cracked and empty, one sealed and burning (`ContainmentSealed`)
- the ID badge fused into melted floor (`FacilityBadge`, `MeltedFloor`)
- the fire-suppression unit still cycling (`Suppression`, `Vapour0..2`)
- two signs, one letter short (`Sign0`, `Sign1`)

## The problem to solve

City Breach's depth comes from a **painted** backdrop and **painted** fire sprites.
Its geometry is flat-shaded boxes. The new story props are the same flat-shaded
boxes, so they read as cleaner and simpler than everything around them — the badge's
melted-floor pool is the clearest example: a hard-edged rectangle in the middle of
painted asphalt.

The Ruin Den solved the same problem the other way round: procedural surfaces,
toon-banded light and an ink edge on every block (`ruin.gd::_grain`). One of these two
approaches has to win for the game to look like one game.

## The process, in order

### 1. Pick the material language for city geometry

Either:

- **A — paint it.** Sprites and painted planes for props and low geometry, geometry
  only where it must be walked on or collided with. Matches what City Breach already
  looks like; needs art.
- **B — shade it.** Give city geometry the same treatment as the tunnel: noise
  albedo, noise normal, `DIFFUSE_TOON`, rim, ink edge. Cheaper, no art, but it pulls
  City Breach toward the tunnel's illustrated look and away from its painted fire.

Do not mix per prop. Pick one, apply to every prop in the zone, then judge with a
capture (below), not by eye in the editor.

### 2. Put City Breach on the layout pipeline

The Ruin Den's shape is data: `zones/ruin-den.layout.json` →
`zone_layout.gd::shell()`. City Breach has no such spec, so its sections exist only
as code.

- Write `zones/city-breach.layout.json`: the sections along the street, each with
  `x0`, `x1`, `north`, `south`, `ceiling`, `threshold`, and the walkable band.
- Build the shell from it with `ZoneLayout.shell()` and keep `district.gd` for what
  stands *on* the street.
- Do not move the walkable band: `dabik.gd` clamps to `LIMIT` and the stage's own
  bounds, and a section that excludes them will trap the hunter.

### 3. Add the art-layer step

This is the step the pipeline is missing for both zones; it belongs in
`zone_layout.gd` so both use it:

- background layer (painted, farthest z, own parallax factor)
- midground layer (between the backdrop and the lane)
- foreground layer (in front of the camera plane, occludes)
- a fade where the 3D floor meets the painted backdrop, so there is no hard seam

City Breach's `skyline` sprite is the background layer already; it should move onto
this system rather than being a special case in `city.gd`.

### 4. Match the props to the choice from step 1

Per prop, not per zone. Acceptance: a capture of the street from the gameplay camera
in which no prop reads as a cleaner, simpler shape than its neighbours.

### 5. Verify, always the same way

```sh
# one frame of any zone, from that zone's own camera
godot --path . --fixed-fps 60 --audio-driver Dummy --resolution 1280x720 \
  --script tools/shot_zone.gd -- --scene=res://city_breach.tscn --out=city-gameplay.png

# the zone's own tests
godot --headless --fixed-fps 60 --script tests/district.gd
godot --headless --fixed-fps 60 --script tests/courtyards.gd
```

Rules that have cost time already:

- **Never judge a change from a placed camera.** Placed cameras flatter a layout that
  does not work in play; `tools/shot_ruin_world.gd` exists to prove that, and
  `tools/shot_zone.gd` exists to replace it.
- **Headless renders nothing.** Captures need `--fixed-fps 60` and a real window.
- Running Godot rewrites `.import`/`.uid` metadata. Check `git status` and stage only
  what you meant to change.

## Constraints

- The zone must stay playable while it is being worked: no change that leaves the
  street without a floor under the hunter or a way through the waves.
- Lore comes from `huntix-legacy/docs/zones/CITY-BREACH.md` and
  `docs/bosses/VRAEL.md`. Nothing is invented; partial signage and missing names are
  deliberate, not gaps to fill.
- The project renders `gl_compatibility` on desktop and mobile. SSAO, glow intensity
  and the tonemap work there; glow strength, glow blend mode and volumetric fog do
  not. Anything added has to be honest on a phone.
- Zones 3 and 4 (Shadow Core, Thunder Spire) have wave tables and no geometry, and
  their boss fields are empty, so they fall back to VRAEL. If City Breach is
  finished first, those two are the next places to build — on the same pipeline.
