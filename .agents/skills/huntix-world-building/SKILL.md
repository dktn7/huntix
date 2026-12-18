---
name: huntix-world-building
description: Build, review or hand off Huntix zones in Godot. Use for City Breach, Ruin Den, Shadow Core, Thunder Spire, 3D environments around 2D hunters, environmental storytelling, collision, wave routes, boss staging and world polish.
---

# Huntix world building

Read [AGENTS.md](../../../AGENTS.md), [game technology](../huntix-game-tech/SKILL.md) and the [four-zone guide](../../../docs/zones/README.md). Resolve these links from this file. Work from the repository root.

1. Identify the requested zone and scope. For a review, inspect the existing scene, tests and captures first. For a build, use the matching linked brief and open or create the [zone record](../../../docs/zones/template.md). For a handoff, update that record with measured results and unfinished work.
2. Fetch refs and check the actual base. Inspect the scene entry, environment builder, stage, camera and tests. Record any open PR that supplies a required interface. If a dependency is absent, work on a standalone environment fixture and identify the integration gap. Never claim a prototype is a selectable zone.
3. Derive three visible clues from the place's history. List the cause, what survived and what a hunter can infer. Separate documented facts, later owner direction and proposals. Keep scenery silent unless the brief calls for an interaction.
4. Build a traversable blockout before detailing. Start with the actual hunter, camera and an enemy. Walk from entry through three distinct wave spaces to the reveal and exit. Test one difficult corner early. Keep zone-specific assets and fixtures separate so parallel changes stay reviewable.
5. Apply the guide's scale, collision, story, lighting and boss checks. Preserve character art, combat ownership and approved lore. Flag missing assets and discrepancies. Do not create new mechanics to explain set dressing.
6. Run the relevant tests and inspect normal-speed gameplay. For a polish pass, reproduce each recorded defect, prioritize blocked progression and unreadable combat, then compare matching camera positions before and after. Record any untested target honestly.

Return the branch, base, changed paths, playable entry or fixture, evidence, remaining risks and the next concrete pass. A reviewer should be able to reproduce the worst issue without the original chat.
