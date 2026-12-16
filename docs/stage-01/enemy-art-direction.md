# Enemy art direction

The direction is set in the legacy docs, not invented here. This file quotes what
applies and records what the sheets have to do to meet it.

Sources: `huntix-legacy/docs/ENEMIES.md` (the three archetypes and their look),
`huntix-legacy/docs/ART-DIRECTION-OBLIQUE.md` (camera, sprite shape, palette).

## What the legacy docs say

**Camera and sprite shape**, from ART-DIRECTION-OBLIQUE.md:

- fixed oblique framing, floor receding upward, camera tilt 10–12° (11° default);
- characters are upright billboard sprites, authored for a 15–20° viewing intent,
  camera-facing at runtime;
- character sprites are portrait-oriented, about 2:3, upright and *slightly
  downward-facing*;
- no pure side-on framing, no top-down framing, no perspective distortion on the
  billboards.

**Palette**, per zone. City Breach is **charcoal, ember orange, neon pink accents**.

**The three creatures**, from ENEMIES.md:

| Enemy | Legacy line |
|---|---|
| Grunt | "Low-poly humanoid, cracked gate energy on skin, dull grey/brown tones. Variant: red-tinged for Zone 2+." |
| Ranged | "Slender low-poly figure, energy crystal embedded in chest/arm. Glows brighter when charging." |
| Bruiser | "Hulking low-poly mass, cracked gate ore plating. Dark stone/metal tones. 2× player height." |

The three archetypes, their numbers and their silhouettes are fixed by that doc:
a low-poly humanoid, a slender crystal bearer, and a hulking mass at twice the
player's height. They are creatures of the gate, not people.

## What the sheets have to do

1. **Low-poly forms.** Faceted planes, hard edges, visible angular facets. The
   current sheets are soft painted renders, which is the main thing that reads
   wrong against the world.
2. **Cracked gate energy.** Glowing fissures through the stone and the plating —
   ember orange in City Breach — that brighten during a wind-up. That glow is the
   telegraph language the ENEMIES.md telegraph table asks for.
3. **Charcoal, ember, neon pink.** Not the mid-brown and mid-blue the generator
   drifted into. The figures should be dark, with the ember glow and a pink accent
   reading against the road.
4. **Portrait cells, slightly downward-facing.** The frames are authored a little
   from above, as the oblique direction asks, and stay camera-facing.
5. **Eight frames for a walk and an attack**, four to six for a wind-up, a flinch
   and a death. Four-frame cycles read as sliding.

## Correction on the record

An earlier draft of this file invented a "city enforcement" direction — riot
police, spotters, wardens — on the assumption that the enemies had to match the
hunter's job. The legacy docs say the opposite: the enemies are gate creatures,
and their look is low-poly, cracked and dark. That draft is withdrawn; the
creature designs stay as they are.
