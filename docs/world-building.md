# Building a playable Huntix zone

## Read before placing anything

Start with the owner's [zone progression](https://github.com/dktn7/huntix-legacy/blob/b02d573976b073a5136de0072de5d4c1bb86c49f/docs/ZONES.md), [City Breach brief](https://github.com/dktn7/huntix-legacy/blob/b02d573976b073a5136de0072de5d4c1bb86c49f/docs/zones/CITY-BREACH.md), [3D world spec](https://github.com/dktn7/huntix-legacy/blob/b02d573976b073a5136de0072de5d4c1bb86c49f/docs/WORLD3D.md) and [asset pipeline](https://github.com/dktn7/huntix-legacy/blob/b02d573976b073a5136de0072de5d4c1bb86c49f/docs/WORLDASSETPIPELINE.md). These links pin the source revision. Check for later owner changes before expanding the zone. Apply the visual direction in Godot. The older Three.js code and lane measurements describe the previous implementation.

Then check [the district record](stage-01/city-bible.md), [contact behaviour](stage-01/contact.md), [agent checks](../AGENTS.md) and the [zone design proposal](https://github.com/dktn7/huntix/pull/17). A roster change alone does not establish a new location.

**Separate the brief from prototypes.** The original district is a classified industrial research site. Its broken equipment tells a story without tooltips, actions or rewards. The green panel still grants access to a ruined facility. It does not invite a button press. The existing Metro shortcut, clinic heal and Grid Pulse came from the playable prototype in [6e15b77](https://github.com/dktn7/huntix/commit/6e15b77). They remain functional here. Do not copy them into other zones or treat them as approved lore. Record any new interaction separately from scenery with its source and gameplay purpose.

**Later owner direction** keeps three walkable encounters before the boss, collision for substantial obstacles and clear hunter-scale doorways. Retain passable small debris. The original brief specified a fragment of lettering. Leave only the ruined sign mounts after the visual review. No facility name or combat-area labels.

## Next work in priority order

| Priority | Work and starting files | Evidence needed to close |
| --- | --- | --- |
| 1 | Compare the entry with the brief in [ruins.gd](../ruins.gd). Audit the reinforced doorway, blinking green access panel, cracked cylinders, fused ID and cycling vapour. | Show each clue from the hunter camera without prompts. Verify the partial serial against VRAEL artwork before adding digits. |
| 2 | Walk both sides of every crossing in [crossings.gd](../crossings.gd) and [city.gd](../city.gd). Audit solid props with whoever owns enemy movement. | Show a chase around each obstruction, a clear return route where allowed and no trapped spawn or invisible wall. |
| 3 | Review [skyline PR 11](https://github.com/dktn7/huntix/pull/11) alongside [evacuation.gd](../evacuation.gd). Continue the lower street beyond the south rail. | Capture each camera extreme and the jump apex. No sky seams, floating decks, unsupported beams or abrupt ends to the service pipes. |
| 4 | Vary the later blocks in [crossings.gd](../crossings.gd) and check [boss_entrance.gd](../boss_entrance.gd). | Follow the failed evacuation from the shuttle to the containment damage. Show a broad final approach, both fighters in frame and readable attacks through the fire in each phase. |

Update this table when a check passes or work changes hands. Link the tested commit and captures. Record any remaining defect with a position, camera direction and steps to reproduce it.

## Shared effects under review

Freebuff introduced the particle system in [0d36410](https://github.com/dktn7/huntix/commit/0d36410). The [world effects follow-up](https://github.com/dktn7/huntix/pull/15) targets the hazard branch. Verify that the target branch actually contains `fx.gd` before using it. Until integration, keep contact feedback independent. A collision must never fire a second damage burst.

Before integration, confirm the intended zone 2 combination with the effects owner. On `cc88cf0`, `Stage.ELEMENT_BY_ZONE` gives ranged bolts shadow while `Stage.ZONE_HAZARD` leaves flame on the ground. Test both together. Keep each damaging area readable beside decorative fire and check the cost on a physical phone.

## Build from the street out

1. Sketch the place before the incident. Trace a worker's route from transit to work and the service route that kept it running. Choose what failed, where the damage spread and which path survived. Record proposals separately from confirmed lore. Dabs approves canon.
2. Block out the fight in [stage.gd](../stage.gd). Check `BLOCK`, `SOUTH`, `_set_block`, spawn bounds and the camera together. In City Breach each centre is 36 units apart. Clear wave one, walk to the second fight, clear it, walk to the third, then cross into the boss arena. Keep changes in width and breathing room between fights. Guide with openings, sightlines and wear. Avoid floating area names.
3. Stand the actual 2D hunter beside every 3D door, railing, terminal and vehicle. Compare hair, shoulders and boot line at the same depth in the gameplay camera. Leave clearance above the head and room to turn with weapons. An open doorway must lead somewhere reachable. A sealed door needs a visible reason. Check from both sides with another fighter present. See [arcade.gd](../arcade.gd) for cutaways and [district.gd](../district.gd) for interactions.
4. Reuse the project meshes in `art/breach`. Check import scale per asset. Ground the feet of props, connect structures to supports and use matching light and contact shadows. Keep painted depth behind playable geometry. Follow the heat source from [ruins.gd](../ruins.gd) to [firefront.gd](../firefront.gd). Reserve damage cues for active hazards. Remove placeholder text, unexplained fragments and decorative pickup icons.
5. Coordinate with the combat, navigation and effects owners before changing shared behaviour. Keep particles, weapon art and enemy decision logic in their own workstreams.

## Required collision checks for every zone

- Classify each placed object as solid, breakable, traversable or unreachable scenery. Fit simple shapes to solid footprints. For an axis-aligned box use `preload("res://street_contact.gd").solid(parent, local_center, full_size)` under an unscaled parent. The helper registers the box with [local obstacle handling](../street_obstacle.gd) for approaching enemies. This only supplies a nearby corner. Leave longer routes to navigation. Keep the footprint visible during cutaways. Never put a box across an opening.
- Walk, run diagonally, jump and blink against each obstacle. Verify direct stops, sliding, a single contact cue on impact and silence while pressing into a wall. Brush an enemy without free damage or a second combat hit. Keep [street_contact.gd](../street_contact.gd) as the owner of body feedback.
- Break a stack, cross its former footprint and restart. Restore its collider with the art as in [street_damage.gd](../street_damage.gd). Check gate release, station reach, Metro exits, respawn, enemy pursuit and boss transitions. A hidden collider or a blocked objective fails the build.

## Prove it in the game

Run the import and movement checks in AGENTS.md first. Add equivalent fixtures for each new layout. These exercise City Breach from the project root.

```bash
for suite in contact district arcades landmarks impact progression courtyards; do
  godot --headless --fixed-fps 60 --script "tests/$suite.gd" || exit 1
done
```

Inspect logs for engine errors. Run the scene and the cloud checks in AGENTS.md. Record a normal-speed walk with the HUD on, a corner fight and the full transition into the boss. Check the smallest target screen for prompts over faces, missing shadows, excessive glare and obscured telegraphs. Report simulated input separately from physical controller and Android checks. Leave the next agent the branch, base, tests, footage, outstanding risks and first unfinished task.
