# What a zone is, and how its world gets built

Status: zone 1 is a built place. Zones 2 to 4 are **numbers only** — rosters, curve,
element and boss differ, the street does not. This file is the interface between
the three layers that make a zone, so a new zone is built once rather than
invented three times.

Written after checking the code rather than the plans: everything named here is in
the tree, with the file that owns it. It sits on the zone stack, because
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

**Zone is data.** `Stage.zone` (`@export_range(1, 4)`) drives `WAVES`,
`ZONE_BREED`, `CORRUPTED_BY_ZONE`, `HUSKS_BY_ZONE`, `ELEMENT_BY_ZONE`,
`ZONE_HAZARD`, `ZoneCurve` multipliers, the boss scene and `BOSS_SPAWN`. Change
the number and the fighters change; the world does not.

**Enemy identity per zone is art, not world.** `enemy.gd::set_zone_look()` plus
`tools/zone_sheets.gd` recolour and reframe the bodies per zone.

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

| Zone | Name in code | Element | Ground hazard | World |
| --- | --- | --- | --- | --- |
| 2 | Ruin Den | flame (per `ELEMENT_BY_ZONE`) | `FirePool` per `ZONE_HAZARD` | not built |
| 3 | Shadow Core | shadow | `VoidZone` per `ZONE_HAZARD` | not built |
| 4 | Thunder Spire | lightning | `StormZone` per `ZONE_HAZARD` | not built |

Two things need the owner before these can be built honestly:

- **The layouts and the lore.** The only written world material in the repo is
  [city-bible.md](city-bible.md), and it describes *City Breach* — the material
  flow into the containment lab, the freight hoist, the pipes. There is no
  equivalent for zones 2 to 4, and `huntix-legacy` has not been mined for them
  yet. Inventing their look would break the rule that art direction comes from
  the legacy docs.
- **An element disagreement in the code.** `ELEMENT_BY_ZONE` says zone 2 speaks
  shadow and zone 3 void; `ZONE_HAZARD` says zone 2's husks leave a *fire pool*
  and zone 3's leave a void rift. Both cannot be right: either the Ruin Den burns
  and the names in the comment above `ELEMENT_BY_ZONE` shift by one, or zone 2 is
  the Shadow Core and its husks should leave a shadow ground effect, which does
  not exist yet (`BleedZone` is enemy-only and takes no scene).

## Division of work

- **Environment**: geometry, courtyard builders, gating, lighting, landmarks.
- **Particles**: the `Fx` stack, zone looks, motes.
- **Enemy AI**: rosters, hazards, hazard spawns, bosses, the element each zone
  fights in.
- **This file**: the checklist. Keep it current as zones land, and do not let a
  zone be called built until its world row is real.
