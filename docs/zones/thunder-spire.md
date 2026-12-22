# Thunder Spire — Zone 4

- **Scope and status** — playable fixture. The zone runs its own waves, its own layout and its own dressing; it has no boss of its own yet, so the stage falls back to VRAEL.
- **Author and dates** — built 2026-12-22. Branch `feat/zone-docs`, base `4f44c87a`, tested `45b396b8`, PR #28 (earlier passes: #26, #27).
- **Backdrop** — `art/zones/thunder-spire-bg.webp`, the Flow painting for this zone, wired through the layout spec. The palette is taken from it: dark navy, electric blue, storm grey, pale crystal blue, no warm light.
- **Sources** — `huntix-legacy/docs/zones/THUNDER-SPIRE.md` (zone brief), `huntix-legacy/docs/bosses/THYXIS.md` (boss, not yet built). No owner decisions have changed the brief.
- **Entry** — `godot --path . --fixed-fps 60 --audio-driver Dummy --resolution 1280x720 --script tools/shot_zone.gd -- --scene=res://thunder_spire.tscn --out=thunder-spire.png` for a still; `tools/walk_zone.gd` with the same arguments for the walkthrough (add `--seconds=10` to reproduce the committed clip). Zone selection is `Stage.zone = 4` in `thunder_spire.tscn`. Spawn is the threshold section at x -18, camera is the zone's own perspective rig (fov 32, pitch 20, frame 12.4).
- **Ownership** — `thunder_spire.gd`, `thunder_spire.tscn`, `zones/thunder-spire.layout.json`, `tests/thunder_spire.gd`. Shared dependencies: `city.gd` (base class, codex's work — additive changes only), `zone_layout.gd`, `stage.gd`, `zone_content.gd`. Missing asset: THYXIS's scene, so the zone ends on VRAEL.

## What happened here

| Before the incident | Cause of change | Evidence visible from the route | What the player can infer |
| --- | --- | --- | --- |
| An exposed high-altitude ridge, already battered by natural storm systems, with a wolf living on it. | Gate energy bled into the weather and neither let go. Lightning struck the same points until the stone fused; wind compressed the charge into crystal. | Fused ledges with a seam of charge between each plate; crystal outgrowths leaning in over the lane; scorched circles where the lightning struck around something and never at it; paw prints pressed into the stone. | The storm built itself a home, and the wolf was here before the Spire was this tall. Nobody built this and nobody lives here now except what the charge got into. |

## Walkthrough

| Beat | Landmark and sightline | Spawn, clear space and boundaries | What opens or changes |
| --- | --- | --- | --- |
| Entry and wave 1 | Threshold: the ridge the hunter climbs onto, storm already overhead. | Spawn at x -18, walkable band z -4.1 to 11.5, south limit 18.1 in this block. | Entry portal lit; the way out stays shut. |
| Crossing and wave 2 | Ascent: the first climb, crystal outgrowths on both sides. | Band widens to z 15.0. | Wave 2 spawns. |
| Crossing and wave 3 | Ridge: the lane pinches between fused columns. | Band narrows to z 13.0. | Wave 3 spawns. |
| Reveal and phases | Charge: the long approach, lightning scars under the stone. | Band widens to z 16.0. | Boss timer starts at the arena. |
| Defeat, exit and restart | Arena: the top, open platform, no ceiling worth the name. | Band to z 20.0, hunter limit 17.5. | Exit portal opens on clear; walking into it records the clear. |

## Collision and effects

| Object and location | Solid, breakable, traversable or scenery | Shape, feedback and reset | Chase or escape test |
| --- | --- | --- | --- |
| Fused ledges, whole lane | Solid | One `StaticBody3D` per section, sized to the stage's south limit; contact feedback through the shared `street_contact.gd` | Walked end to end in the walkthrough |
| Charge seams between plates | Scenery | Unshaded lines on the floor; no collider | — |
| Crystal outgrowths along the lane edges | Scenery | No collider; they stand outside the walkable band on both sides | Not reachable, so not walkable-through |
| The Spire's columns in the middle distance | Scenery | No collider; all outside the walkable band | Not reachable |
| Scorched circles, paw prints, the fur tuft | Scenery | Flat dressing on the stone; no collider | — |
| Entry and exit portals | Traversable | Distance check under 2 units; exit shut until the zone is cleared | The win handler releases the exit; the 2-unit portal entry check is not exercised by the test |

## Evidence for the next pass

- Godot `4.8.stable.official.6b1d9928d`, Compatibility renderer, Windows x86_64, keyboard input, `--fixed-fps 60 --audio-driver Dummy`.
- `tests/thunder_spire.gd` 11/11; `tests/stage.gd` 54/54; `tests/zone_content.gd` 31/31.
- Walkthrough: `docs/stage-01/thunder-spire-walk.mp4` (10 s, 30 fps, HUD visible, normal speed with a jump and a blink). Still: `docs/stage-01/thunder-spire.png`.
- Missing coverage: the 2-unit portal entry check is not exercised by the test, only the win handler that opens it; no chamber crossings; no boss, so the reveal and phase beats are unrecorded; the brief's "silence at the top" beat before the boss is an audio cue and is not implemented.

| Priority | Defect and exact reproduction | Expected result | File and next owner | Retest evidence |
| --- | --- | --- | --- | --- |
| P1 | The fur tuft near the entrance is a 0.5-unit clue at x -12.4, z -5.2; the walkthrough passes it without the camera settling on it. | A recording that shows the clue reading at hunter scale, or the clue made readable from the lane. | `thunder_spire.gd` `_build_tunnel` — next zone pass | Not yet shown |
| P2 | THYXIS has a sheet but no scene, so the zone ends on VRAEL. | The zone's own boss. | `thyxis.gd` / `thyxis.tscn` — not started | — |
| P2 | The "silence at the top" beat is not implemented. | One beat of total silence before the boss, then the wind resumes. | `audio.gd` (Freebuff's) — needs coordination | — |
