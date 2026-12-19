# Zone pipeline | from document to a place you can walk

The environment is the part that has to be right before anything is modelled, so the
work is done in a fixed order. Each step has an artefact you can look at and argue
with, and none of them is code in a zone builder until the step before it is agreed.

```
legacy zone doc  →  layout spec  →  blockout (walkable)  →  gameplay captures  →  detail pass
   (lore)            (numbers)        (floors, walls)         (proof)             (props, light)
```

## 1. The source

`huntix-legacy/docs/zones/<ZONE>.md` plus `docs/bosses/<BOSS>.md`. Nothing about the
place is invented: sections, what happened in them and what was left behind come
from there.

## 2. The layout spec — `zones/<zone>.layout.json`

The layout is data, not code:

```json
{
  "zone": "ruin-den",
  "walkable": { "north": -4.1, "south": 11.5 },
  "sections": [
    { "name": "seal", "x0": 20.0, "x1": 34.0, "north": -6.2, "south": 12.6,
      "ceiling": 6.0, "threshold": -0.15, "note": "the pinch" }
  ]
}
```

- `x0`/`x1` — where the section runs.
- `north`/`south` — its wall line and its floor edge, which is what makes the
  tunnel pinch and open.
- `ceiling` — its height, so the place has a vertical scale as well as a width.
- `threshold` — floor level, for steps down into the wet sections and up out of them.
- `walkable` — the band the hunter is allowed in, which every section must contain.

Editing the spec changes the zone's shape with no code change. That is the point:
layout is a design decision, not an implementation detail.

## 3. The blockout — `zone_layout.gd`

`ZoneLayout.shell(spec, block, colours)` builds one floor, one wall line and one
roof per section, using the zone's own block function, so every zone keeps its own
materials while sharing the layout code.

The blockout is finished when you can walk the zone and tell which section you are
in from the shape alone — before a single prop is placed.

## 4. Proof — captures from the game camera

```sh
godot --path . --fixed-fps 60 --audio-driver Dummy --resolution 1280x720 --script tools/shot_ruin_beats.gd
godot --path . --fixed-fps 60 --audio-driver Dummy --resolution 1280x720 --script tools/shot_ruin_gameplay.gd
```

Never judge a blockout from a placed camera. `ruin-beat-*` walks the hunter to each
section and lets the zone's own camera frame it; `ruin-gameplay` is a moving frame.
Both exist because posed stills flatter a layout that does not work in play.

## 5. Detail, on top

Only now do props, history, torches and effects go in — and they are placed *against*
the layout (`ZoneLayout.section_at(spec, x)` says which section any point is in)
rather than becoming it.

## Testing

`tests/ruin_den.gd` asserts the zone builds from its spec: six sections, a floor and
a wall line for each, and the walkable band inside every one of them.

```sh
godot --headless --fixed-fps 60 --script tests/ruin_den.gd
```

## Where this pipeline stops today

- The Ruin Den is the only zone on it. City Breach still builds its own geometry, so
  the spec does not describe it yet.
- `ceiling` and `threshold` are honoured now: each section gets its own roof height,
  its own floor collider at its own level, and its torches at that level and wall.
  What is still fixed is the props' own heights, which belong to the detail pass.
- There is no authoring tool: the spec is edited by hand. A viewport that writes it
  would be the next step if the layout work keeps growing.

## Seeing what a still is actually showing

A zone still is only evidence if the frame it came from is the frame you think it is.
`tools/shot_zone.gd` prints the camera it rendered from at the moment of the capture:

```
CAM (8.7, 9.6, 16.9) rot (-24, 0, 0) hold false hunter (7.7, 0.0, -0.2)
```

Read it before believing the picture. A follow camera sits nine metres up and looks
24 degrees down, so the top of frame is the overhead canopy above the lane, not the
air beyond it — changes to roofs, walls or a background higher than that canopy do
not appear in the shot at all, even when they are correct.

To photograph a part of the zone the follow camera cannot reach, move the camera a
few frames before the capture:

```gdscript
if tick == SETTLE - 12:
	var cam: Camera3D = city.get_node_or_null("Camera")
	cam.global_position = Vector3(14.0, 14.0, 34.0)
	cam.look_at(Vector3(-6.0, 2.0, -8.0), Vector3.UP)
```

Then confirm the move landed: the printed `CAM` line changes and so does the still.
That check is the cheapest way to tell a real regression from a frame that never
contained the thing being changed.
