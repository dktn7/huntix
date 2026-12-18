# Particles and VFX (`Fx`)

The shared particle system for the Huntix world. Any agent can build a particle
effect with one `Fx` call. No scene file, no new dependency and no edit to
gameplay are needed.

## Files

| File | Role |
|---|---|
| `elements.gd` | Element table: name, colour, hot tone, soft tone, status. |
| `fx.gd` | `Fx`: the five forms, the three shapes, cached materials and defaults. |
| `fx_projectile.gd` | `FxProjectile`: the node `Fx.projectile` builds. |
| `element_zone.gd` | Ground zones call `Fx.zone` so every zone carries its element motes. |
| `city.gd` | `impact_fx` is the worked example: a shadow burst on every landed hit. |
| `tests/fx.gd` | Headless checks for the whole system. |
| `tests/elements.gd` | Headless checks for the element table and the zones. |

## Quick start

```gdscript
Fx.burst(get_parent(), Elements.FLAME, hit_point)
Fx.ring(stage.get_parent(), Elements.SHADOW, landing, {"radius": 0.4, "grow": 1.8})
Fx.aura(actor, Elements.VOID)
Fx.projectile(stage.get_parent(), Elements.FLAME, muzzle, {"direction": aim, "range": 12.0})
Fx.zone(zone_node, Elements.LIGHTNING, {"radius": 2.0})
```

Each call returns the node it made, or `null` when the parent is missing, is
not inside the scene tree, or the element is unknown.

## Elements

`Elements` in `elements.gd` is the one source of colour. Every element has
three tones: `hot` (the bright core), `color` (the body) and `soft` (the deep
tone particles fade through). `Fx.ramp(element, alpha)` turns them into the
particle gradient: hot, then colour, then soft, then clear.

| Element | Colour | Hot | Soft | Status |
|---|---|---|---|---|
| Shadow | violet | pale violet | deep violet | bleed |
| Flame | orange | warm white | ember red | burn |
| Lightning | electric blue | ice white | deep blue | slow |
| Thunder | gold | warm white | amber | stun |
| Void | Shadow Core violet | pale lilac | dark purple | none |

Read them with `Elements.color_of(id)`, `hot_of(id)`, `soft_of(id)`,
`status_of(id)`, `name_of(id)`, `exists(id)` and `ids()`. An unknown element
falls back to white and no status; `Fx` returns `null` for it.

To add an element, add one row to `TABLE` in `elements.gd` (`hot` brighter than
`soft`) and a check in `tests/elements.gd`. No other file changes.

## Shapes

| Shape | Look | Use it for |
|---|---|---|
| `Fx.DOT` | soft round glow | embers, motes, ground zones, auras |
| `Fx.STAR` | four-point spark | impacts, lightning, thunder bursts |
| `Fx.SHARD` | hard crystal | shards, projectiles, hard hits |

Each shape is a 32 x 32 white texture drawn in code by `Fx.shape_texture(shape)`
and shared through a cache. An unknown shape reads as `Fx.DOT`.

## Forms

`Fx.defaults(form)` returns a fresh copy of a form's options; every option is
optional at the call site. Pass only what you change.

### `Fx.burst(parent, element, at, opts)` — one-shot spray

Adds a `CPUParticles3D` under `parent` at world point `at`, fires once and
frees itself. Use it for landed hits, cast flashes, deaths and small pop
effects.

| Option | Default | Meaning |
|---|---|---|
| `count` | 18 | Sparks in the burst. |
| `life` | 0.32 s | Seconds the burst plays. |
| `size` | 0.16 m | Size of one spark. |
| `shape` | `STAR` | Particle shape. |
| `speed` | 2.4 m/s | Top launch speed; the slowest spark gets 35 %. |
| `spread` | 180° | Cone of the spray around `direction`. |
| `direction` | up | Middle direction of the spray. |
| `gravity` | (0, -6, 0) | Pull on the sparks; negative y falls. |
| `radius` | 0.2 m | Radius of the emission sphere. |
| `alpha` | 1.0 | Peak opacity. |

### `Fx.ring(parent, element, at, opts)` — one-shot ground ring

Adds a flat ribbon ring under `parent` at world point `at`. It starts at
`radius`, grows to `radius + grow` and fades, then frees itself. Use it for
shockwaves, arrivals and zone pulses.

| Option | Default | Meaning |
|---|---|---|
| `radius` | 0.4 m | Outer radius when the ring opens. |
| `grow` | 1.6 m | Extra radius the ring reaches. |
| `life` | 0.4 s | Seconds the ring expands and fades. |
| `alpha` | 0.9 | Peak opacity of the bright outer rim. |
| `band` | 0.3 | Share of the outer radius the ring is thick. |

### `Fx.aura(body, element, opts)` — looping motes around a body

Adds a `CPUParticles3D` child to `body`, so the aura follows it. The ring sits
at `height` above the body origin and loops until the owner is freed, or until
`duration` when it is above zero. Use it for a hunter's personal aura or an
elite glow.

| Option | Default | Meaning |
|---|---|---|
| `radius` | 0.65 m | Radius of the ring around the body. |
| `count` | 10 | Motes out at once. |
| `life` | 0.9 s | Life of one mote. |
| `size` | 0.11 m | Size of one mote. |
| `shape` | `DOT` | Particle shape. |
| `height` | 0.95 m | Lift of the ring above the body origin. |
| `rise` | 0.25 m/s | Upward speed of the motes. |
| `spin` | 1.2 | Orbit speed of the motes. |
| `duration` | 0.0 s | Auto-free after this many seconds; 0 lasts until freed. |
| `alpha` | 0.85 | Peak opacity. |

### `Fx.projectile(parent, element, from, opts)` — flying spell visual

Adds an `FxProjectile` under `parent` at world point `from`. It is a glowing
head (shape `SHARD` by default, material `Fx.glow_material`) with a dot trail
that flies a straight flat line of `range` metres, then plays an element burst,
emits `arrived(at)`, calls `on_arrive(at)` when set and frees itself.

It is **presentation only**: it never damages or pushes a body. Connect
`arrived` or pass `on_arrive` to let gameplay act where it lands.

| Option | Default | Meaning |
|---|---|---|
| `direction` | right | Flat direction of flight; zero reads as right. |
| `speed` | 16 m/s | Flight speed. |
| `range` | 14 m | Distance until arrival. |
| `size` | 0.3 m | Head size; the trail scales with it. |
| `shape` | `SHARD` | Head shape. |
| `trail` | true | Add the particle trail. |
| `impact` | true | Play the element burst on arrival. |
| `impact_count` | 14 | Sparks in the impact burst. |
| `impact_life` | 0.26 s | Life of the impact burst. |
| `on_arrive` | none | A `Callable(at: Vector3)` called right after `arrived`. |

### `Fx.zone(host, element, opts)` — looping floor motes

Adds a `CPUParticles3D` child to `host` at its local origin that rises from a
flat disc of `radius` metres. Every `ElementZone` already builds one when it
enters the scene (`ElementZone._ensure_fx`), so use this directly only for a
harmless floor effect or a custom disc.

| Option | Default | Meaning |
|---|---|---|
| `radius` | 1.6 m | Radius of the disc the motes rise from. |
| `count` | 28 | Motes out at once. |
| `life` | 1.6 s | Life of one mote. |
| `size` | 0.13 m | Size of one mote. |
| `shape` | `DOT` | Particle shape. |
| `rise` | 0.35 m/s | Upward speed of the motes. |
| `duration` | 0.0 s | Auto-free after this many seconds; 0 lasts until freed. |
| `alpha` | 0.9 | Peak opacity. |

## Building blocks for custom effects

Agents who need a shape the five forms do not cover build a node from the same
parts, so it matches the system and costs nothing extra. Every call returns a
shared cached resource; treat the result as read-only (`duplicate()` it before
changing it).

| Call | Returns |
|---|---|
| `Fx.shape_texture(shape)` | White particle texture (`Texture2D`). |
| `Fx.particle_material(shape)` | Unshaded billboard material, vertex colour as albedo. |
| `Fx.particle_mesh(shape, size)` | `QuadMesh` of `size` metres with that material. |
| `Fx.glow_material(element, shape)` | Billboard material of one sprite, tinted hot. |
| `Fx.ramp(element, alpha)` | `Gradient`: hot, colour, soft, clear. |
| `Fx.ribbon_material()` | Unshaded, double-sided, vertex-colour material for `ImmediateMesh`. |

Example: a slashing ribbon in the element's colour.

```gdscript
var strip := ImmediateMesh.new()
strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, Fx.ribbon_material())
var hot := Elements.hot_of(Elements.SHADOW)
var body := Elements.color_of(Elements.SHADOW)
strip.surface_set_color(Color(body, 0.15))
strip.surface_add_vertex(Vector3(0, 0, 0))
strip.surface_set_color(Color(hot, 0.95))
strip.surface_add_vertex(Vector3(1.4, 0, 0))
strip.surface_end()
```

## Recipes

- **Landed hit** — `Fx.burst(self, Elements.SHADOW, at, {"count": 20, "life": 0.26, "shape": Fx.DOT})`.
  This is what `City.impact_fx` does.
- **Ground zone** — make an `ElementZone` subclass and open it through
  `Stage.open_zone(element, at, credit, mult)`; the footprint, the motes and the
  debris lying in it come with the zone. See `fire_pool.gd`, `bleed_zone.gd`,
  `void_zone.gd`, `storm_zone.gd`, `hazard.gdshader` for the stain each element
  draws on the deck and `hazard_dressing.gd` for the lumps and props standing in
  it. A hazard that hurts the ground has to look like ground.
- **Ranged bolt** — `Bolt` draws itself through `Fx`: a head in `Elements` tone and
  a trail of motes. It takes its element from the zone the fight is in
  (`Stage.zone_element()`); set `bolt.element` before adding it to the tree.
- **Zone pulse** — `Fx.ring(zone.get_parent(), zone.element, zone.global_position, {"radius": zone.radius, "grow": 0.4, "life": 0.25})`.
- **Personal aura** — `Fx.aura(actor, Elements.VOID, {"count": 12, "radius": 0.65})`.
  Keep the returned node if you need to end it early: `aura.queue_free()`.
- **Ranged spell** — fly the visual, act on arrival:

```gdscript
var bolt := Fx.projectile(get_parent(), Elements.FLAME, muzzle, {
	"direction": aim, "speed": 16.0, "range": 12.0,
	"on_arrive": _on_bolt_arrived,
})
```

## Rules

- Effects are **presentation only**. They never change health, movement,
  input, rewards or any game state. Gameplay code owns the hit; the effect
  plays where the hit happens.
- Use `Fx` and its building blocks. Do not add a second particle stack or new
  dependencies; the technology gate is in
  [huntix-game-tech](../../.agents/skills/huntix-game-tech/SKILL.md).
- Effects cast no shadows. Colours come from `Elements`; environment dust that
  belongs to no element (like `City.surface_contact`) may keep its own neutral
  tones.
- One-shot effects free themselves. Looping effects are children of their owner
  and die with it, or after `duration`. Tweens bound to a node pause and die
  with it.
- Keep them cheap: CPU particles (`CPUParticles3D`) and small meshes. Target
  60 FPS on the AYN Thor.
- Add a check in `tests/fx.gd` for every new option, shape or form, and in
  `tests/elements.gd` for every new element or zone.

## Adding a shape or a form

- **Shape**: add the constant to `SHAPES` in `fx.gd`, draw it in `_draw_shape`,
  describe it in the Shapes table above and add a check in `tests/fx.gd`.
- **Form**: add a constant and an entry in `DEFAULTS`, add the function, add the
  constant to `FORMS`, document its options above and add checks to
  `tests/fx.gd`. Keep the same option names where they mean the same thing:
  `size`, `shape`, `life`, `alpha`, `radius`, `duration`.

## Verify

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script tests/fx.gd
godot --headless --fixed-fps 60 --script tests/elements.gd
```

`tests/fx.gd` checks the shared materials and ramps, all five forms, the
one-shot lifecycle, the aura and zone owners, the projectile arrival and impact
burst, and the real uses in the scene. Headless checks prove nodes, timing,
colours and cleanup, not the look: open the game on a display to judge how an
effect reads.
