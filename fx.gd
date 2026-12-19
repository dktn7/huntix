class_name Fx
extends RefCounted

## Particle and visual-effect system for the Huntix world.
##
## One element table, one look per element, six forms. Any agent can build a
## particle effect in one call; nothing here needs a scene, a new dependency or
## an edit to gameplay:
##
## - `Fx.burst(parent, element, at, opts)` fires a one-shot flash and spray of
##   sparks that frees itself. Use it for impacts, cast flashes and deaths.
## - `Fx.ring(parent, element, at, opts)` opens a flat shockwave ring on the
##   ground that grows and fades. Use it for shockwaves, arrivals and pulses.
## - `Fx.aura(body, element, opts)` adds a looping ring of motes that follows
##   `body`. Use it for a hunter's personal aura or an elite glow.
## - `Fx.projectile(parent, element, from, opts)` flies a glowing head with a
##   halo and trail to the end of its range, plays the impact burst and frees
##   itself. Presentation only: connect `arrived` or set `on_arrive` to let
##   gameplay act where it lands.
## - `Fx.zone(host, element, opts)` adds an element's full ground look under
##   `host`: floor motes plus its dressing (flame tongues, smoke and embers;
##   shadow wisps; void wisps; storm sparks and crackling arcs).
## - `Fx.bolt(parent, element, from, to, opts)` draws a jagged, branching
##   lightning arc between two world points and fades it. Use it for zaps,
##   chains and powered devices.
##
## Colours come from `Elements`: `color` is the body tone, `hot` the bright core
## and `soft` the deep tone the particles fade through. The default ramp is
## hot, colour, soft, clear; pass `"ramp": Gradient` to any looping form or
## burst to use your own, and `"additive": true` to make it glow on the road.
##
## Building blocks for effects outside the six forms: `shape_texture(shape)`,
## `particle_material(shape, additive)`, `particle_mesh(shape, size, additive)`,
## `glow_material(element, shape, additive)`, `ramp(element, alpha)`,
## `ribbon_material()` and `glow_ribbon_material()`. They return shared cached
## resources, so a custom node that uses them matches the system look and costs
## no extra setup.
##
## Rules: an effect is presentation only and never touches health, movement or
## input. One-shot effects free themselves; looping effects belong to their
## owner and die with it, or after `duration` when it is above zero. A missing
## parent or an unknown element returns null. Read `docs/systems/fx.md` before
## building on this, and add a check in `tests/fx.gd` for every new option,
## shape or form.

## Forms this system builds.
const BURST := &"burst"
const RING := &"ring"
const AURA := &"aura"
const PROJECTILE := &"projectile"
const ZONE := &"zone"
const BOLT := &"bolt"
## Every form `Fx` builds, in documentation order.
const FORMS: Array[StringName] = [BURST, RING, AURA, PROJECTILE, ZONE, BOLT]

## Particle shapes: soft glow, four-point spark, hard crystal shard, flame
## tongue, soft smoke wisp and slim streak.
const DOT := &"dot"
const STAR := &"star"
const SHARD := &"shard"
const FLAME := &"flame"
const WISP := &"wisp"
const STREAK := &"streak"
## Every particle shape, in documentation order.
const SHAPES: Array[StringName] = [DOT, STAR, SHARD, FLAME, WISP, STREAK]

## Default options of every form. `defaults(form)` returns a copy; every option
## is optional at the call site. `direction` is flat for the projectile, the
## rest is world space. `duration` 0 means the effect lasts until its owner is
## freed. See `docs/systems/fx.md` for what each option does.
const DEFAULTS := {
	BURST: {
		"count": 24, "life": 0.42, "size": 0.22, "shape": STAR, "speed": 3.4,
		"spread": 180.0, "direction": Vector3.UP, "gravity": Vector3(0.0, -7.0, 0.0),
		"radius": 0.2, "alpha": 1.0, "flash": true, "additive": false, "ramp": null,
	},
	RING: {
		"radius": 0.4, "grow": 1.6, "life": 0.42, "alpha": 1.0, "band": 0.2,
	},
	AURA: {
		"radius": 0.65, "count": 18, "life": 1.15, "size": 0.18, "shape": DOT,
		"height": 0.9, "rise": 0.55, "spin": 1.8, "duration": 0.0, "alpha": 1.0,
		"additive": false, "ramp": null,
	},
	PROJECTILE: {
		"direction": Vector3.RIGHT, "speed": 16.0, "range": 14.0, "size": 0.3,
		"shape": SHARD, "trail": true, "impact": true, "impact_count": 18,
		"impact_life": 0.3, "impact_ring": true,
	},
	ZONE: {
		"radius": 1.6, "count": 28, "life": 1.6, "size": 0.13, "shape": DOT,
		"rise": 0.35, "duration": 0.0, "alpha": 0.9, "additive": false, "ramp": null,
		"dress": true,
	},
	BOLT: {
		"width": 0.10, "jitter": 0.35, "segments": 7, "life": 0.16, "alpha": 1.0,
		"branches": 1, "seed": 0,
	},
}

static var _textures: Dictionary = {}
static var _particle_materials: Dictionary = {}
static var _glow_materials: Dictionary = {}
static var _ramps: Dictionary = {}
static var _ribbon_material: StandardMaterial3D
static var _glow_ribbon_material: StandardMaterial3D
static var _projectile_script: GDScript
static var _arcs_script: GDScript
static var _flames_script: GDScript


## Copy of the default options of `form`, empty for an unknown form.
static func defaults(form: StringName) -> Dictionary:
	if not DEFAULTS.has(form):
		return {}
	return DEFAULTS[form].duplicate(true)


## One-shot flash and spray of sparks at world point `at`, added under `parent`.
## Returns the particle node, or null when `parent` is not in the scene tree or
## `element` is unknown.
static func burst(parent: Node, element: StringName, at: Vector3, opts: Dictionary = {}) -> CPUParticles3D:
	if not _ready(parent, element):
		return null
	var o := _merged(BURST, opts)
	var aim: Vector3 = o.direction
	var particles := CPUParticles3D.new()
	particles.name = "FxBurst"
	particles.amount = maxi(1, int(o.count))
	particles.lifetime = maxf(0.02, float(o.life))
	particles.one_shot = true
	particles.explosiveness = 0.95
	particles.local_coords = false
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = maxf(0.0, float(o.radius))
	particles.direction = aim
	particles.spread = clampf(float(o.spread), 0.0, 180.0)
	particles.gravity = o.gravity
	particles.initial_velocity_min = float(o.speed) * 0.35
	particles.initial_velocity_max = maxf(0.0, float(o.speed))
	particles.damping_min = 1.2
	particles.damping_max = 2.4
	particles.scale_amount_min = 0.45
	particles.scale_amount_max = 1.0
	particles.scale_amount_curve = _curve([Vector2(0.0, 1.0), Vector2(0.55, 0.8), Vector2(1.0, 0.15)])
	particles.angle_min = 0.0
	particles.angle_max = 360.0
	particles.color_ramp = _ramp_for(element, o)
	particles.mesh = particle_mesh(o.shape, float(o.size), bool(o.additive))
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(particles)
	particles.global_position = at
	if bool(o.flash):
		_flash(parent, element, at, float(o.size), particles.lifetime)
	# `finished` is the natural end; the timer is the fallback for frames where
	# the node does not process, and both are safe to call twice.
	_free_after(particles, particles.lifetime + 0.15)
	particles.finished.connect(particles.queue_free)
	particles.restart()
	return particles


## One-shot flat shockwave ring that grows from `radius` to `radius + grow` and
## fades. It has a thin hot crest with soft shoulders on both sides, drawn with
## the additive ribbon material. Returns the mesh node, or null when `parent`
## is not in the scene tree or `element` is unknown.
static func ring(parent: Node, element: StringName, at: Vector3, opts: Dictionary = {}) -> MeshInstance3D:
	if not _ready(parent, element):
		return null
	var o := _merged(RING, opts)
	var start := maxf(0.01, float(o.radius))
	var end := start + maxf(0.01, float(o.grow))
	var life := maxf(0.05, float(o.life))
	var node := MeshInstance3D.new()
	node.name = "FxRing"
	node.mesh = _ring_mesh(element, end, 1.0 - clampf(float(o.band), 0.05, 0.95), float(o.alpha))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.global_position = at
	node.scale = Vector3(start / end, 1.0, start / end)
	var tween := node.create_tween().set_parallel(true)
	tween.tween_property(node, "scale", Vector3.ONE, life).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "transparency", 1.0, life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(node.queue_free)
	_free_after(node, life + 0.15)
	return node


## Looping ring of motes around `body`, added as its child so it follows.
## `height` lifts the ring from the body origin in metres; `spin` is the orbit
## speed; `duration` above zero stops and frees the aura after that many seconds.
## Returns the particle node, or null when `body` is missing or `element` is
## unknown.
static func aura(body: Node3D, element: StringName, opts: Dictionary = {}) -> CPUParticles3D:
	if body == null or not is_instance_valid(body) or not body.is_inside_tree():
		return null
	if not Elements.exists(element):
		return null
	var o := _merged(AURA, opts)
	var reach := maxf(0.02, float(o.radius))
	var spin := float(o.spin)
	var particles := CPUParticles3D.new()
	particles.name = "FxAura"
	particles.amount = maxi(1, int(o.count))
	particles.lifetime = maxf(0.05, float(o.life))
	particles.preprocess = particles.lifetime
	particles.emitting = true
	particles.local_coords = false
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	particles.emission_ring_axis = Vector3.UP
	particles.emission_ring_radius = reach
	particles.emission_ring_inner_radius = reach * 0.82
	particles.emission_ring_height = 0.12
	particles.direction = Vector3.UP
	particles.spread = 18.0
	particles.initial_velocity_min = float(o.rise) * 0.6
	particles.initial_velocity_max = maxf(0.0, float(o.rise))
	particles.orbit_velocity_min = spin * 0.9
	particles.orbit_velocity_max = spin * 1.1
	particles.gravity = Vector3(0.0, 0.12, 0.0)
	particles.scale_amount_min = 0.55
	particles.scale_amount_max = 1.0
	particles.angle_min = 0.0
	particles.angle_max = 360.0
	particles.color_ramp = _ramp_for(element, o)
	particles.mesh = particle_mesh(o.shape, float(o.size), bool(o.additive))
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.position = Vector3(0.0, float(o.height), 0.0)
	body.add_child(particles)
	# Flame, shadow and void get a low haze of large wisps so the aura reads as
	# a clinging element, not only as bright specks.
	if element == Elements.FLAME or element == Elements.SHADOW or element == Elements.VOID:
		var haze := CPUParticles3D.new()
		haze.name = "FxAuraHaze"
		haze.amount = 8
		haze.lifetime = particles.lifetime
		haze.preprocess = particles.lifetime
		haze.emitting = true
		haze.local_coords = false
		haze.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		haze.emission_ring_axis = Vector3.UP
		haze.emission_ring_radius = reach
		haze.emission_ring_inner_radius = reach * 0.55
		haze.emission_ring_height = 0.45
		haze.direction = Vector3.UP
		haze.spread = 0.0
		haze.initial_velocity_min = 0.06
		haze.initial_velocity_max = 0.2
		haze.gravity = Vector3(0.0, 0.08, 0.0)
		haze.scale_amount_min = 0.7
		haze.scale_amount_max = 1.15
		haze.angle_min = 0.0
		haze.angle_max = 360.0
		haze.angular_velocity_min = -14.0
		haze.angular_velocity_max = 14.0
		haze.color_ramp = _aura_haze_ramp(element)
		haze.mesh = particle_mesh(WISP, reach * 1.35, false)
		haze.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		haze.position = Vector3.ZERO
		particles.add_child(haze)
		if float(o.duration) > 0.0:
			_free_after(haze, float(o.duration))
	if float(o.duration) > 0.0:
		_free_after(particles, float(o.duration))
	return particles


## Looping floor look for a ground zone of `radius` metres, added under `host`
## at its local origin. It is one `FxZone` particle node of element motes, with
## the element's dressing as its children: flame tongues, a hot core, embers and
## smoke for flame; creeping wisps and motes for shadow and void; snapping
## sparks and a looping `FxArcs` field for lightning. Use `ElementZone` for a
## damaging zone; this is the look on its own. Set `"dress": false` for bare
## motes. Returns the particle node, or null when `host` is not in the scene
## tree or `element` is unknown.
static func zone(host: Node3D, element: StringName, opts: Dictionary = {}) -> CPUParticles3D:
	if host == null or not is_instance_valid(host) or not host.is_inside_tree():
		return null
	if not Elements.exists(element):
		return null
	var o := _merged(ZONE, opts)
	var radius := maxf(0.05, float(o.radius))
	var particles := CPUParticles3D.new()
	particles.name = "FxZone"
	particles.amount = maxi(1, int(o.count))
	particles.lifetime = maxf(0.1, float(o.life))
	particles.preprocess = particles.lifetime
	particles.emitting = true
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	particles.emission_ring_axis = Vector3.UP
	particles.emission_ring_radius = radius * 0.9
	particles.emission_ring_inner_radius = 0.0
	particles.emission_ring_height = 0.04
	particles.direction = Vector3.UP
	particles.spread = 14.0
	particles.initial_velocity_min = float(o.rise) * 0.5
	particles.initial_velocity_max = maxf(0.0, float(o.rise))
	particles.gravity = Vector3(0.0, 0.25, 0.0)
	particles.scale_amount_min = 0.45
	particles.scale_amount_max = 1.0
	particles.angle_min = 0.0
	particles.angle_max = 360.0
	particles.color_ramp = _ramp_for(element, o)
	particles.mesh = particle_mesh(o.shape, float(o.size), bool(o.additive))
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.position = Vector3(0.0, 0.06, 0.0)
	host.add_child(particles)
	if bool(o.dress):
		_dress_zone(particles, element, radius)
	if float(o.duration) > 0.0:
		_free_after(particles, float(o.duration))
	return particles


## Visual projectile from world point `from` along flat `direction`. It is an
## `FxProjectile`: a glowing head and a particle trail that fly `range` metres,
## then play an element impact burst, emit `arrived(at)` and free themselves.
## Options beyond `DEFAULTS[PROJECTILE]`: `on_arrive`, a `Callable` called with
## the arrival point after `arrived`. Returns the projectile, or null when
## `parent` is not in the scene tree or `element` is unknown.
static func projectile(parent: Node, element: StringName, from: Vector3, opts: Dictionary = {}) -> Node3D:
	if not _ready(parent, element):
		return null
	var o := _merged(PROJECTILE, opts)
	if _projectile_script == null:
		_projectile_script = load("res://fx_projectile.gd") as GDScript
	if _projectile_script == null:
		return null
	var slug = _projectile_script.new()
	slug.name = "FxProjectile"
	slug.direction = _flat(o.direction)
	slug.speed = maxf(0.1, float(o.speed))
	slug.distance = maxf(0.05, float(o.range))
	slug.impact = bool(o.impact)
	slug.impact_count = maxi(1, int(o.impact_count))
	slug.impact_life = maxf(0.02, float(o.impact_life))
	slug.impact_ring = bool(o.impact_ring)
	var arriving: Variant = o.get("on_arrive")
	if arriving is Callable:
		slug.on_arrive = arriving
	slug.build(element, o.shape, float(o.size), bool(o.trail), parent)
	parent.add_child(slug)
	slug.global_position = from
	return slug


## Jagged, branching lightning arc between world points `from` and `to`, added
## under `parent` at `from`. It is an additive `ImmediateMesh` with a wide soft
## glow strip and a white-hot core, both turned to face the active camera so
## the arc stays bold at any view angle; it fades over `life` and frees itself. Use it
## for zaps, chains and powered devices. Returns the mesh node, or null when
## `parent` is not in the scene tree, `element` is unknown or the span is too
## short to draw.
static func bolt(parent: Node, element: StringName, from: Vector3, to: Vector3, opts: Dictionary = {}) -> MeshInstance3D:
	if not _ready(parent, element):
		return null
	var span := to - from
	if span.length() < 0.05:
		return null
	var o := _merged(BOLT, opts)
	var width := maxf(0.01, float(o.width))
	var jitter := maxf(0.0, float(o.jitter))
	var segments := clampi(int(o.segments), 2, 24)
	var alpha := clampf(float(o.alpha), 0.0, 1.0)
	var rng := RandomNumberGenerator.new()
	if int(o.seed) != 0:
		rng.seed = int(o.seed)
	else:
		rng.randomize()
	var dir := span.normalized()
	var side := dir.cross(Vector3.UP)
	if side.length() < 0.05:
		side = Vector3.RIGHT
	side = side.normalized()
	var up := side.cross(dir).normalized()
	var main := Elements.color_of(element)
	var hot := Elements.hot_of(element)
	var points: Array[Vector3] = [Vector3.ZERO]
	for i in range(1, segments):
		var t := float(i) / float(segments)
		var swell := 0.55 + 0.45 * sin(t * PI)
		var wobble := side * rng.randf_range(-jitter, jitter) + up * rng.randf_range(-jitter * 0.22, jitter * 0.22)
		points.append(span * t + wobble * swell)
	points.append(span)
	var view := _view_dir(parent, from)
	var mesh := ImmediateMesh.new()
	_add_bolt_strip(mesh, points, width, Color(main, 0.58 * alpha), 3.0, true, view, true)
	_add_bolt_strip(mesh, points, width, Color(hot.lerp(Color.WHITE, 0.55), alpha), 1.0, true, view)
	var branches := clampi(int(o.branches), 0, 4)
	for b in branches:
		var origin: Vector3 = points[rng.randi_range(1, maxi(1, points.size() - 3))]
		var turn := rng.randf_range(0.55, 1.05) * (1.0 if rng.randf() < 0.5 else -1.0)
		var bdir := dir.rotated(Vector3.UP, turn).normalized()
		var blen := span.length() * rng.randf_range(0.25, 0.45)
		var branch_points: Array[Vector3] = [origin]
		var steps := 3
		for j in range(1, steps + 1):
			var t := float(j) / float(steps)
			var p := origin + bdir * blen * t + side * rng.randf_range(-jitter, jitter) * 0.6 + up * rng.randf_range(-jitter * 0.2, jitter * 0.2)
			branch_points.append(p)
		_add_bolt_strip(mesh, branch_points, width * 0.65, Color(main, 0.4 * alpha), 3.0, true, view, true)
		_add_bolt_strip(mesh, branch_points, width * 0.65, Color(hot.lerp(Color.WHITE, 0.55), 0.9 * alpha), 1.0, true, view)
	var node := MeshInstance3D.new()
	node.name = "FxBolt"
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.global_position = from
	var life := maxf(0.03, float(o.life))
	var tween := node.create_tween()
	tween.tween_property(node, "transparency", 1.0, life).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_callback(node.queue_free)
	_free_after(node, life + 0.15)
	return node


## Cached white particle texture of `shape`. An unknown shape reads as `DOT`.
## Reuse it on a `QuadMesh` or `Sprite3D` to match the system look.
static func shape_texture(shape: StringName) -> Texture2D:
	if not SHAPES.has(shape):
		shape = DOT
	if _textures.has(shape):
		return _textures[shape]
	var texture := ImageTexture.create_from_image(_draw_shape(shape))
	_textures[shape] = texture
	return texture


## Cached unshaded billboard material of `shape`: white, alpha, vertex colour
## used as albedo. A `CPUParticles3D` tints it with its `color_ramp`; set
## `albedo_color` on a copy to tint one mesh. `additive` blends the shape as
## light, so hot cores glow instead of hiding what is behind them.
static func particle_material(shape: StringName, additive: bool = false) -> StandardMaterial3D:
	if not SHAPES.has(shape):
		shape = DOT
	var key := "%s|%s" % [shape, additive]
	if _particle_materials.has(key):
		return _particle_materials[key]
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = shape_texture(shape)
	_particle_materials[key] = material
	return material


## QuadMesh of `size` metres across with the cached particle material of
## `shape`. Give it to `CPUParticles3D.mesh` for a custom particle node.
static func particle_mesh(shape: StringName, size: float, additive: bool = false) -> QuadMesh:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(maxf(0.01, size), maxf(0.01, size))
	mesh.material = particle_material(shape, additive)
	return mesh


## Cached unshaded billboard material of one glowing sprite of `element` in
## `shape`, already tinted hot. Use it on a `QuadMesh` or `Sprite3D` to draw a
## spell head, an orb or a marker. `additive` makes it a light glow.
static func glow_material(element: StringName, shape: StringName, additive: bool = false) -> StandardMaterial3D:
	if not SHAPES.has(shape):
		shape = DOT
	var key := "%s|%s|%s" % [element, shape, additive]
	if _glow_materials.has(key):
		return _glow_materials[key]
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if additive:
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_texture = shape_texture(shape)
	material.albedo_color = Elements.hot_of(element)
	_glow_materials[key] = material
	return material


## Element colour ramp for particles: hot core, element colour, soft tone, clear.
## `alpha` scales the peak opacity. An unknown element reads as white.
static func ramp(element: StringName, alpha: float = 1.0) -> Gradient:
	var key := "%s|%.2f" % [element, alpha]
	if _ramps.has(key):
		return _ramps[key]
	var hot := Elements.hot_of(element)
	var main := Elements.color_of(element)
	var soft := Elements.soft_of(element)
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.25, 0.7, 1.0])
	gradient.colors = PackedColorArray([
		Color(hot, alpha),
		Color(hot.lerp(main, 0.5), alpha),
		Color(main.lerp(soft, 0.5), alpha * 0.8),
		Color(soft, 0.0),
	])
	_ramps[key] = gradient
	return gradient


## Cached unshaded material for `ImmediateMesh` ribbons: transparent, double
## sided and vertex colour as albedo. `ring` uses its additive sibling
## `glow_ribbon_material`; a custom slash, beam or trail mesh can use either.
static func ribbon_material() -> StandardMaterial3D:
	if _ribbon_material != null:
		return _ribbon_material
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	_ribbon_material = material
	return _ribbon_material


## Cached additive ribbon material for lights: rings, bolts, beams and trails.
## Unshaded, double sided, vertex colour as albedo, blended as light. It draws
## after ordinary transparent surfaces, so light ribbons sit on top of a ground
## footprint instead of being dimmed by it.
static func glow_ribbon_material() -> StandardMaterial3D:
	if _glow_ribbon_material != null:
		return _glow_ribbon_material
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	material.render_priority = 2
	_glow_ribbon_material = material
	return _glow_ribbon_material


static func _merged(form: StringName, opts: Dictionary) -> Dictionary:
	var out: Dictionary = DEFAULTS[form].duplicate(true)
	for key in opts.keys():
		out[key] = opts[key]
	return out


static func _ramp_for(element: StringName, o: Dictionary) -> Gradient:
	var custom: Variant = o.get("ramp")
	if custom is Gradient:
		return custom
	return ramp(element, float(o.get("alpha", 1.0)))


static func _ready(parent: Node, element: StringName) -> bool:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return false
	return Elements.exists(element)


static func _flat(value: Vector3) -> Vector3:
	var flat := Vector3(value.x, 0.0, value.z)
	return flat.normalized() if flat.length() > 0.01 else Vector3.RIGHT


## Frees `node` after `seconds` even when its one-shot signal never fires. A
## tween bound to the node pauses and dies with it, like every tween in the game.
static func _free_after(node: Node, seconds: float) -> void:
	if not node.is_inside_tree():
		return
	var tween := node.create_tween()
	tween.tween_interval(maxf(0.01, seconds))
	tween.tween_callback(node.queue_free)


## Short bright flash at the centre of a burst, added as a sibling of the
## particles under the same parent. Frees itself.
static func _flash(parent: Node, element: StringName, at: Vector3, size: float, life: float) -> void:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var node := MeshInstance3D.new()
	node.name = "FxFlash"
	var quad := QuadMesh.new()
	var span := maxf(0.15, size * 3.8)
	quad.size = Vector2(span, span)
	quad.material = glow_material(element, DOT, true)
	node.mesh = quad
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.global_position = at
	node.scale = Vector3(0.45, 0.45, 0.45)
	var flash_time := clampf(life * 0.55, 0.08, 0.22)
	var tween := node.create_tween().set_parallel(true)
	tween.tween_property(node, "scale", Vector3(1.55, 1.55, 1.55), flash_time).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tween.tween_property(node, "transparency", 1.0, flash_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.chain().tween_callback(node.queue_free)
	_free_after(node, flash_time + 0.15)


## Adds the element's own child layers under the `FxZone` particle node, so they
## share its owner, its position and its free.
static func _dress_zone(host: CPUParticles3D, element: StringName, radius: float) -> void:
	match element:
		Elements.FLAME:
			_flame_zone(host, radius)
		Elements.SHADOW:
			_shadow_zone(host, radius)
		Elements.VOID:
			_void_zone(host, radius)
		Elements.LIGHTNING:
			_storm_zone(host, radius)


## Burning patch dressing: animated flame sheets drawn by `fx_flame.gdshader`,
## licking flame tongues, drifting embers and dark smoke.
static func _flame_zone(host: CPUParticles3D, radius: float) -> void:
	var r := maxf(0.4, radius)
	if _flames_script == null:
		_flames_script = load("res://fx_flames.gd") as GDScript
	if _flames_script != null:
		var field: Node3D = _flames_script.new()
		field.name = "FlameField"
		field.set("element", Elements.FLAME)
		field.set("radius", r)
		host.add_child(field)
	var body := _layer(host, "FlameBody", FLAME, r * 0.6, false, _fire_ramp(), 20, 0.52, _disc_points(r * 0.72, 20, 131))
	body.direction = Vector3.UP
	body.spread = 9.0
	body.gravity = Vector3(0.0, 0.35, 0.0)
	body.initial_velocity_min = 0.6 * r
	body.initial_velocity_max = 1.3 * r
	body.scale_amount_min = 0.7
	body.scale_amount_max = 1.2
	body.scale_amount_curve = _curve([Vector2(0.0, 0.45), Vector2(0.2, 1.0), Vector2(0.65, 0.85), Vector2(1.0, 0.25)])
	body.angle_min = -12.0
	body.angle_max = 12.0
	body.angular_velocity_min = -55.0
	body.angular_velocity_max = 55.0
	var embers := _layer(host, "FlameEmbers", STAR, maxf(0.06, r * 0.06), true, _ember_ramp(), 20, 1.05, _disc_points(r * 0.72, 22, 389))
	embers.direction = Vector3.UP
	embers.spread = 34.0
	embers.gravity = Vector3(0.0, -0.9, 0.0)
	embers.initial_velocity_min = 0.45
	embers.initial_velocity_max = 1.3 + 0.3 * r
	embers.scale_amount_min = 0.45
	embers.scale_amount_max = 1.0
	embers.angular_velocity_min = -200.0
	embers.angular_velocity_max = 200.0
	var smoke := _layer(host, "FlameSmoke", WISP, r * 0.62, false, _smoke_ramp(), 10, 1.45, _disc_points(r * 0.6, 12, 503))
	smoke.direction = Vector3.UP
	smoke.spread = 16.0
	smoke.gravity = Vector3(0.0, 0.22, 0.0)
	smoke.initial_velocity_min = 0.3
	smoke.initial_velocity_max = 0.85
	smoke.scale_amount_min = 0.7
	smoke.scale_amount_max = 1.2
	smoke.angular_velocity_min = -18.0
	smoke.angular_velocity_max = 18.0


## Shadow smear dressing: bright violet wisps that curl up out of the pool, and
## additive violet motes rising through them.
static func _shadow_zone(host: CPUParticles3D, radius: float) -> void:
	var r := maxf(0.4, radius)
	# Bright violet smoke, not additive: it stays readable over the dark smear,
	# the asphalt and the pale crossing stripes alike. The wisps start evenly
	# across the pool, some already a little lifted, and climb well clear of the
	# outline so they read as smoke rising off it.
	var points := _spread_points(r * 0.84, 36, 121)
	for i in points.size():
		points[i].y = 0.12 + 0.5 * fmod(float(i) * 0.618, 1.0)
	var wisps := _layer(host, "ShadowWisps", WISP, r * 0.66, false, _shadow_wisp_ramp(), 36, 1.5, points)
	wisps.direction = Vector3.UP
	wisps.spread = 16.0
	wisps.gravity = Vector3(0.0, 0.25, 0.0)
	wisps.initial_velocity_min = 0.65
	wisps.initial_velocity_max = 1.7
	wisps.scale_amount_min = 0.65
	wisps.scale_amount_max = 1.05
	wisps.scale_amount_curve = _curve([Vector2(0.0, 0.5), Vector2(0.4, 1.0), Vector2(1.0, 1.2)])
	wisps.angular_velocity_min = -36.0
	wisps.angular_velocity_max = 36.0
	var motes := _layer(host, "ShadowMotes", DOT, maxf(0.055, r * 0.075), true, ramp(Elements.SHADOW, 0.95), 18, 1.15, _disc_points(r * 0.78, 18, 223))
	motes.direction = Vector3.UP
	motes.spread = 34.0
	motes.gravity = Vector3(0.0, 0.32, 0.0)
	motes.initial_velocity_min = 0.35
	motes.initial_velocity_max = 1.0
	motes.scale_amount_min = 0.5
	motes.scale_amount_max = 1.0


## Void rift dressing: dark wisps lifting off the tear and pale drifting motes.
static func _void_zone(host: CPUParticles3D, radius: float) -> void:
	var r := maxf(0.4, radius)
	var wisps := _layer(host, "VoidWisps", WISP, r * 0.42, false, _void_wisp_ramp(), 18, 1.5, _disc_points(r * 0.82, 18, 317))
	wisps.direction = Vector3.UP
	wisps.spread = 18.0
	wisps.gravity = Vector3(0.0, 0.14, 0.0)
	wisps.initial_velocity_min = 0.3
	wisps.initial_velocity_max = 0.85
	wisps.angular_velocity_min = -30.0
	wisps.angular_velocity_max = 30.0
	var motes := _layer(host, "VoidMotes", STAR, maxf(0.055, r * 0.065), true, ramp(Elements.VOID, 1.0), 18, 1.25, _disc_points(r * 0.74, 18, 419))
	motes.direction = Vector3.UP
	motes.spread = 35.0
	motes.gravity = Vector3(0.0, 0.4, 0.0)
	motes.initial_velocity_min = 0.3
	motes.initial_velocity_max = 0.95
	motes.scale_amount_min = 0.5
	motes.scale_amount_max = 1.0
	motes.angular_velocity_min = -160.0
	motes.angular_velocity_max = 160.0


## Storm field dressing: additive sparks snapping up from the field and a
## looping `FxArcs` node that redraws jagged bolts across and over it.
static func _storm_zone(host: CPUParticles3D, radius: float) -> void:
	var r := maxf(0.4, radius)
	var sparks := _layer(host, "StormSparks", STREAK, maxf(0.075, r * 0.075), true, ramp(Elements.LIGHTNING, 1.0), 18, 0.55, _disc_points(r * 0.88, 18, 577))
	sparks.direction = Vector3.UP
	sparks.spread = 48.0
	sparks.gravity = Vector3(0.0, -1.1, 0.0)
	sparks.initial_velocity_min = 0.8
	sparks.initial_velocity_max = 2.3
	sparks.scale_amount_min = 0.5
	sparks.scale_amount_max = 1.0
	sparks.angular_velocity_min = -240.0
	sparks.angular_velocity_max = 240.0
	if _arcs_script == null:
		_arcs_script = load("res://fx_arcs.gd") as GDScript
	if _arcs_script != null:
		var arcs: Node3D = _arcs_script.new()
		arcs.name = "FxArcs"
		arcs.set("element", Elements.LIGHTNING)
		arcs.set("radius", r)
		host.add_child(arcs)


## One particle layer of the zone dressing: looping, emitting from `points`
## across the floor and using the shared shape mesh.
static func _layer(parent: Node, layer_name: String, shape: StringName, size: float, additive: bool, gradient: Gradient, amount: int, lifetime: float, points: PackedVector3Array) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = layer_name
	p.amount = maxi(1, amount)
	p.lifetime = maxf(0.1, lifetime)
	p.preprocess = p.lifetime
	p.emitting = true
	p.one_shot = false
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_POINTS
	p.emission_points = points
	p.scale_amount_min = 0.65
	p.scale_amount_max = 1.05
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.color_ramp = gradient
	p.mesh = particle_mesh(shape, maxf(0.02, size), additive)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	return p


## Evenly spread points across a disc of `radius` metres on the golden angle,
## with a little seeded jitter, so a layer never clumps on one side.
static func _spread_points(radius: float, count: int, seed_value: int) -> PackedVector3Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var points := PackedVector3Array()
	var total := maxi(1, count)
	var phase := rng.randf_range(0.0, TAU)
	for i in total:
		var angle := phase + float(i) * 2.39996323
		var reach := radius * sqrt((float(i) + 0.5) / float(total)) * rng.randf_range(0.86, 1.0)
		points.append(Vector3(cos(angle) * reach, 0.0, sin(angle) * reach))
	return points


## Deterministic random points across a disc of `radius` metres, in the XZ
## plane. `seed` keeps every capture and test frame repeatable.
static func _disc_points(radius: float, count: int, seed_value: int) -> PackedVector3Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var points := PackedVector3Array()
	for i in maxi(1, count):
		var angle := rng.randf_range(0.0, TAU)
		var reach := radius * sqrt(rng.randf())
		points.append(Vector3(cos(angle) * reach, 0.0, sin(angle) * reach))
	return points


static func _gradient(offsets: Array, colors: Array) -> Gradient:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array(offsets)
	gradient.colors = PackedColorArray(colors)
	return gradient


static func _curve(points: Array) -> Curve:
	var curve := Curve.new()
	for point in points:
		curve.add_point(point)
	return curve


static func _fire_ramp() -> Gradient:
	return _gradient([0.0, 0.16, 0.45, 0.78, 1.0], [
		Color(1.0, 0.86, 0.42, 0.9), Color(1.0, 0.62, 0.16, 0.96),
		Color(1.0, 0.36, 0.07, 0.85), Color(0.72, 0.14, 0.03, 0.5),
		Color(0.18, 0.04, 0.02, 0.0),
	])


static func _ember_ramp() -> Gradient:
	return _gradient([0.0, 0.3, 0.7, 1.0], [
		Color(1.0, 0.96, 0.75, 1.0), Color(1.0, 0.74, 0.32, 0.95),
		Color(1.0, 0.38, 0.1, 0.7), Color(0.6, 0.15, 0.03, 0.0),
	])


static func _smoke_ramp() -> Gradient:
	return _gradient([0.0, 0.25, 0.7, 1.0], [
		Color(0.06, 0.04, 0.05, 0.0), Color(0.1, 0.07, 0.08, 0.4),
		Color(0.18, 0.13, 0.13, 0.26), Color(0.25, 0.2, 0.2, 0.0),
	])


static func _shadow_wisp_ramp() -> Gradient:
	return _gradient([0.0, 0.14, 0.45, 0.8, 1.0], [
		Color(0.3, 0.13, 0.6, 0.0), Color(0.52, 0.28, 0.96, 0.82),
		Color(0.64, 0.38, 1.0, 0.72), Color(0.74, 0.5, 1.0, 0.42),
		Color(0.78, 0.55, 1.0, 0.0),
	])


static func _void_wisp_ramp() -> Gradient:
	return _gradient([0.0, 0.15, 0.45, 0.75, 1.0], [
		Color(0.1, 0.04, 0.2, 0.0), Color(0.26, 0.1, 0.46, 0.68),
		Color(0.48, 0.22, 0.78, 0.5), Color(0.72, 0.4, 1.0, 0.26),
		Color(0.74, 0.44, 1.0, 0.0),
	])


static func _aura_haze_ramp(element: StringName) -> Gradient:
	var fill := Elements.color_of(element)
	var soft := Elements.soft_of(element)
	if element == Elements.SHADOW:
		return _gradient([0.0, 0.2, 0.55, 0.85, 1.0], [
			Color(fill, 0.0), Color(fill.lerp(soft, 0.55), 0.62),
			Color(fill.lerp(soft, 0.9), 0.5), Color(soft, 0.24), Color(soft, 0.0),
		])
	if element == Elements.VOID:
		return _gradient([0.0, 0.2, 0.55, 0.85, 1.0], [
			Color(fill.darkened(0.4), 0.0), Color(fill.darkened(0.2), 0.58),
			Color(fill, 0.44), Color(soft, 0.2), Color(soft, 0.0),
		])
	return _gradient([0.0, 0.2, 0.55, 0.85, 1.0], [
		Color(0.15, 0.06, 0.04, 0.0), Color(fill.lerp(soft, 0.5), 0.5),
		Color(fill.darkened(0.15), 0.36), Color(0.3, 0.1, 0.05, 0.18),
		Color(0.2, 0.07, 0.04, 0.0),
	])


## Direction from world point `at` to the active camera, so a bolt strip can
## turn its face to the viewer. Zero when there is no camera to face.
static func _view_dir(parent: Node, at: Vector3) -> Vector3:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return Vector3.ZERO
	var cam := parent.get_viewport().get_camera_3d()
	if cam == null:
		return Vector3.ZERO
	var view := cam.global_position - at
	return view.normalized() if view.length() > 0.05 else Vector3.ZERO


## Draws one ribbon strip of a bolt: a band around `points` that narrows at
## both ends to about a fifth of its width when `taper` is on, so a bolt never
## ends in a blunt cut. With `soft` the colour fades to clear at both edges, so
## a wide glow reads as a halo instead of a flat band. The strip lies on the
## side that faces `view` (the direction to the camera), so it shows its full
## width; it falls back to the horizontal side when `view` is zero or end-on.
## Used twice per path for the glow and the core.
static func _add_bolt_strip(mesh: ImmediateMesh, points: Array[Vector3], width: float, color: Color, width_scale: float, taper: bool, view: Vector3 = Vector3.ZERO, soft: bool = false) -> void:
	if points.size() < 2:
		return
	var last := points.size() - 1
	var strip_dir := (points[last] - points[0]).normalized()
	var side := strip_dir.cross(view)
	if side.length() < 0.05:
		side = strip_dir.cross(Vector3.UP)
	if side.length() < 0.05:
		side = Vector3.RIGHT
	side = side.normalized()
	var half := width * width_scale * 0.5
	if soft:
		var clear := Color(color, 0.0)
		_bolt_band(mesh, points, side, half, clear, color, taper)
		_bolt_band(mesh, points, side, half, color, clear, taper)
	else:
		_bolt_band(mesh, points, side, half, color, color, taper)


## One triangle strip of a bolt between the edge `inner` and the opposite edge
## `outer` of the band, along `side` from each path point.
static func _bolt_band(mesh: ImmediateMesh, points: Array[Vector3], side: Vector3, half_width: float, inner: Color, outer: Color, taper: bool) -> void:
	var last := points.size() - 1
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, glow_ribbon_material())
	for i in points.size():
		var t := float(i) / float(last)
		var shape := (0.22 + 0.78 * sin(t * PI)) if taper else 1.0
		var half := half_width * shape
		mesh.surface_set_color(inner)
		mesh.surface_add_vertex(points[i] - side * half)
		mesh.surface_set_color(outer)
		mesh.surface_add_vertex(points[i] + side * half)
	mesh.surface_end()


static func _draw_shape(shape: StringName) -> Image:
	var size := 64
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var u := (float(x) + 0.5) / float(size) * 2.0 - 1.0
			var v := (float(y) + 0.5) / float(size) * 2.0 - 1.0
			var dx := absf(u)
			var dy := absf(v)
			var d := Vector2(dx, dy).length()
			var alpha := 0.0
			match shape:
				STAR:
					var core := clampf(1.0 - d, 0.0, 1.0)
					var long_arm := clampf(1.0 - dy * 9.0, 0.0, 1.0) * clampf(1.0 - dx, 0.0, 1.0)
					var short_arm := clampf(1.0 - dx * 9.0, 0.0, 1.0) * clampf(1.0 - dy, 0.0, 1.0)
					alpha = clampf(core * core + maxf(long_arm, short_arm) * 0.9, 0.0, 1.0)
				SHARD:
					alpha = clampf((0.95 - dx - dy) * 3.5, 0.0, 1.0)
				FLAME:
					var t := clampf((v + 1.0) * 0.5, 0.0, 1.0)
					var sway := sin(t * 3.6 + 0.5) * 0.16 * (1.0 - t * 0.4) + sin(t * 8.0 + 1.3) * 0.05
					var width := 0.72 * pow(1.0 - t * 0.9, 0.55) * (0.28 + 0.72 * smoothstep(0.05, 0.5, t)) * (1.0 - smoothstep(0.8, 1.0, t))
					var off := absf(u + sway) / maxf(width, 0.001)
					alpha = pow(smoothstep(1.0, 0.1, off), 0.8) * smoothstep(0.0, 0.06, t) * (0.55 + 0.45 * smoothstep(0.4, 0.95, t))
				WISP:
					var a1 := pow(clampf(1.0 - Vector2(u + 0.15, v - 0.05).length() * 1.35, 0.0, 1.0), 1.4)
					var a2 := pow(clampf(1.0 - Vector2(u - 0.28, v + 0.18).length() * 1.8, 0.0, 1.0), 1.5) * 0.75
					var a3 := pow(clampf(1.0 - Vector2(u - 0.05, v + 0.34).length() * 2.1, 0.0, 1.0), 1.8) * 0.55
					alpha = clampf(a1 + a2 + a3, 0.0, 1.0)
				STREAK:
					var half := 0.26 * (1.0 - v * v)
					alpha = pow(clampf(1.0 - dx / maxf(half, 0.001), 0.0, 1.0), 1.2) * smoothstep(-1.0, -0.85, v) * smoothstep(1.0, 0.85, v)
				_:
					alpha = pow(clampf(1.0 - d, 0.0, 1.0), 2.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	return image


## Ring mesh with a thin white-hot crest, soft shoulders inside and outside and
## a clear hole in the middle. Drawn additively so it reads as light.
static func _ring_mesh(element: StringName, outer: float, inner_factor: float, alpha: float) -> ImmediateMesh:
	var mesh := ImmediateMesh.new()
	var hot := Elements.hot_of(element)
	var main := Elements.color_of(element)
	var soft := Elements.soft_of(element)
	var inner := outer * inner_factor
	var crest := outer * 0.98
	var shoulder := lerpf(inner, crest, 0.72)
	var edge := outer * 1.07
	var lift := Vector3(0.0, 0.045, 0.0)
	var steps := 40
	# Three separate strips, two vertices per step: a single strip with four
	# vertices per step links the outer edge back to the next inner vertex and
	# tears triangles across the hole.
	_ring_band(mesh, steps, lift, inner, Color(soft, 0.0), shoulder, Color(main, alpha * 0.45))
	_ring_band(mesh, steps, lift, shoulder, Color(main, alpha * 0.45), crest, Color(hot.lerp(Color.WHITE, 0.35), alpha))
	_ring_band(mesh, steps, lift, crest, Color(hot.lerp(Color.WHITE, 0.35), alpha), edge, Color(main, 0.0))
	return mesh


## One band of the shockwave ring between `radius_a` and `radius_b`.
static func _ring_band(mesh: ImmediateMesh, steps: int, lift: Vector3, radius_a: float, color_a: Color, radius_b: float, color_b: Color) -> void:
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, glow_ribbon_material())
	for i in steps + 1:
		var angle := TAU * float(i) / float(steps)
		var dir := Vector3(cos(angle), 0.0, sin(angle))
		mesh.surface_set_color(color_a)
		mesh.surface_add_vertex(dir * radius_a + lift)
		mesh.surface_set_color(color_b)
		mesh.surface_add_vertex(dir * radius_b + lift)
	mesh.surface_end()
