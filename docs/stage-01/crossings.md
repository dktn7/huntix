# City Breach | Follow the industrial road

Built on the [south plaza](district.md) at a345589. A run moves east through four connected blocks. Clear the current group and follow the green road markings. If you finish in the plaza, return north to the street first. You can stay for supplies before leaving. Entering the next block closes the way back.

![From Metro 04 to Freight Yard](freight.gif)

| Encounter | Landmark | Enemies |
| --- | --- | --- |
| Wave 1 · Metro 04 | Blue station markers, wrecked shuttle, clinic and Grid 09 | Four grunts |
| Wave 2 · Freight Yard | Braced crates against the loading shutters | Three grunts and one ranged attacker |
| Wave 3 · Cooling Works | Blue supply pipes venting steam | Two grunts and a bruiser |
| Containment | Orange furnace grilles and the breach shutter | VRAEL, two phases |

![Entering Cooling Works](cooling.gif)

![Final approach and VRAEL reveal](containment.gif)

## How to verify

In Godot 4.8, launch the main scene. Stay still for several seconds after the last kill of each wave. The next group should wait indefinitely. Cross on foot, check the barrier behind you and confirm a down returns you to the current fight. After wave three the same walk triggers the boss introduction. The win requires the twelfth kill.

Run `godot --headless --fixed-fps 60 --script tests/progression.gd` for the continuous walk and `godot --headless --fixed-fps 60 --script tests/stage.gd` for rewards, results and restart. The timed single-arena option remains available for isolated combat tests. City Breach enables walking in the scene.

The GIFs are excerpts from a scripted route check. The review places Dabik near each exit, raises health, accelerates spawns, chooses cards, clears enemies by script and simulates directional input across the boundaries. They show transitions. Combat balance needs a separate playtest. Record with `godot --path . --fixed-fps 8 --script tests/progression.gd --write-movie .godot/route.png -- --review`.
