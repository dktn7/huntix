# City Breach • Beyond the parapet

![Freight, cooling and containment from the rail and the road](lower-street.jpg)

Read the pairs from top to bottom. The left views look across the southern edge. The right views show the same blocks from the opposite side of the playable floor. These controlled captures hold spawns and move Dabik between viewpoints. The HUD stays at the first wave.

## Walk the route

Start at the [stranded shuttle](district.md). After each wave, walk east through the open gate and head down to the south rail. The arrows on the lower service road point back toward the evacuation crossing. They belong to traffic below the deck. The hunter follows the gate lights above.

- Under the freight hoist, a pedestrian crossing runs between broken floor plates. Look for cables sagging between the deck supports.
- At the cooling works, the utility pipes run over the kerb. Tall glazed bays give way to extraction vents. Several adjacent supports have snapped.
- Near containment, rubble buries the crossing. One reflector survives. Across the road the protective fins buckle and their lights fail toward VRAEL's shutter.

This route is an interpretation of the [district history](city-bible.md). No new interactions, damage sources or playable shortcuts were added. The lower geometry sits beyond the movement bounds. Each block uses a separate MultiMesh for culling. The sky tint on weathered meshes follows surface orientation, height and proximity to containment. It adds no dynamic lights.

## Reproduce

After importing with the pinned engine, run from the project root with a display for the capture.

```sh
godot --headless --fixed-fps 60 --script tests/lower_street.gd
godot --headless --fixed-fps 60 --script tests/skyline.gd
godot --headless --fixed-fps 60 --script tests/courtyards.gd
godot --fixed-fps 60 --script tools/capture_lower_street.gd
```

The six PNGs appear under `.godot/street-*.png`. Recheck the full route on Android and verify frame time during the phase transition before release.
