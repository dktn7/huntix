# City Breach service passages

![Dabik at the clinic, Grid 09, the lab crossing and the clinic threshold](passages.jpg)

The clinic and substation each have a 4.5-unit opening with 3.62 units of overhead clearance. Walk north from the plaza through the gap between the two piers, then back from the road. The upper floor cuts away for fighters. The four pier bases remain visible and solid. These are public passages. The upper rooms have no playable interior.

The prototype clinic drawers carry the only care symbol. The breaker cabinet has a switch and vents. Stand beside either cabinet to see its action near the ground. At the north crossing, follow the blue lights into the Metro. The burning lab behind it has no floating sign.

See [contact checks](contact.md) and the [world backlog](../world-building.md). Older images below predate the collision and doorway work.

## Earlier studies from the district prototype

## South parapet

[District history and evidence](city-bible.md) · [Three gameplay views](shuttle.jpg)

![Dabik walks past the stalled Metro shuttle and broken deck](shuttle.gif)

This branch builds on `feat/breach-arcades` at 016df0d. Walk south to the parapet, then east from the clinic. Match the destination plate to the Metro and follow the exposed pipes past the break. Spend Grid 09 with an enemy in range and return to the east side. The amber lamps should go out while the fires continue. Restarting restores power. The bridge and piers use legacy meshes. The shuttle is an original Godot model. The lane beyond the rail has no collision or damage triggers.

Run `godot --headless --fixed-fps 60 --script tests/evacuation.gd` to check power states. The GIF uses simulated movement with spawns suspended. Reproduce it with `godot --path . --fixed-fps 12 --script tests/shuttle_walk.gd --write-movie .godot/walk.png`.

## Service bays

The service buildings on `feat/breach-arcades` build on the VRAEL camera and phase work in 44768c3.

![Dabik crosses from the clinic to the substation](arcades.gif)

The west clinic has green glass, a medical cross and a broken upper storey. Follow the raised pavement toward the amber shutters and satellite dish of Grid 09. Three lights on each fascia go dark when its station is spent. The blue M markers lead back to the north lab.

This review holds enemy spawns and starts Dabik with partial health to show first aid, the crossing and the east cutaway. In combat, each building clears independently when any fighter moves behind it. The extra clearance before it reappears prevents flicker at the threshold. These are open service bays with scenic upper floors. The original walkable bounds, navigation and station costs are unchanged.

![Clinic, Metro crossing, Grid 09 and east cutaway](arcades.jpg)

[Earlier street and plaza study](district.jpg)

The [City Breach brief](https://github.com/dktn7/huntix-legacy/blob/b02d573976b073a5136de0072de5d4c1bb86c49f/docs/zones/CITY-BREACH.md) describes a containment failure. Look above the crossing for the collapsed lab, torn signage and still-burning cylinders. The Metro now occupies the dark opening below the cyan lights.

![City Breach and VRAEL’s entrance, silent preview](district-fire.gif)

[Download the 720p video with sound](https://github.com/dktn7/huntix/raw/e44d6409ac0cc30c2b5417a625e97af7de158eec/docs/stage-01/district-fire.mp4)

The recording uses accelerated waves to reach the boss quickly.

The lab facade and foreground rubble are generated cutouts. The burning street uses the original high-rise, shopfront and smouldering debris meshes. The plaza adds 14 more legacy models. In `firefront.gd`, rising flame shapes share an animation clock with flickering light. The southern flames fade as a fighter passes behind them. Fire continues through the boss introduction and freezes on player pause.

Godot adds smoke, intermittent steam, flickering light and seeded ground damage in `ruins.gd`. The narrow amber cracks are scenery. Only VRAEL’s combat pools cause fire damage. Rubble has no collision.

Start a hunt and follow the crossing south with S or the left stick. Dabik can now walk from the labs to the far edge of the plaza. Enemies pursue him and later waves can enter from the south. The camera follows both axes. The new deck allows 31 × 22.2 units of travel, up from 31 × 8.2.

| Landmark | F or left bumper while grounded |
| --- | --- |
| Metro 04, cyan-lit opening west of the crossing | Travel directly to South Plaza |
| South stairs at the end of the arrows | Return to North Labs |
| West emergency bay, mint cross | Restore up to 35% of max health once per run |
| East substation, amber bolt | Hit enemies within seven units of the terminal for 35 damage once per run |

A full health meter or a pulse with no valid targets leaves the charge available. The Metro works in both directions throughout combat. The trip is instantaneous and the fight continues. The service bays are open to the plaza. The upper floors and northern shopfronts are scenery. The structures, signage and surface materials are provisional. The review stills use fixed camera positions with the wave announcement hidden.

## Reproduction

Use the project version of Godot 4.8. Run the standard route, facing and depth checks, then run the district and entrance scenarios.

```sh
godot --headless --fixed-fps 60 --script tests/district.gd
godot --headless --fixed-fps 60 --script tests/arcades.gd
godot --headless --fixed-fps 60 --script tests/entrance.gd
godot --headless --fixed-fps 60 --script tests/entrance.gd -- far
```

The district scenario walks to the southern edge, checks enemy pursuit and simulates keyboard and controller interactions. The far scenario starts the reveal from the southwest corner. The hunter should remain visible when combat resumes.

## Original world meshes

The [legacy City Breach directory](https://github.com/dktn7/huntix-legacy/tree/0e381bc74fae7976579eba61e2c2fcb6c404e45a/assets/models/world/city-breach) contains 89 GLBs. This version predates two rounds of removals. For a Godot import, copy [the original palette](https://github.com/dktn7/huntix-legacy/blob/0e381bc74fae7976579eba61e2c2fcb6c404e45a/assets/textures/props/city-breach/colormap.png) to `Textures/colormap.png` beside the models. The capital T matters on Linux. Godot 4.8 generated scenes for all 89 with that layout. The playable scene uses 19 meshes in `art/breach/`. The plaza uses four modular building sections, three rooftop and sign props, two pavement pieces, three construction props, a lamp and a pillar. The shuttle lane adds a bridge and a wide pier. The weathering shader adds soot to the original textures.

To rebuild the mesh resources and shared 1024 px textures from the legacy checkout, run the following in the Godot project. The input directory must include both models and textures from commit 0e381bc.

```sh
godot --headless --script tools/bake_breach.gd -- /path/to/huntix-legacy/assets
godot --headless --import
godot --headless --fixed-fps 60 --script tests/firefront.gd
```

### Visual inventory

Godot 4.8 renders of the 89 legacy City Breach meshes. Each item is framed independently, so the sheets show shape and material rather than relative scale. Captions match GLB filenames without the extension.

- [Six building pieces and three signs](models-buildings.jpg)
- [Twenty-six props and pavement pieces](models-props.jpg)
- [Fifty-four road and barrier modules](models-roads.jpg)

For the 13 models with separate textures, use the [City Breach texture folder](https://github.com/dktn7/huntix-legacy/tree/0e381bc74fae7976579eba61e2c2fcb6c404e45a/assets/textures/props/city-breach). The previews pair each material with its T_ diffuse and BAKE_ emissive maps. M_Buildings_001 and M_Buildings_002 use the matching numbered sets. M_Props_001 and M_Roads_001 use Props and Roads respectively. Emission strength is 0.45 for inspection.
