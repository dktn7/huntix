---
name: huntix-fx
description: Build or change particles, ground zones, auras, lightning arcs and projectile effects in Huntix with the shared Fx system. Use when a task touches VFX, spell visuals, particle colours, elements or ground-zone looks.
---

# Huntix particles and VFX

Use the shared `Fx` system. Do not write a second particle stack or add a dependency.

- Read [docs/systems/fx.md](../../../docs/systems/fx.md) first: forms, options, shapes, recipes, building blocks and rules.
- Colours come from `elements.gd` (`color`, `hot`, `soft`, `status`). If the element is missing, add one row to `Elements.TABLE` and a check in `tests/elements.gd`.
- `fx.gd` is the API: `Fx.burst`, `Fx.ring`, `Fx.aura`, `Fx.projectile`, `Fx.zone`, `Fx.bolt`, plus the cached building blocks `Fx.shape_texture`, `Fx.particle_material`, `Fx.particle_mesh`, `Fx.glow_material`, `Fx.ramp`, `Fx.ribbon_material` and `Fx.glow_ribbon_material`.
- Shapes: `DOT`, `STAR`, `SHARD`, `FLAME`, `WISP`, `STREAK`; each has an alpha and an additive material. Pass `"ramp": Gradient`, `"additive": true` and `"flash": false` where a form supports them.
- `element_zone.gd` gives every ground zone its element motes and its ground footprint when it enters the scene; the footprint is `hazard.gdshader`, one inked silhouette per element. `Fx.zone` dressing lives under `FxZone`: `FlameField` (`fx_flames.gd` + `fx_flame.gdshader`), flame body/embers/smoke, `ShadowWisps`/`ShadowMotes`, `VoidWisps`/`VoidMotes`, `StormSparks` and `FxArcs` (`fx_arcs.gd`, which always keeps one long bright bolt alive across the field). Open zones through `Stage.open_zone(element, at, credit, mult)`.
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

Add a check to `tests/fx.gd` for every new option, shape or form. Headless checks prove nodes, timing, colours and cleanup, not the look: view the game on a display to judge a new effect. `tools/capture_fx.gd` writes `fx-zones.png`, `fx-fire.png` and `fx-forms.png` in a real window with `--fixed-fps 60`.
