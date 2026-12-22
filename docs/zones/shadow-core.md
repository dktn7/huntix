# Shadow Core — Zone 3

- **Scope and status** — playable fixture. The zone runs its own waves, its own layout and its own dressing; it has no boss of its own yet, so the stage falls back to VRAEL.
- **Author and dates** — built 2026-12-22. Branch `feat/zone-docs`, base `4f44c87a`, tested `45b396b8`, PR #28 (earlier passes: #25, #27).
- **Backdrop** — `art/zones/shadow-core-bg.webp`, the Flow painting for this zone, wired through the layout spec. The palette is taken from it: violet void, white lightning, dark grey-purple stone, blue crystal accents.
- **Sources** — `huntix-legacy/docs/zones/SHADOW-CORE.md` (zone brief), `huntix-legacy/docs/bosses/KIBAD.md` (boss, not yet built). No owner decisions have changed the brief.
- **Entry** — `godot --path . --fixed-fps 60 --audio-driver Dummy --resolution 1280x720 --script tools/shot_zone.gd -- --scene=res://shadow_core.tscn --out=shadow-core.png` for a still; `tools/walk_zone.gd` with the same arguments for the walkthrough (add `--seconds=10` to reproduce the committed clip). Zone selection is `Stage.zone = 3` in `shadow_core.tscn`. Spawn is the threshold section at x -18, camera is the zone's own perspective rig (fov 32, pitch 18, frame 13.2).
- **Ownership** — `shadow_core.gd`, `shadow_core.tscn`, `zones/shadow-core.layout.json`, `tests/shadow_core.gd`. Shared dependencies: `city.gd` (base class, codex's work — additive changes only), `zone_layout.gd`, `stage.gd`, `zone_content.gd`. Missing asset: KIBAD's scene, so the zone ends on VRAEL.

## What happened here

| Before the incident | Cause of change | Evidence visible from the route | What the player can infer |
| --- | --- | --- | --- |
| Nothing. The zone was absence — a vacuum of shape and sound, no creatures, no memory, no motion. | Kibad was banished into it. His celestial presence burned against the dark continuously until the shadows moved, then clustered, then learned. | Shadows that orbit the arena and lean toward the light; silver cracks that run through the floor and the distant walls; broken arches and their platforms still hanging in the void. | The dark developed awareness by standing too close to divine rage. The things here are not hostile in a simple way — they are worshipful. |

## Walkthrough

| Beat | Landmark and sightline | Spawn, clear space and boundaries | What opens or changes |
| --- | --- | --- | --- |
| Entry and wave 1 | Threshold: a shelf of stone with the void already past its edge. | Spawn at x -18, walkable band z -4.1 to 11.5, south limit 18.1 in this block. | Entry portal lit; the way out stays shut. |
| Crossing and wave 2 | Drift: the first stretch of open void, debris hanging over the lane. | Band widens to z 15.0. | Wave 2 spawns; the lane continues east. |
| Crossing and wave 3 | Choir: the floor narrows and the arches lean in. | Band narrows to z 13.0. | Wave 3 spawns. |
| Reveal and phases | Reach: the long approach, cracks running under the stone. | Band widens to z 16.0. | Boss timer starts at the arena. |
| Defeat, exit and restart | Arena: the far end, where the light in the middle of the zone stands. | Band to z 20.0, hunter limit 17.5. | Exit portal opens on clear; walking into it records the clear. |

## Collision and effects

| Object and location | Solid, breakable, traversable or scenery | Shape, feedback and reset | Chase or escape test |
| --- | --- | --- | --- |
| Floor ribbon, whole lane | Solid | One `StaticBody3D` per section, sized to the stage's south limit; contact feedback through the shared `street_contact.gd` | Walked end to end in the walkthrough; no sinking at the south edge after the collider fix in #27 |
| Floating debris (shards, platform fragments, splinters) | Scenery | No collider; they breathe and lean toward the arena | Not walkable, not blocking |
| Shadow tendrils at the lane edges | Scenery | No collider by design — the brief says they are not solid enough to block movement; they sway and lean toward the light | Visible only in motion |
| Silver cracks, floor and distant walls | Scenery | Unshaded lines; brighten on Radiant Burst once KIBAD exists | — |
| Entry and exit portals | Traversable | Distance check under 2 units; exit shut until the zone is cleared | The win handler releases the exit; the 2-unit portal entry check is not exercised by the test |

## Evidence for the next pass

- Godot `4.8.stable.official.6b1d9928d`, Compatibility renderer, Windows x86_64, keyboard input, `--fixed-fps 60 --audio-driver Dummy`.
- `tests/shadow_core.gd` 11/11; `tests/stage.gd` 54/54; `tests/zone_content.gd` 31/31.
- Walkthrough: `docs/stage-01/shadow-core-walk.mp4` (10 s, 30 fps, HUD visible, normal speed with a jump and a blink). Still: `docs/stage-01/shadow-core.png`.
- Missing coverage: the 2-unit portal entry check is not exercised by the test, only the win handler that opens it; no chamber crossings, so the doors between sections are open rather than gated; no boss, so the reveal and phase beats are unrecorded; no audio pass.

| Priority | Defect and exact reproduction | Expected result | File and next owner | Retest evidence |
| --- | --- | --- | --- | --- |
| P1 | The zone is close to too dark to play. Load `shadow_core.tscn` and walk the lane; the floor reads only where a pool falls. | The ribbon readable along its whole length without losing the void. | `shadow_core.gd` `_build_light` — next zone pass | Walkthrough shows the floor reading under the pools but falling away between them |
| P2 | The tendrils cannot be judged from a still; the walkthrough is the only evidence and it is 10 s. | A longer recording that passes the lane edges at normal speed. | `tools/walk_zone.gd` — next pass | — |
| P2 | KIBAD has a sheet but no scene, so the zone ends on VRAEL. | The zone's own boss. | `kibad.gd` / `kibad.tscn` — not started | — |
