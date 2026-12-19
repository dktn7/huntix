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
- **A caged lamp over the mouth of the run**, still burning: the only city light that
  reaches this far in, and what makes the entrance legible at all.
- **A cable tray over the conduit**, carrying the run's bundles with droppers into the
  boxes, and the board's own `14-B` stencilled over the junction box.
- **Two service tubes**, one still working and one dead and hanging by a single end:
  the stretch was powered, and then it was not.
- **A fire point by the door** — the board's own kit, still on the wall.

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

- **The crew's prints** now carry all the way to the drill at x=21 — the last of
  them beside the bit — and stop there. Nothing comes back.
- **A second line** enters behind them at a different stride, stops a third of the
  way in, and turns back out. **Two helmets lie where the search turned around** —
  not the crew's, and never collected. That is the sealing attempt told as tracks
  instead of as a document.
- **Their lamp** lies where they dropped it, and it is why those tracks are the only
  ones a player can read at the west end of the tunnel.

### 5. The city above, unaware

- **A hairline crack in the roof** at x=64 with a cold slice of daylight falling
  through it into the dark, and the pale pool it makes on the floor.
- **A floor drain** at x=86, still working, still dripping, with a little of the
  street's light coming down the shaft with the water. The city's water has to go
  somewhere, and it goes here, into a place the city has no idea exists.

## What it changes

| | Before | After |
| --- | --- | --- |
| The tunnel's age | one material, one mood | three ages: installed, sealed, hardened |
| Evidence of the collapse | the five props | the props plus the people who came after them |
| Why it is sealed | not stated | a plug, half poured, with the attempt still on it |
| The city above | absent | one crack and one drain, both still leaking |
| Light in the middle chambers | fissure pools only | a work lamp on the scaffold, a hand lamp by the door |
| Light at the two ends | the entrance and the drain were black | a caged lamp over the mouth, the street's light down the drain shaft |
| Walking through scenery | the midground columns stood inside the hunter's reach | every column now sits behind z -4.1, his own north limit |

## Seeing it

```sh
godot --path . --fixed-fps 60 --audio-driver Dummy --resolution 1280x720 --script tools/capture_ruin_world.gd
```

Six framed stills, `docs/stage-01/ruin-world-0..5.png`, one per place above, taken
with the camera placed rather than followed so each can be read on its own.

Two sets, and they are not interchangeable. The `ruin-world-*` stills put the
camera where the subject is, which is how they stay legible — and why they are not
what a player sees. The honest reference for spacing, scale and light is
`ruin-beat-0..5.png`:

```sh
godot --path . --fixed-fps 60 --audio-driver Dummy --resolution 1280x720 --script tools/shot_ruin_beats.gd
```

That tool walks the hunter to each beat and lets the zone's own follow camera do
the framing, so a still cannot flatter the room. `tools/shot_ruin_gameplay.gd` and
`tools/shot_ruin_boss.gd` do the same for a moving frame and for the duel.

## Testing it

`tests/ruin_den.gd` asserts the world is in the level rather than only describable:
the run's junction box and access door, the plug with its four cement bags, the
hand pump, the crew's twenty-one prints carrying on to the drill, the second set of
thirteen prints and the two helmets at the end of them, the daylight crack, and the
drain with its drip. 34 checks, 0 failures.

## Look: surface, light and ink

The zone is built from boxes, so the look is carried by the materials and the
camera environment rather than by modelled detail:

- Every unshaded surface gets a generated noise albedo (triplanar, so boxes need
  no UVs) and a noise normal map, at a frequency set by what the surface is —
  laid brick, broken stone, fine earth.
- `DIFFUSE_TOON` and `SPECULAR_TOON` band the light instead of smearing it, and a
  rim term keeps stone separate from the dark behind it.
- The ink edge is a grown, front-culled black shell in each material's `next_pass`:
  one extra pass, no extra nodes.
- The camera environment adds glow, an ACES tonemap and a small colour grade.

The project renders with `gl_compatibility` on desktop and mobile. Glow intensity
and bloom, SSAO, tonemapping and the grade all render there — an A/B capture of the
same frame with SSAO on and off differs, and two captures of the same settings are
identical, so the difference is the effect and not capture noise. Glow strength and
the glow blend mode are Forward+ only, so they are left out rather than set and
silently ignored.

## Honest limits

- The history is built from primitives with no authored textures, like the rest of
  the zone: the shapes and the lighting say what the objects are, and an art pass
  is still owed.
- The plug's chalk is a `Label3D`; the sealing crew's handwriting is not modelled.
- The seam of daylight is a translucent slab and a dim omni, not a real light shaft
  or volumetric fog — the engine build has no volumetric lighting configured.
- The two helmets are the same hat primitive as the crew's three, renamed, so a
  careful player reads them as helmets before they read them as a second crew.
- The seepage stains and the dust drifts are the faintest things in the pass. The
  stains were lifted to a mineral tone and the wall seam lights raised to carry
  them, but at gameplay light levels they still read only up close; the stills use
  a placed camera for the same reason. A texture pass is the real fix.
- The look pass is not profiled on Android: glow, the extra ink pass and the
  generated textures all cost, and the target is a phone.
- Enemies, the boss and Dabik are still pixel-art sprites against an illustrated
  environment; whether they get the same treatment is an open art decision.
- The props are meshes without collision, like the rest of the zone's scenery: the
  tunnel's walls and limits are what stop the hunter, so decor is kept out of his
  reach rather than made solid.
