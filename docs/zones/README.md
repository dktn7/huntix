# Huntix world-building guide

Use the [skill](../../.agents/skills/huntix-world-building/SKILL.md) for builds and reviews. Start with one zone. Read its brief below, then [progression][zones], [world geometry][world] and [asset preparation][assets]. The links pin the original design. Check for later revisions and Dabs's decisions. Treat legacy code as read-only reference. Follow [repository rules](../../AGENTS.md) for Godot, branches and testing.

## Pick a zone

These are design targets. Confirm implementation on the branch you are given. The route suggestions describe how to stage the brief and can be revised during playtesting.

### 1 · [City Breach][city] · VRAEL

A classified industrial facility failed inside an inhabited district. Start at a reinforced entrance with a green access light. Lead the eye from fractured cylinders to an exposed pressure line and cycling vapour. Let a melted badge echo the boss's shoulder plate only when the serial can be verified. Keep the facility anonymous. The owner preferred bare sign mounts after seeing the fragment in play.

Use a cool, ruined building line on the left and an orange source on the right. Leave room to learn movement, then widen the final approach. VRAEL emerges from the collapsed interior. Ordinary street fire stays scenic. The brief introduces damaging pools in phase two. The [district record](../stage-01/city-bible.md) contains prototype ideas. Keep the east passage free of interactive equipment and signage. The clinic heal, Metro and shuttle are local additions. Do not export them as defaults.

### 2 · [Ruin Den][den] · ZARTH

A utility crew went underground and never returned. Descend past boot prints that stop. Place the seven-name work order on the right where a player can pause. Let the drill caught in hardened stone explain why the passage narrows. A sealed thermos on a new shelf rewards a second look. Keep these details free of prompts.

Test a ranged attack around the first rubble column before furnishing the cavern. Leave room to sidestep under mixed pressure. Frame the far wall early so its movement reveals ZARTH. When the phase-two walls rise, check for trapped fighters and a surviving escape lane. Only defeat opens the left wall. Flag conflicting fire or shadow hazards for the combat owner.

### 3 · [Shadow Core][core] · KIBAD

Give the void a past through fragments of arches and platforms suspended behind the playable floor. Aim shards toward the eventual reveal. Keep the floor legible against black and violet. Along the approach, let the suspended pieces and the gathering enemies direct attention toward the same distant point.

KIBAD rises in white-gold light. Silver fissures respond to Radiant Burst. Tendrils stay passable, distant arches never invite a jump and bright effects must leave silhouettes readable. Confirm pool damage against the current combat spec before assigning it. After defeat, check the brief's two seconds of darkness, ascension and return of light from the edges before the exit opens.

### 4 · [Thunder Spire][spire] · THYXIS

The Spire grew around a wolf's territory. Show ordinary grey-brown fur near the entry, old prints pressed into lightning-stone and scorched resting circles higher up. Anchor crystals to the structure. Test fast and ranged attackers together in the first space. Keep the crowded third fight clear of decorative lightning.

Leave one silent beat before THYXIS descends. Keep the descent in frame and preserve movement space through all three phases. The brief calls for eight-second storm patches in phase three. Separate damaging patches from ambient arcs. Show the surviving wolf breathing as the storm clears and the sky opens at the exit.

## Start an independent build

1. Fetch the latest refs. Inspect existing records and PRs before choosing a base. Use one branch and worktree per zone. Copy [template.md](template.md) to the zone slug, for example `docs/zones/ruin-den.md`, only if it does not already exist. Update that file for later passes. Keep unapproved history and mechanics marked as proposals. Dabs decides canon.
2. Sketch the place before the event, the cause of damage and what a player can discover. Work downward from history to geography, then show evidence at street level. Put the clearest clue on the route, a second clue off-axis and the underlying explanation in the record. Keep combat-area names in design notes.
3. Inspect [city.gd](../../city.gd), [crossings.gd](../../crossings.gd), [stage.gd](../../stage.gd) and [boss_entrance.gd](../../boss_entrance.gd). At base `d6a8ada`, the city loads its district and crossings directly and Stage still instantiates VRAEL. Changing `Stage.zone` alone leaves the city geometry in place. Check [zone planning PR 17](https://github.com/dktn7/huntix/pull/17), [content PR 18](https://github.com/dktn7/huntix/pull/18) and [contact PR 19](https://github.com/dktn7/huntix/pull/19) against your checkout. A PR is not proof of integration.
4. Reuse the current zone selector and builder if present. Otherwise isolate the new environment under a zone-specific path and load it in a development fixture with the gameplay camera and actual hunter. Document how to launch it. Avoid concurrent rewrites of the shared stage or city. Coordinate shared registration, spawn tables, AI, boss logic, particles and audio with their owners. Keep player art and weapons intact.
5. Block out entry → wave 1 → walk → wave 2 → walk → wave 3 → boss approach → reveal → fight → exit. Each clear opens the route. Verify that advancing requires walking into the next space. Align geometry with stage bounds, gates, spawn positions, enemy pursuit and camera travel. Vary width deliberately. City Breach uses 36-unit block spacing. Measure each new layout in its own camera.
6. Reuse approved assets with provenance and check units, pivots, materials and orientation. Compose the background, structural middle distance and playable foreground together. Ground meshes with supports, contact shadow and wear. Remove repeated placeholders, stray text, floating props and lighting without a source. Label temporary geometry in the record.

## Required checks before handoff

- **Scale and depth.** Stand the 2D hunter beside each 3D entrance at the same depth. Check boots, shoulders, weapon clearance and headroom. Walk through both ways where allowed. Test foreground cutaways with two fighters, diagonals, jumping toward and away from camera, and the highest jump at every camera limit. Keep horizons continuous and attack cues readable.
- **Collision and contact.** Classify every prop. Fit simple shapes to solids, match visible ground footprints and leave small debris passable. Use the shared contact implementation when present. Verify direct stop, angled slide, one impact cue without looping, and enemy contact without unintended damage. Test blink, pursuit around corners, breakage, respawn and reset. A missing collision system is an open requirement, even in a fixture.
- **Story and combat.** Remove unsupported pickups, prompts and signs. Record which effects can hurt, when and why. Check every gate, phase, boss framing, death, exit and restart. Never label a placeholder boss as complete.
- **Evidence.** Follow AGENTS.md. On the original Godot base these checks exercise shared behaviour. Add a zone-specific traversal test that loads the intended environment, asserts its landmarks and checks that city geometry did not leak into another zone.

```bash
set -e
test "$(godot --version)" = "$(cat .godot-version)"
godot --headless --import
for suite in route facing zone progression courtyards; do
  godot --headless --fixed-fps 60 --script "tests/$suite.gd"
done
```

Inspect engine errors. Run the graphical checks and record a normal-speed walkthrough with the HUD visible. Annotate simulated input and untested hardware. A headless pass cannot prove visual quality. For the next polish pass, attach matching views and list blockers first, then collision and readability defects, then art and performance issues. Include the exact location, reproduction, file and expected retest result.

[zones]: https://github.com/dktn7/huntix-legacy/blob/b02d573976b073a5136de0072de5d4c1bb86c49f/docs/ZONES.md
[world]: https://github.com/dktn7/huntix-legacy/blob/b02d573976b073a5136de0072de5d4c1bb86c49f/docs/WORLD3D.md
[assets]: https://github.com/dktn7/huntix-legacy/blob/b02d573976b073a5136de0072de5d4c1bb86c49f/docs/WORLDASSETPIPELINE.md
[city]: https://github.com/dktn7/huntix-legacy/blob/b02d573976b073a5136de0072de5d4c1bb86c49f/docs/zones/CITY-BREACH.md
[den]: https://github.com/dktn7/huntix-legacy/blob/b02d573976b073a5136de0072de5d4c1bb86c49f/docs/zones/RUIN-DEN.md
[core]: https://github.com/dktn7/huntix-legacy/blob/b02d573976b073a5136de0072de5d4c1bb86c49f/docs/zones/SHADOW-CORE.md
[spire]: https://github.com/dktn7/huntix-legacy/blob/b02d573976b073a5136de0072de5d4c1bb86c49f/docs/zones/THUNDER-SPIRE.md
