# City Breach • Movement and damage

[Watch Dabik circle a target](orbit.gif) · [Watch the three impacts](impact.gif) · [Compare the street views](impact.jpg)

## Moving through a fight

The movement reference is Hades. Use the other references for sprite art. Keep enough depth to pass behind a group, circle a target or cut back across its path. The player walks onward after each of three waves and reaches VRAEL in a separate arena.

The stick controls continuous headings between the eight running poses. Reversing on foot now brakes harder. Straight running speed, air control and navigation are unchanged. A short violet arc shows the direction of melee contact. The attack sheets still face left or right. The next art priority is a matching set of upstage, downstage and diagonal strikes, with the dagger hand and shoulder turning together.

## What to try

* In the freight yard, face a wooden stack along the back curb and use a heavy strike. Fragments settle out of the way and stay until the run ends.
* At the cooling pipes, draw a group close to a red wheel. Break it with a heavy strike for a single burst dealing 24 damage to enemies within 4.2 units. Dabik is safe. A spent valve cannot trigger again this run.
* Sidestep VRAEL’s charge. The black trail records the path he took, cools and fades. It causes no damage.

## Camera review

Before on the left, after on the right. The same camera positions show the wall interiors, soot and wet asphalt, pipe joints and the recessed containment bay. The damage clusters follow failed sections of the structure. The approaches stay open.

![Four matched views of the city](impact.jpg)

## Reproduction

Run from the project root with the pinned Godot version.

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script tests/circle.gd
godot --headless --fixed-fps 60 --script tests/impact.gd
```

The GIFs show scripted 12 fps captures. The orbit test holds the enemy still and feeds analogue input. The impact test jumps between encounters, resets cooldowns to check repeat hits and triggers a charge directly. These clips isolate mechanics and do not show a continuous run.
