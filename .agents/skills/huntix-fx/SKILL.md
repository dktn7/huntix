---
name: huntix-fx
description: Build or change particles, ground zones, auras and projectile effects in Huntix with the shared Fx system. Use when a task touches VFX, spell visuals, particle colours, elements or ground-zone looks.
---

# Huntix particles and VFX

Use the shared `Fx` system. Do not write a second particle stack or add a dependency.

- Read [docs/systems/fx.md](../../../docs/systems/fx.md) first: forms, options, shapes, recipes, building blocks and rules.
- Colours come from `elements.gd` (`color`, `hot`, `soft`, `status`). If the element is missing, add one row to `Elements.TABLE` and a check in `tests/elements.gd`.
- `fx.gd` is the API: `Fx.burst`, `Fx.ring`, `Fx.aura`, `Fx.projectile`, `Fx.zone`, plus the cached building blocks `Fx.particle_mesh`, `Fx.glow_material`, `Fx.ramp` and `Fx.ribbon_material`.
- `element_zone.gd` gives every ground zone its element motes, its ground footprint and its debris when it enters the scene: the footprint is `hazard.gdshader` (one inked silhouette per element) and the debris comes from `hazard_dressing.gd`. Open zones through `Stage.open_zone(element, at, credit, mult)`.
- `Bolt` draws enemy shots through `Fx` and takes its element from `Stage.zone_element()`; `Magic` flashes Shadow Step and auras Shadow Clone through `Fx` too. Presentation only, as everywhere else.
- `city.gd` `impact_fx` is the worked example: a shadow burst on every landed hit.
- Effects are presentation only: never change health, movement, input, rewards or game state. No shadows. One-shot effects free themselves; looping effects die with their owner or after `duration`.
- Keep them cheap: `CPUParticles3D` and small meshes, 60 FPS on the AYN Thor.

## Verify

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script tests/fx.gd
godot --headless --fixed-fps 60 --script tests/elements.gd
godot --headless --fixed-fps 60 --script tests/hazard_look.gd
```

Add a check to `tests/fx.gd` for every new option, shape or form. Headless checks prove nodes, timing, colours and cleanup, not the look: view the game on a display to judge a new effect.
