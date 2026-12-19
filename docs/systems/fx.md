# Particles and VFX (`Fx`)

The shared particle system for the Huntix world. Any agent can build a particle
effect with one `Fx` call. No scene file, no new dependency and no edit to
gameplay are needed.

![Zones and forms on the overpass](../stage-01/fx-zones.png)

## Files

| File | Role |
|---|---|
| `elements.gd` | Element table: name, colour, hot tone, soft tone, status. |
| `fx.gd` | `Fx`: the six forms, the six shapes, cached materials and defaults. |
| `fx_projectile.gd` | `FxProjectile`: the node `Fx.projectile` builds. |
| `fx_arcs.gd` | `FxArcs`: looping storm bolts under a lightning ground zone, with one long bolt always alive. |
| `fx_flames.gd` | `FlameField`: animated flame sheets under a flame ground zone. |
| `fx_flame.gdshader` | Procedural camera-facing flame shader used by `FlameField`. |
| `hazard.gdshader` | Inked ground footprint: one material per element. |
| `element_zone.gd` | Ground zones call `Fx.zone` so every zone carries its element look. |
| `tools/capture_fx.gd` | Real-window capture of the zones and every form. |
| `city.gd` | `impact_fx` is the worked example: a shadow burst on every landed hit. |
| `tests/fx.gd` | Headless checks for the whole system. |
| `tests/elements.gd` | Headless checks for the element table and the zones. |
| `tests/hazard_look.gd` | Headless checks for the footprint axes, lift and fade. |

## Quick start

```gdscript
Fx.burst(get_parent(), Elements.FLAME, hit_point)
Fx.ring(stage.get_parent(), Elements.SHADOW, landing, {"radius": 0.4, "grow": 1.8})
Fx.aura(actor, Elements.VOID)
Fx.projectile(stage.get_parent(), Elements.FLAME, muzzle, {"direction": aim, "range": 12.0})
Fx.zone(zone_node, Elements.LIGHTNING, {"radius": 2.0})
Fx.bolt(stage.get_parent(), Elements.LIGHTNING, from, to, {"width": 0.14, "branches": 1})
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
| `Fx.FLAME` | licking flame tongue | fire bursts, flame zone sprites |
| `Fx.WISP` | soft curling smoke puff | shadow and void smoke, auras, trail smoke |
| `Fx.STREAK` | slim bright streak | fast sparks, rain and speed lines |

Each shape is a 64 x 64 white texture drawn in code by `Fx.shape_texture(shape)`
and shared through a cache. An unknown shape reads as `Fx.DOT`. Every shape
has an alpha material and an additive material that glows as light
(`Fx.particle_material(shape, true)`).

## Forms

`Fx.defaults(form)` returns a fresh copy of a form's options; every option is
optional at the call site. Pass only what you change. `BURST`, `AURA` and `ZONE`
also take `"additive": true` and a custom `"ramp": Gradient`.

### `Fx.burst(parent, element, at, opts)` — one-shot spray

Adds a `CPUParticles3D` under `parent` at world point `at`, fires once and
frees itself. Use it for landed hits, cast flashes, deaths and small pop
effects. By default it adds a short `FxFlash` glow at `at` as a sibling; set
`"flash": false` to leave it out.

| Option | Default | Meaning |
|---|---|---|
| `count` | 24 | Sparks in the burst. |
| `life` | 0.42 s | Seconds the burst plays. |
| `size` | 0.22 m | Size of one spark. |
| `shape` | `STAR` | Particle shape. |
| `speed` | 3.4 m/s | Top launch speed; the slowest spark gets 35 %. |
| `spread` | 180° | Cone of the spray around `direction`. |
| `direction` | up | Middle direction of the spray. |
| `gravity` | (0, -7, 0) | Pull on the sparks; negative y falls. |
| `radius` | 0.2 m | Radius of the emission sphere. |
| `alpha` | 1.0 | Peak opacity. |
| `flash` | true | Add the short glow flash at the point. |
| `additive` | false | Blend the sparks as light. |
| `ramp` | element ramp | Custom `Gradient` for the sparks. |

### `Fx.ring(parent, element, at, opts)` — one-shot ground ring

Adds a flat ribbon ring under `parent` at world point `at`. It starts at
`radius`, grows to `radius + grow` and fades, then frees itself. It is built
from three additive strips: a soft inner shoulder, a white-hot thin crest and a
soft outer shoulder, so it reads as a shockwave of light with a hole in the
middle. Use it for shockwaves, arrivals and zone pulses.

| Option | Default | Meaning |
|---|---|---|
| `radius` | 0.4 m | Outer radius when the ring opens. |
| `grow` | 1.6 m | Extra radius the ring reaches. |
| `life` | 0.42 s | Seconds the ring expands and fades. |
| `alpha` | 1.0 | Peak opacity of the bright crest. |
| `band` | 0.2 | Share of the outer radius the ring is thick. |

### `Fx.aura(body, element, opts)` — looping motes around a body

Adds a `CPUParticles3D` child to `body`, so the aura follows it. The ring sits
at `height` above the body origin and loops until the owner is freed, or until
`duration` when it is above zero. Flame, shadow and void auras also get a low
child haze (`FxAuraHaze`) of large wisps around the body, so the aura clings as
smoke instead of only sparkling. Use it for a hunter's personal aura or an
elite glow.

| Option | Default | Meaning |
|---|---|---|
| `radius` | 0.65 m | Radius of the ring around the body. |
| `count` | 18 | Motes out at once. |
| `life` | 1.15 s | Life of one mote. |
| `size` | 0.18 m | Size of one mote. |
| `shape` | `DOT` | Particle shape. |
| `height` | 0.9 m | Lift of the ring above the body origin. |
| `rise` | 0.55 m/s | Upward speed of the motes. |
| `spin` | 1.8 | Orbit speed of the motes. |
| `duration` | 0.0 s | Auto-free after this many seconds; 0 lasts until freed. |
| `alpha` | 1.0 | Peak opacity. |
| `additive` | false | Blend the motes as light. |
| `ramp` | element ramp | Custom `Gradient` for the motes. |

### `Fx.projectile(parent, element, from, opts)` — flying spell visual

Adds an `FxProjectile` under `parent` at world point `from`. It is a glowing
head (shape `SHARD` by default, additive halo, material `Fx.glow_material`)
with an additive dot trail and a few spark particles. It flies a straight flat
line of `range` metres, then plays an additive element burst with a flash and
an impact ring, emits `arrived(at)`, calls `on_arrive(at)` when set and frees
itself.

It is **presentation only**: it never damages or pushes a body. Connect
`arrived` or pass `on_arrive` to let gameplay act where it lands.

| Option | Default | Meaning |
|---|---|---|
| `direction` | right | Flat direction of flight; zero reads as right. |
| `speed` | 16 m/s | Flight speed. |
| `range` | 14 m | Distance until arrival. |
| `size` | 0.3 m | Head size; the halo and trail scale with it. |
| `shape` | `SHARD` | Head shape. |
| `trail` | true | Add the particle trail. |
| `impact` | true | Play the element burst on arrival. |
| `impact_count` | 18 | Sparks in the impact burst. |
| `impact_life` | 0.3 s | Life of the impact burst. |
| `impact_ring` | true | Play a ground ring at the arrival point. |
| `on_arrive` | none | A `Callable(at: Vector3)` called right after `arrived`. |

### `Fx.zone(host, element, opts)` — looping floor look

Adds a `CPUParticles3D` child named `FxZone` to `host` at its local origin
that rises from a flat disc of `radius` metres. Every `ElementZone` already
builds one when it enters the scene (`ElementZone._ensure_fx`), so use this
directly only for a harmless floor effect or a custom disc.

With `dress` on (the default), the `FxZone` node also gets the element's own
dressing as children, so it dies with the zone:

- **Flame** — `FlameField` (`fx_flames.gd`): several camera-facing sheets drawn
  by `fx_flame.gdshader` with licking, curling tongues that move with time; plus
  `FlameBody` tongue sprites, `FlameEmbers` rising additive sparks and
  `FlameSmoke` dark wisps.
- **Shadow** — `ShadowWisps`: bright violet smoke puffs that curl up across
  the pool and climb clear of its outline, and `ShadowMotes` additive violet
  specks rising through them.
- **Void** — `VoidWisps`: small dark-violet smoke curls lifting off the tear,
  and `VoidMotes` pale lilac additive specks.
- **Lightning** — `StormSparks`: additive blue-white sparks snapping up from
  the field, and `FxArcs` (`fx_arcs.gd`): short `Fx.bolt` arcs across and over
  the pool, plus one long bright bolt (`anchor_life`, 0.65 s) that is always
  alive: the next one fires `anchor_overlap` seconds before the last fades.

The footprint under it all is `hazard.gdshader`, one inked material per
element (charred coal with glowing cracks, smoky shadow smear, black void well
with a torn pale lip, deep blue storm field with a jagged hot rim). Its `Disc`
mesh sits just above the road (`y = 0.03`) and its `strength` fades out near the
end of the zone's life.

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
| `additive` | false | Blend the motes as light. |
| `ramp` | element ramp | Custom `Gradient` for the motes. |
| `dress` | true | Add the element's zone dressing children. |

### `Fx.bolt(parent, element, from, to, opts)` — jagged lightning arc

Adds an additive `ImmediateMesh` under `parent` at world point `from`. It is a
jagged, tapered, branching arc made of a coloured glow strip that fades to
clear at its edges and a white-hot core strip. Both strips turn to face the
active camera so the arc shows its full width from any angle, and the additive
ribbon material draws after ordinary transparent surfaces, so a bolt stays
bright on top of a ground footprint. The arc fades over `life` and frees itself.
Use it for zaps, chains and powered devices; `FxArcs` uses it for storm zones.

| Option | Default | Meaning |
|---|---|---|
| `width` | 0.10 m | Width of the hot core; the glow strip is wider. |
| `jitter` | 0.35 m | Sideways wander of each point, largest mid-arc. |
| `segments` | 7 | Jags along the arc (2 to 24). |
| `life` | 0.16 s | Seconds the arc takes to fade. |
| `alpha` | 1.0 | Peak opacity. |
| `branches` | 1 | Forks that split off the arc (0 to 4). |
| `seed` | 0 | Random seed; 0 picks a fresh random shape. |

## Building blocks for custom effects

Agents who need a shape the six forms do not cover build a node from the same
parts, so it matches the system and costs nothing extra. Every call returns a
shared cached resource; treat the result as read-only (`duplicate()` it before
changing it).

| Call | Returns |
|---|---|
| `Fx.shape_texture(shape)` | White particle texture (`Texture2D`). |
| `Fx.particle_material(shape, additive?)` | Unshaded billboard material, vertex colour as albedo. |
| `Fx.particle_mesh(shape, size, additive?)` | `QuadMesh` of `size` metres with that material. |
| `Fx.glow_material(element, shape, additive?)` | Billboard material of one sprite, tinted hot. |
| `Fx.ramp(element, alpha)` | `Gradient`: hot, colour, soft, clear. |
| `Fx.ribbon_material()` | Unshaded, double-sided, vertex-colour material for alpha ribbons. |
| `Fx.glow_ribbon_material()` | The same, blended additively, for rings, bolts and beams; it draws after ordinary transparency so light ribbons sit on top of ground footprints. |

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
  `Stage.open_zone(element, at, credit, mult)`; the footprint, motes and
  dressing come with it. See `fire_pool.gd`, `bleed_zone.gd`, `void_zone.gd`,
  `storm_zone.gd`, `hazard.gdshader`, `fx_flames.gd` and `fx_arcs.gd`.
- **Zone pulse** — `Fx.ring(zone.get_parent(), zone.element, zone.global_position, {"radius": zone.radius, "grow": 0.4, "life": 0.25})`.
- **Personal aura** — `Fx.aura(actor, Elements.VOID, {"count": 12, "radius": 0.65})`.
  Keep the returned node if you need to end it early: `aura.queue_free()`.
- **Chain zap** — `Fx.bolt(get_parent(), Elements.LIGHTNING, muzzle, target, {"width": 0.12, "branches": 2, "life": 0.2})`.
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
  `size`, `shape`, `life`, `alpha`, `radius`, `duration`, `additive`, `ramp`.

## Verify

```sh
godot --headless --import
godot --headless --fixed-fps 60 --script tests/fx.gd
godot --headless --fixed-fps 60 --script tests/elements.gd
godot --headless --fixed-fps 60 --script tests/hazard_look.gd
```

`tests/fx.gd` checks the shared materials and ramps, all six forms, the
one-shot lifecycle, the aura and zone owners, the zone dressing children, the
projectile arrival and impact, and the real uses in the scene. Headless checks
prove nodes, timing, colours and cleanup, not the look: open the game on a
display to judge how an effect reads.

`tools/capture_fx.gd` photographs the zones and every form in the real game
window so the look can be reviewed side by side. Run it on a display with a
fixed step so the frames repeat:

```sh
godot --fixed-fps 60 --resolution 1280x720 --script tools/capture_fx.gd
```

It writes `fx-zones.png`, `fx-forms.png` and `fx-fire.png` to `$HX_SHOT_DIR`, or
to `docs/stage-01/` when that is unset; `HX_SHOT_ONLY=zones,fire,forms` picks
the shots. The committed captures are
[`fx-zones.png`](../stage-01/fx-zones.png),
[`fx-fire.png`](../stage-01/fx-fire.png) and
[`fx-forms.png`](../stage-01/fx-forms.png).
