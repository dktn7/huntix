# City Breach | Follow the industrial road

Built on the [south plaza](district.md) at a345589. A run moves east through four connected blocks. Clear the current group and follow the green guide lights. If you finish in the plaza, return north to the street first. You can stay for supplies before leaving. Entering the next block closes the way back.

## Reading the street

![The loading shutters give way to leaking pipes](landmarks.gif)

[Full-size street views](landmarks.jpg)

The street follows one continuous industrial route. Look for loose freight under the hoist, then steam leaking from the pipe collars. Beyond the last pipes the asphalt ends at a scorched apron. The location names below are for the development team. Older recordings show signs and interface labels removed in this pass.

A closed barrier has a red strip. Green lamps embedded along the lane turn on after the last kill and switch off behind the hunter. A small directional cue beside the kill counter works from the far side of a yard. Clinic, power and transit controls appear within reach.

The recording isolates the second crossing, clears the enemies by script and holds right with simulated input. Earlier kills are absent from its counter. To check the signals run `godot --headless --fixed-fps 60 --script tests/landmarks.gd`. To record it use `godot --path . --fixed-fps 10 --script tests/landmarks.gd --write-movie .godot/landmarks.png`.

## Earlier floor studies

[Gameplay stills](yards.jpg) · [Local history](city-bible.md)

![Three short movement tests in the expanded fighting spaces](yards.gif)

The connecting road has 8.2 units of playable depth. Walk south after the wave starts to use the full floor. Return to the road to cross east after clearing it.

| Block | Playable depth | What the space was for |
| --- | ---: | --- |
| Metro 04 | 22.2 | Passengers crossing between the station and the clinic |
| Freight Yard | 18.1 | Trucks turning beneath a loading hoist |
| Cooling Works | 15.6 | Service access between the supply and return pipes |
| Containment | 21.6 | A clear perimeter around the damaged chamber |

The floor markings carry no damage. The side walls stay closed when the road opens. Dabik, Shadow Step, enemy pursuit and VRAEL’s charge share the expanded limits with allowances for the bodies’ widths. A camera pullback opens the view in each yard.

The preview cuts between three isolated encounters using simulated input and extra health. It skips the crossings, banners and boss introduction. Reproduce with `godot --path . --fixed-fps 10 --script tests/yard_review.gd --write-movie .godot/yard.png`. Run `godot --headless --fixed-fps 60 --script tests/courtyards.gd` to check the new floors, pursuit and diagonal framing.

## Earlier crossing recordings

These clips show the original gates and encounter order before the floors were expanded.
![From Metro 04 to Freight Yard](freight.gif)

| Encounter | Landmark | Enemies |
| --- | --- | --- |
| Wave 1 · Metro 04 | Blue station markers, wrecked shuttle, clinic and east passage | Four grunts |
| Wave 2 · Freight Yard | Braced crates against the loading shutters | Three grunts and one ranged attacker |
| Wave 3 · Cooling Works | Blue supply pipes venting steam | Two grunts and a bruiser |
| Containment | Orange furnace grilles and the breach shutter | VRAEL, two phases |

![Entering Cooling Works](cooling.gif)

![Final approach and VRAEL reveal](containment.gif)

## How to verify

In Godot 4.8, launch the main scene. Stay still for several seconds after the last kill of each wave. The next group should wait indefinitely. Cross on foot, check the barrier behind you and confirm a down returns you to the current fight. After wave three the same walk triggers the boss introduction. The win requires the twelfth kill.

Run `godot --headless --fixed-fps 60 --script tests/progression.gd` for the continuous walk and `godot --headless --fixed-fps 60 --script tests/stage.gd` for rewards, results and restart. The timed single-arena option remains available for isolated combat tests. City Breach enables walking in the scene.

The GIFs are excerpts from a scripted route check. The review places Dabik near each exit, raises health, accelerates spawns, chooses cards, clears enemies by script and simulates directional input across the boundaries. They show transitions. Combat balance needs a separate playtest. Record with `godot --path . --fixed-fps 8 --script tests/progression.gd --write-movie .godot/route.png -- --review`.
