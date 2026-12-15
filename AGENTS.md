# Huntix agent instructions

Huntix is a stylised 2.5D action game built with Godot, targeting Windows and Android (AYN Thor).

## Shared development skill

Read [Huntix game technology](.agents/skills/huntix-game-tech/SKILL.md) before making decisions about gameplay technology, character animation, visual effects, materials, terrain, navigation, physics, performance or third-party dependencies. It contains upstream repositories, adoption priorities and validation requirements. These are references, not installed dependencies.

## Working together

- Inspect the current implementation and respect existing task scope and file ownership. Do not overwrite another agent's active work.
- Prioritise core game mechanics and Dabik's sprite-sheet movement and animation. Preserve the original character art and intended 2.5D direction.
- Prefer native Godot features before introducing external libraries. Do not change the engine, install or vendor new runtime dependencies, add submodules or change export configuration without maintainer approval.
- Keep optional experiments isolated; report compatibility, licensing, visual evidence and Windows/Android testing before recommending adoption.
- Do not treat cloud or emulated testing as physical AYN Thor validation.
- Work toward a small playable, visually coherent combat scene before expanding scope.
