# Ruin Den | Zone 2, a void the city was built over

The Ruin Den is its own scene now: `ruin_den.tscn` runs City Breach's fight in a
collapsed utility tunnel under the industrial district, with three chambers, a
bulkhead between each, and a last chamber whose far wall is the boss. The design
is `huntix-legacy/docs/zones/RUIN-DEN.md`, kept as written. Nothing here changes
City Breach, the hunter or the enemy art.

## The place, in the sheet's words

> **Theme:** Genuinely deep underground. Forgotten collapse site. The city above
> has no idea this exists.
>
> **Tone:** Ordinary tragedy made permanent. Not an experiment. Not a conspiracy.
> Just workers who showed up for a shift and never came back.

It is not a facility, a bunker or a project: it is a hollow the city was built
over, which gate energy settled into for generations until a seven-person utility
crew cut into it. The sheet's ambient is "almost no ambient light, red-gold from
fissures as the primary source", one flickering cold work light, dust that never
stops. That is what the build lights to.

## What is in the tree

| File | What it owns |
| --- | --- |
| `ruin_den.tscn` | City Breach's camera, deck, hunter rig and HUD, with `ruin.gd` as the root script, `Stage.zone = 2` and `Stage.walk_between_waves` on |
| `ruin.gd` | The tunnel: floor of packed earth and cracked stone plates, red-gold fissures, north wall and beams, conduit, the descent shaft, the five landmarks, the work light, the fissure fills, the dust, and the arrival framing down the shaft |
| `ruin_crossings.gd` | The three chambers and the doors between them: rubble shoulders, support columns, collapsed archways, pipe stacks, the bulkheads, guide lights, and the walls that rise for the boss |
| `tools/capture_ruin_den.gd` | Photographs five real chamber states |
| `tests/ruin_den.gd` | Checks the place, the doors, the walk between chambers and the arena seal |

`ruin.gd` extends `city.gd` and overrides the world builders (`_build_tunnel`,
`_build_landmarks`, `_build_light`, `_sync_skyline`, `arrival_view`,
`atmosphere`) so camera following, contact shadows, hit feedback and the stage
wiring are the ones City Breach already had. `city.gd`, `crossings.gd` and
`district.gd` are untouched.

## The sheet, and where each ask lives

| Sheet | In the build |
| --- | --- |
| Dark grey, deep brown, faint red-gold | `EARTH 2a2420`, `EARTH_DARK 1c1815`, `STONE 3b352f`, `FISSURE ff7a3c`, `FISSURE_DEEP d94b1e` |
| Almost no ambient light; fissures are the primary source | Ambient `4d505c` at 0.2, five warm `ff7d43` fills at 3.6 energy pooled low over the floor, background `0a0908`, fog `241d1a` at 0.03 |
| One cold work light on the ceiling, flickering | `_build_light`: housing at x=30, `cfe0f2` omni at 2.1, `_process` flickers it with two sine terms |
| Dust — constant, slow, 20 sprites, never stops | `Dust`, a `CPUParticles3D` with `amount 20`, unlimited lifetime, fixed seed |
| Packed earth and cracked stone, fissures like veins | Floor slab, 70 rotated plates, 14 fissure runs of glowing strips |
| Crumbled columns, pipe sections, collapsed archways | `_support_columns`, pipe stacks and `_arch` in `ruin_crossings.gd` |
| Rubble eating the lane edges | `_south_rubble`: sixteen mounds per chamber along the shoulders |
| Three hard hats, one cracked through the crown | `_hat`, three placed in the first chamber, the middle one split |
| The drill, bit inside the wall | `Drill` at x=21 with the bit in the wall and the spoil it threw back |
| Work order on a clipboard, seven names, 07:00 | `WorkOrder` on the right wall at the entrance, with a `Label3D` carrying the same text |
| A sealed thermos on a stone shelf | `Thermos` on a shelf of new stone in the second chamber |
| Boot prints that only go in | Eleven `BootPrint` marks between the shaft mouth and the first chamber |
| Descent, then three waves | The stage walks between waves on `zone = 2`; `ZoneContent` supplies the roster |
| ZARTH intro — the far wall shifts | `zarth_entrance.gd` holds the camera on the wall while `ruin_crossings.gd::open_wall()` grinds its plates apart and flares its seams; then ZARTH stands up out of the floor in front of it |
| Phase 2 walls close in | `closing_walls` rise 6.4 units when `boss_started` fires |
| ZARTH — Slam, Arm Wall, rubble, minimal movement | `zarth.gd`: shockwaves that run the lane, stone lifted out of the floor in a line, fragments that fall on the hunter, and one announced step whenever the hunter stands off |
| ZARTH — death is the ruin settling | `zarth.gd::_on_died`: he lowers, the fissures go out one by one, the eyes last, the dust settles, and the body is left where it fell |
| Exit opens in a wall that was solid | **Not built** (see below) |

## The world under the look

The zone's props are the sheet's tip; the history under them is its own document,
[ruin-den-world.md](ruin-den-world.md) — the utility run as it was, the seal they
poured and gave up on, the years of seepage after it, the second set of prints that
came in to reach the crew and turned back, and the one crack and one drain through
which the city above is still, unknowingly, leaking into the dark.

![The sealing attempt, where it stopped](ruin-world-1.png)

## Seeing it

```sh
godot --path . --fixed-fps 60 --audio-driver Dummy --resolution 1280x720 --script tools/capture_ruin_den.gd
```

Seven frames, each taken after the arena has been moved the way a cleared wave
moves it:

![The shaft mouth, the work order and the boots that only go in](ruin-den-0.png)
![The first chamber mid-fight](ruin-den-1.png)
![The drill still in the wall](ruin-den-2.png)
![A chamber between fights, the bulkhead shut behind](ruin-den-3.png)
![The last chamber with its walls up](ruin-den-4.png)
![The far wall grinding apart and ZARTH standing up out of it](ruin-den-5.png)
![ZARTH in phase 1, the hunter closing on him](ruin-den-6.png)

The run itself, from the descent to ZARTH:

[ruin-den.mp4](ruin-den.mp4)

## Testing it

```sh
godot --headless --fixed-fps 60 --script tests/ruin_den.gd
```

27 checks, 0 failures. They cover: the scene is the Ruin Den's own and runs as
zone 2 with walking between waves; zone 2 asks for its own kill count (13 bodies,
3 husks, the boss); three doors stand between four chambers with three hard hats,
one cracked, eleven boot prints, the drill, the work order, the thermos, the dust
the 2.5D camera and a floor that reaches the south limit; every door is shut and unlit until its wave clears; the
hunter walks into chamber 2 and then 3 once the wave behind is cleared; the last
chamber has two walls and they rise when the boss arrives; and the real handoff
runs — the stage's own boss timer, the reveal, ZARTH as the boss, and the camera
and the hunter given back when the reveal ends.

```sh
godot --headless --fixed-fps 60 --script tests/zarth.gd
```

21 checks, 0 failures, on the fight itself: he is zone 2's boss and not a borrowed
one, brings his own name and 720 health, is built from the ruin rather than a
sprite sheet, stands up before he attacks, opens phase 1 on the Slam, raises an Arm
Wall that is solid stone and not a marking, shoves a hunter standing in it as it comes
up, reaches a hunter standing in the lane,
holds his ground instead of chasing, turns over at 60% health with the arena
answering it, brings the phase 2 set including fragments that fall on the hunter,
and dies by going out rather than down — fissures dark one by one, dust settled,
rubble left where it fell, zone cleared.

Two things the tests had to learn about the real game, both left in the code as
comments: a cleared chamber can hand the hunter a level, and the card screen
pauses the whole tree, so a scripted walk has to dismiss the offer (and any death
sequence made of tweens stops with it); and a husk leaves its patch where it
dies, so a scripted walk has to clear the ground it is standing on.

The full sweep is green after the additions: **1919 checks pass, 0 broken**.

## Playtest

`tools/playtest_bot.gd` now takes `--scene=`, so the bot can play any zone's own
arena:

```sh
godot --headless --fixed-fps 60 --script tools/playtest_bot.gd -- --scene=res://ruin_den.tscn --profile=aggressive
```

Run on the real scene with simulated input, the aggressive profile **fails at
44.5 s with 10 kills, 3 downs and 30 hits taken** — it dies in wave 2.

The same run with health topped up every frame (the capture aid `--ghost`, never
used to judge difficulty) clears the whole zone including ZARTH in **65.8 s**:
17/17 kills, 0 downs, 40 hits taken. So the zone is walkable and its waves, doors,
husks, reveal and boss all fire; the hunter simply meets zone 2's roster with
roughly one health bar. Either the transposed roster's first two waves soften, or a
run arrives at the Ruin Den with more than one zone of upgrades. That is the open
balance question, and it is not one to settle by quietly buffing the hunter.

The film is that `--ghost` run at 60 fps, encoded at 24 CRF: the descent and the
work order, wave 1 cleared and the first bulkhead opening, the walk through the
middle chambers, the far wall grinding apart and ZARTH standing up out of it, the
fight, and his fissures going out.

## Not done, and known

- **ZARTH's body is temporary geometry.** His design and sheet live in the Google
  Flow project, not in this repository, and nothing here invents a replacement
  character design. The fight is built against a body made of the same stone and
  fissures the zone is made of, which is what the sheet describes him as; when the
  sheet is exported into `art/enemies/`, set `sheet_texture` and `sheet_data` on
  `zarth.tscn` and his poses replace the blocks without touching `zarth.gd`.
- **No grunt summons.** The sheet's only summon is "2 grunts in 4P", so a solo
  ZARTH fights alone. Co-op scaling is not built; this build is single-hunter.
- **The seal is one gesture.** The walls rise when he arrives; the sheet's phase 2
  also has the room restructure as the fight goes on, which needs the arena to
  listen to him rather than the stage.
- **There is no exit portal.** The sheet's "a new passage breaks open in the left
  wall" needs a scene-level exit the stage does not have for any zone yet.
- **No music.** The sheet asks for heavy grinding industrial percussion with no
  release until the boss; `audio.gd` owns the beds and has not been given a zone 2
  bed, and this pass was told not to touch shared systems.
- **Hazard mismatch.** `Stage.ELEMENT_BY_ZONE[2]` is `shadow` while
  `Stage.ZONE_HAZARD[2]` is `flame`, so husks in the Ruin Den leave a fire pool.
  The sheet's hazard for this zone is physical rubble, which no element owns. Left
  as is rather than bending the element table.
- **The props are primitives.** The hard hats, drill, clipboard and thermos are
  boxes and cylinders at the right scale and position; modelled props are an art
  pass, not a world-building one.
- **Enemy art is untouched** as instructed. The zone's fragments of Zarth still
  wear the shared roster's sheets.
