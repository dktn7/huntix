# City Breach district prototype

Built on the VRAEL introduction in 7b27403. This branch tests an expanded combat space and interactive streets before final environment art.

![Street, Metro, crossing, first aid, grid and return route](district.jpg)

Start a hunt and follow the crossing south with S or the left stick. Dabik can now walk from the labs to the far edge of the plaza. Enemies pursue him and later waves can enter from the south. The camera follows both axes. The new deck allows 31 × 22.2 units of travel, up from 31 × 8.2.

| Landmark | F or left bumper while grounded |
| --- | --- |
| Metro 04, blue doors west of the crossing | Travel directly to South Plaza |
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
