# Ruin Den | the layout, section to section

The environment is the thing that has to be right before any model goes in. A tunnel
of one width with props along it will not feel like a place however good the props
are, because there is nothing to tell you where you are. So the zone is laid out as
**six spaces in a row**, each with its own width, its own wall line and its own job.

## The run

```mermaid
flowchart LR
  A["1 · mouth<br/>wide, dark<br/>way in"] --> B["2 · run<br/>installed<br/>brick, conduit, door"]
  B --> C["3 · seal<br/>pinch<br/>poured plug, gap"]
  C --> D["4 · collapse<br/>opens out<br/>floor broken, roof down"]
  D --> E["5 · gallery<br/>long, low<br/>drill, the trail"]
  E --> F["6 · arena<br/>widest<br/>ZARTH is the wall"]
```

## The sections

| # | Section | x range | Wall line (north) | Floor edge (south) | What it is for |
| --- | --- | --- | --- | --- | --- |
| 1 | mouth | −18 → 2 | −10.5 | 15.0 | The way in. Dark, wide, the shaft behind you. Nothing to fight yet. |
| 2 | run | 2 → 20 | −10.5 | 16.0 | The place as it was worked: brick, conduit, tray, tubes, the door. |
| 3 | seal | 20 → 34 | −6.2 | 12.6 | **The pinch.** Walls close in, the plug blocks the way, the lane passes through the gap they never closed. |
| 4 | collapse | 34 → 62 | −12.6 | 18.4 | It opens out again and the roof is down: dust, drifts, the daylight crack. The widest space before the arena. |
| 5 | gallery | 62 → 96 | −9.6 | 14.2 | Long and lower: the drill face, the crew's trail, the drain. The run's end. |
| 6 | arena | 96 → 132 | −13.2 | 20.4 | The chamber where the far wall is ZARTH. Widest of all, and the walls close again when he wakes. |

The walkable band (−4.1 to 11.5 in z) sits inside every section, so the walls move
and the floor changes without the hunter ever stepping into geometry.

## How it is built

- `SECTIONS` in `ruin.gd` is the single source of the layout: name, x range, wall
  line, floor edge.
- The floor is one slab **per section**, so its depth changes with the section.
- The north wall's panels are placed at each section's own wall line, so the tunnel
  visibly pinches at the seal and opens at the collapse.
- Everything else — props, history, torches — is placed *against* that layout
  rather than being the layout.

## What this does not do yet

- **Height.** The roof height now comes from each section in the spec — the seal is
  the lowest at 6.0 and the collapse the highest at 9.4 — but nothing is built to
  use that height yet: no beams, no lowering ceiling, no shaft in the collapse.
- **Turns.** It is still one straight run. A bend, or a chamber that opens sideways,
  would break the corridor feeling more than any prop can.
- **Thresholds.** The changes between sections are gradual. Sharp thresholds — a
  doorway, a step down, rubble you climb over — are what a player reads as a new place.
