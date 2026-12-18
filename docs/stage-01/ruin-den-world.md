# Ruin Den | the world under the look

The zone had the props its sheet lists — hard hats, the drill, the work order, the
thermos, the boot prints — and no sign of why any of them were there. That is the
tip of the iceberg. This pass builds the part under the waterline: the history the
legacy sheets say happened, laid into the tunnel in the order it happened, so the
place can be read rather than merely seen.

Everything here comes from `huntix-legacy/docs/zones/RUIN-DEN.md` and
`docs/bosses/ZARTH.md`. Nothing is invented, and nothing is labelled in-game: the
player discovers it by walking east, which is the only direction the zone allows.

## The history, in the sheets' words

- The cavity was there for generations, under a city that never surveyed it.
- A utility crew cut into it during routine excavation — extension of a conduit,
  standard depth, seven workers on the day shift.
- The ground gave way. The gate energy that had been settling in the hollow
  answered the intrusion.
- "Some died in the first breach. Some in the sealing attempts. Some in the years
  after, trapped by the shifting weight of the ruin while the gate energy kept
  leaking into the fractures below."
- The collapse was reported, the missing were filed, the site was sealed at surface
  level and the project rerouted.
- "That was the last anyone above thought about it."

## Reading the tunnel west to east

The zone is one lane running east, so the history is laid out as a sequence rather
than a set of scenes: what the place was, what was done to it, and what it did
afterwards.

### 1. The run, as it was (x −18 to 20)

- **Brick coursing** seven courses high along the whole west stretch, still square
  and still level: nobody built the tunnel, it was installed.
- **Conduit and hangers** running the length of it, with a **junction box** whose
  door hangs open on one hinge.
- **The access door**, warped and propped open — the crew came through here, and
  nobody has closed it since.
- **A hand lamp on the floor** by the door, still lit, dropped rather than put down.

### 2. The seal they gave up on (x 24 to 34)

- **A poured concrete plug** across the tunnel, 3.8 units high, stopping well short
  of the roof: they were closing this and did not finish.
- **Formwork boards** still nailed to its west face, and the compaction boards over
  the gap they never closed.
- **Four bags of cement**, hard-set and slumped where they were dropped.
- **A scaffold, a plank and a hand pump**, left on the crew's side of the plug.
- **A work lamp on the scaffold**, still burning — the only light in this stretch.
- **Chalk on the plug**: `14-B / SEAL 2`. The run number from the work order, and
  the second attempt to close it.

### 3. The years after (x 34 to 124)

- **Mineral seepage** under the cracks: pale stains running down the wall, because
  water found its way in long before anyone else did and is still finding it.
- **Dust drifts** banked against the wall foot where nothing has walked.
- **Fissures** in the floor and the wall, red-gold and pressurised: the gate energy
  that never left.

### 4. Two sets of prints, not one

- **The crew's prints** now carry all the way to the drill at x=21, and stop there.
  Nothing comes back.
- **A second line** enters behind them at a different stride, stops a third of the
  way in, and turns back out. **Two helmets lie where the search turned around** —
  not the crew's, and never collected. That is the sealing attempt told as tracks
  instead of as a document.

### 5. The city above, unaware

- **A hairline crack in the roof** at x=64 with a cold slice of daylight falling
  through it into the dark, and the pale pool it makes on the floor.
- **A floor drain** at x=86, still working, still dripping. The city's water has to
  go somewhere, and it goes here, into a place the city has no idea exists.

## What it changes

| | Before | After |
| --- | --- | --- |
| The tunnel's age | one material, one mood | three ages: installed, sealed, hardened |
| Evidence of the collapse | the five props | the props plus the people who came after them |
| Why it is sealed | not stated | a plug, half poured, with the attempt still on it |
| The city above | absent | one crack and one drain, both still leaking |
| Light in the middle chambers | fissure pools only | a work lamp on the scaffold, a hand lamp by the door |

## Seeing it

```sh
godot --path . --fixed-fps 60 --audio-driver Dummy --resolution 1280x720 --script tools/capture_ruin_world.gd
```

Six framed stills, `docs/stage-01/ruin-world-0..5.png`, one per place above, taken
with the camera placed rather than followed so each can be read on its own.

## Testing it

`tests/ruin_den.gd` asserts the world is in the level rather than only describable:
the run's junction box and access door, the plug with its four cement bags, the
hand pump, the crew's eighteen prints carrying on to the drill, the second set of
thirteen prints and the two helmets at the end of them, the daylight crack, and the
drain with its drip. 34 checks, 0 failures.

## Honest limits

- The history is built from primitives with no authored textures, like the rest of
  the zone: the shapes and the lighting say what the objects are, and an art pass
  is still owed.
- The plug's chalk is a `Label3D`; the sealing crew's handwriting is not modelled.
- The seam of daylight is a translucent slab and a dim omni, not a real light shaft
  or volumetric fog — the engine build has no volumetric lighting configured.
- The two helmets are the same hat primitive as the crew's three, renamed, so a
  careful player reads them as helmets before they read them as a second crew.
