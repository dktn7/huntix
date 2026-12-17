# City Breach district prototype

Built on the VRAEL introduction in 7b27403. This branch tests an expanded combat space and interactive streets before final environment art.

![Street, Metro, containment lab, first aid, grid and return route](district.jpg)

The [City Breach brief](https://github.com/dktn7/huntix-legacy/blob/b02d573976b073a5136de0072de5d4c1bb86c49f/docs/zones/CITY-BREACH.md) describes a containment failure. Look above the crossing for the collapsed lab, torn signage and still-burning cylinders. The Metro now occupies the dark opening below the cyan lights.

![City Breach and VRAEL’s entrance, silent preview](district-fire.gif)

[Download the 720p video with sound](https://github.com/dktn7/huntix/raw/e44d6409ac0cc30c2b5417a625e97af7de158eec/docs/stage-01/district-fire.mp4)

The recording uses accelerated waves to reach the boss quickly.

The lab facade and foreground rubble are generated cutouts. The high-rises, damaged shopfronts and two smouldering debris piles use three original 3D models. In `firefront.gd`, rising flame shapes share an animation clock with flickering light. The southern flames fade as a fighter passes behind them. Fire continues through the boss introduction and freezes on player pause.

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
godot --headless --fixed-fps 60 --script tests/entrance.gd
godot --headless --fixed-fps 60 --script tests/entrance.gd -- far
```

The district scenario walks to the southern edge, checks enemy pursuit and simulates keyboard and controller interactions. The far scenario starts the reveal from the southwest corner. The hunter should remain visible when combat resumes.

## Original world meshes

The [legacy City Breach directory](https://github.com/dktn7/huntix-legacy/tree/0e381bc74fae7976579eba61e2c2fcb6c404e45a/assets/models/world/city-breach) contains 89 GLBs. This version predates two rounds of removals. For a Godot import, copy [the original palette](https://github.com/dktn7/huntix-legacy/blob/0e381bc74fae7976579eba61e2c2fcb6c404e45a/assets/textures/props/city-breach/colormap.png) to `Textures/colormap.png` beside the models. The capital T matters on Linux. Godot 4.8 generated scenes for all 89 with that layout. The playable scene uses BuildingBlock_1, Building_3 and debris-1.

To rebuild the three mesh resources and shared 1024 px textures from the legacy checkout, run the following in the Godot project. The input directory must include both models and textures from commit 0e381bc.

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
