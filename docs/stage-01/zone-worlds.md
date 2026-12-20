# What a zone is, and how its world gets built

Status: zones 1 and 2 are built places. Zones 3 and 4 are **numbers only** —
rosters, curve, element and boss differ, the street does not. This file is the
interface between the three layers that make a zone, so a new zone is built once
rather than invented three times. The Ruin Den is `ruin_den.tscn`: its own
scene, its own builders and its own chambers, documented in
[ruin-den.md](ruin-den.md).

Written after checking the code rather than the plans: everything named here is in
the tree, with the file that owns it, and the zone designs were read out of the
legacy docs rather than remembered. It sits on the zone stack, because
`ELEMENT_BY_ZONE`, `ZONE_HAZARD` and the void and storm zones only exist there.

## What exists today

**One street, four courtyards.** `city_breach.tscn` is a single street of four
courtyards, each `Stage.BLOCK` (36 m) wide along x. `crossings.gd::courtyard()`
builds each one from parts, not from a modelled scene:

- a deck slab skinned by `yard.gdshader`, which takes `centre` and `district` and
  draws a different floor per district,
- boundary walls with a tinted trim, barriers and pillars from the modular set,
- gate posts and guide lights that open once the courtyard behind is clear,
- rails, rubble, fire, and the lights that go with them,
- and a `match index` block of bespoke landmarks: freight hoist, loading doors,
  dock stops, marked pad.

**Zone is data.** `Stage.zone` (`@export_range(1, 4)`) drives `ZONE_BREED`,
`CORRUPTED_BY_ZONE`, `HUSKS_BY_ZONE`, `ELEMENT_BY_ZONE`, `ZONE_HAZARD` and the
`ZoneCurve` multipliers, and since `zone_content.gd` it also selects the zone's
own waves, boss scene and boss spawn. What it still does not select is the world:
every zone fights in the same four courtyards, and the three later bosses are
KIBAD and THYXIS designed but not built, so a zone with no boss of its own ends
on VRAEL. ZARTH is built and the Ruin Den ends on him.

**Enemy identity per zone is art, not world.** `enemy.gd::set_zone_look()` plus
`tools/zone_sheets.gd` recolour and reframe the bodies per zone.

## What a zone selects now

`zone_content.gd` holds one row per zone: name, waves, boss scene, boss spawn.
`Stage.waves()`, `Stage.boss_scene()`, `Stage.boss_spawn()` and
`Stage.kill_total()` read it, and the HUD and the playtest bot count kills from
`kill_total()` instead of a constant, so a zone reports its own numbers.

- Zone 1's row is the authored set and a test pins it to `Stage.WAVES` so it
  cannot drift.
- Zones 2 to 4 carry the legacy rosters with the bodies this build has. The
  mapping is written in `zone_content.gd`, including where a legacy body has no
  equivalent yet: the Shadow Core's Lumen Hound and Null Choir are carried by the
grunt and ranged bodies until real ones exist.
- A zone whose boss is empty falls back to `Stage.BOSS_SCENE`. KIBAD and THYXIS
  need scenes and art before zones 3 and 4 stop ending on VRAEL; ZARTH is built
  and the Ruin Den ends on him.

## What a zone still needs before it plays as its own place

| Layer | What it needs | Owner |
| --- | --- | --- |
| World | Its own courtyards and landmarks, `Stage.SOUTH` and `BLOCK` rows, spawn markers, `slot_bounds`, a `district` index in `yard.gdshader`, gating that works for its layout | environment (codex) |
| Fight | `WAVES` rows, breed and corruption rows, husk counts, boss scene and `BOSS_SPAWN`, `ZONE_HAZARD`, and spawns that actually open the zone's hazard in its courtyards | enemy AI (me) |
| Art | Enemy zone sheets, hazard footprint and debris, bolt element, spell flashes, landmark dressing | me with the particle owner |
| Flow | A row in the progression zone table (id, name, stage scene, tier, shop price, speed cutoffs), the HUD name, the entrance and the result screen | progression |
| Audio | A zone bed and the barks the enemies already emit | audio |

Nothing in that table is a rewrite: each layer already has its hook. What is
missing is content per zone, in that order, because the world decides where a
fight can happen.

## How the world gets built

1. **Meshes.** Legacy City Breach models come from `huntix-legacy` and live in
   `art/breach/`: 19 meshes, a shared colormap copied beside them (capital `T`
   matters on Linux), and the weathering shader for soot. The recipe for copying
   and rebuilding them is in [district.md](district.md).
2. **Structure from parts.** A courtyard is `slab()` calls and modular pieces
   (`street.place(BARRIER/PILLAR)`), placed in code, so a new layout is data with
   no new binary art.
3. **Skin.** `yard.gdshader` per district, `city.gd` for atmosphere and impact
   effects, `crossings.gd` for fire, rubble and lights.
4. **Verify.** `tests/courtyards.gd`, `tests/landmarks.gd`, `tests/depth.gd` and
   `tools/capture_zones.gd` cover the structure here; the rendered captures are
   what the owner judges. Codex's skyline pass adds `tests/skyline.gd` on its own
   branch.

## The three unbuilt zones

The design material exists and does not have to be invented:
`huntix-legacy/docs/ZONES.md` is the zone table and `huntix-legacy/docs/zones/`
holds a file per zone. They are read-only reference, as the repo rules say. What
follows is only what those files specify.

| Zone | Legacy name | Boss | Tone and palette | Ground |
| --- | --- | --- | --- | --- |
| 1 | City Breach | VRAEL | broken street, charcoal and orange fire glow, cracked asphalt with gate fissures | fire pools from the boss |
| 2 | Ruin Den | ZARTH, earth tank | collapse site the city was built over: dark grey and deep brown, red-gold fissures as the primary light, one cold work light, dust haze (`ZONES.md` says a faint green gate glow; the zone sheet, which the build follows, says red-gold) | rubble columns narrow the fighting floor at the edges; no elemental ground |
| 3 | Shadow Core | KIBAD, rogue angel | the void between worlds, black and deep purple with white cracks and silver light; floating debris that orients toward the boss, shadow tendrils that do not block movement, silver cracks that brighten with his bursts | shadow pools, visual only in the legacy MVP |
| 4 | Thunder Spire | THYXIS, thunder beast | a storm ridge above the city, dark navy and electric blue with white lightning; paw prints pressed into fused stone, scorched resting circles, wind-blown debris | storm charge |

The rosters are written down too — the Ruin Den introduces the ranged body as a
Debris Caster whose rubble throw stuns for 0.3 s, and pairs it with Rubble Shards
and Foundation Blocks. Both later bosses restructure their arena rather than
standing in it: ZARTH closes the walls in his second phase, KIBAD's entry floods
the zone with white-gold light.

What is missing is not design, it is build: the Ruin Den is a built place now,
but zones 3 and 4 still fight in zone 1's courtyards, KIBAD and THYXIS have no
scenes, and none of the later bosses has final art.

## An element mapping that fights the design

The code disagrees with the legacy table, and guessing would bake the mistake
into a zone:

- `ELEMENT_BY_ZONE` reads `{1: flame, 2: shadow, 3: void, 4: lightning}` and its
  comment names a "Vault" that does not exist — the legacy zones are City Breach,
  Ruin Den, Shadow Core and Thunder Spire.
- `ZONE_HAZARD` reads `{2: flame, 3: void, 4: lightning}`. The legacy Ruin Den's
  hazard is physical — rubble that narrows the floor — so a fire pool under its
  husks contradicts the design.

The reading that matches both zone 1's behaviour and the legacy table: zone 1
City Breach flame, zone 2 Ruin Den physical or stone, zone 3 Shadow Core void,
zone 4 Thunder Spire lightning. That is one line in `stage.gd` plus a decision
on what the Ruin Den's husks leave behind, and it belongs to whoever owns the
element table.

## Division of work

- **Environment**: geometry, courtyard builders, gating, lighting, landmarks.
- **Particles**: the `Fx` stack, zone looks, motes.
- **Enemy AI**: rosters, hazards, hazard spawns, bosses, the element each zone
  fights in.
- **This file**: the checklist. Keep it current as zones land, and do not let a
  zone be called built until its world row is real.
