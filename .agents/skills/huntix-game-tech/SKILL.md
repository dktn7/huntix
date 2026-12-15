---
name: huntix-game-tech
description: Choose and evaluate Godot-native features and external game-development tools for Huntix's 2.5D gameplay, sprite animation, VFX, environments and Android performance. Consult before introducing dependencies or reinventing engine features.
---

# Huntix game technology reference

This is a reference and evaluation guide, not a dependency manifest or authorization to install software. Preserve the current Godot version, project architecture and original Huntix art direction. Target Windows and the AYN Thor (Android ARM64); verify the actual project renderer and export configuration.

## Repository register

| Upstream repository | Status | Huntix application |
| --- | --- | --- |
| [Jolt Physics](https://github.com/jrouwe/JoltPhysics) | Godot-native first | 3D collision and physics; use Godot's supported physics backend if needed, not a separately compiled library. |
| [Recast Navigation](https://github.com/recastnavigation/recastnavigation) | Godot-native first | Navigation meshes and enemy pathfinding; start with NavigationServer3D, NavigationRegion3D and NavigationAgent3D. |
| [meshoptimizer](https://github.com/zeux/meshoptimizer) | Godot-native first | Imported mesh optimisation and LOD; inspect Godot importer and profiling before custom integration. |
| [FastNoise Lite](https://github.com/Auburn/FastNoiseLite) | Godot-native first | Procedural noise for textures, masks and terrain variation; use Godot FastNoiseLite resources. |
| [Material Maker](https://github.com/RodZill4/material-maker) | Recommended offline tool | Author consistent stylised materials and export Godot-compatible textures. Not a runtime dependency. |
| [Effekseer for Godot 4](https://github.com/effekseer/EffekseerForGodot4) ([core](https://github.com/effekseer/Effekseer)) | Prototype candidate | Attack trails, impacts, abilities and environmental VFX. Compare against native particles and shaders. |
| [Terrain3D](https://github.com/TokisanGames/Terrain3D) | Conditional prototype | Outdoor terrain authoring only when the first map requires it. Confirm Android renderer, engine version and device performance. |
| [ozz-animation](https://github.com/guillaumeblanc/ozz-animation) | Deferred reference | Skeletal animation; not needed for sprite-sheet animation. |
| [Voxel Tools](https://github.com/Zylann/godot_voxel) | Deferred reference | Voxel terrain only if a later design requirement justifies it. |
| [Wicked Engine](https://github.com/turanszkij/WickedEngine) | Reference only | No engine replacement or runtime integration. |

## Agent workflow

- Gameplay: continue movement, combat and enemy behaviour using existing architecture and native Godot APIs. Do not introduce a new physics or navigation stack without demonstrated need.
- Character animation: preserve Dabik's original design; validate frame order, direction, pivots, consistent scale, idle/walk/attack transitions and movement synchronization. Use SpriteFrames/AnimatedSprite2D or AnimatedSprite3D as appropriate to the existing implementation; do not assume a scene architecture or switch to skeletal animation.
- Visual effects: after the relevant gameplay/animation events exist, compare native Godot particles and Effekseer in an isolated scene.
- Environment: use consistent sprite-to-world scale, camera angle, lighting, shadows and material palette. Start with a small arena; Material Maker may be useful without adding game dependencies. Terrain3D is optional.
- Integration: coordinate file ownership with active agents; use isolated branches or worktrees for experiments. Do not overwrite ongoing gameplay or character work.

## Adoption gate

Before proposing a new runtime dependency:
1. Inspect the actual engine version, renderer, platform exports and existing implementation.
2. Check upstream license, notices, release compatibility, Android ARM64 support and maintenance; record exact release/commit and source links.
3. Explain why native Godot functionality is insufficient.
4. Prototype in isolation; compare with a native baseline.
5. Record Windows and Android export results, visual evidence, frame-time/FPS, memory and any regressions. Treat 60 FPS on Thor as a target, not an achieved result; distinguish emulator/cloud tests from physical device tests.
6. Obtain maintainer approval before installing, vendoring, adding submodules, modifying export settings or changing the engine. Document rollback and reproducible steps.

## Next milestone

Integrate a playable Dabik with correct directional animation and core mechanics, then polish one small combat environment. Avoid feature creep. The above links are references; no third-party code is installed by this document, and platform compatibility is not asserted as tested.
