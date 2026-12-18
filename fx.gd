class_name Fx
extends RefCounted

## Particle and visual-effect system for the Huntix world.
##
## One element table, one look per element, five forms. Any agent can build a
## particle effect in one call; nothing here needs a scene, a new dependency or
## an edit to gameplay:
##
## - `Fx.burst(parent, element, at, opts)` fires a one-shot spray of sparks and
##   frees itself. Use it for impacts, cast flashes and deaths.
## - `Fx.ring(parent, element, at, opts)` opens a flat ring on the ground that
##   grows and fades. Use it for shockwaves, arrivals and zone pulses.
## - `Fx.aura(body, element, opts)` adds a looping ring of motes that follows
##   `body`. Use it for a hunter's personal aura or an elite glow.
## - `Fx.projectile(parent, element, from, opts)` flies a glowing head with a
##   trail to the end of its range, plays the impact burst and frees itself. It
##   is presentation only: connect `arrived` or set `on_arrive` to let gameplay
##   act where it lands.
## - `Fx.zone(host, element, opts)` adds looping floor motes to a ground disc
##   that covers `radius` metres.
##
## Colours come from `Elements`: `color` is the body tone, `hot` the bright core
## and `soft` the deep tone the particles fade through. The order is always hot,
## then colour, then soft, then clear.
##
## Building blocks for effects outside the five forms: `shape_texture(shape)`,
## `particle_material(shape)`, `particle_mesh(shape, size)`,
## `glow_material(element, shape)`, `ramp(element, alpha)` and
## `ribbon_material()`. They return shared cached resources, so a custom node
## that uses them matches the system look and costs no extra setup.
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
## Every form `Fx` builds, in documentation order.
const FORMS: Array[StringName] = [BURST, RING, AURA, PROJECTILE, ZONE]

## Particle shapes: soft glow, four-point spark and hard crystal shard.
const DOT := &"dot"
const STAR := &"star"
const SHARD := &"shard"
## Every particle shape, in documentation order.
const SHAPES: Array[StringName] = [DOT, STAR, SHARD]

## Default options of every form. `defaults(form)` returns a copy; every option
## is optional at the call site. `direction` is flat for the projectile, the
## rest is world space. `duration` 0 means the effect lasts until its owner is
## freed. See `docs/systems/fx.md` for what each option does.
const DEFAULTS := {
	BURST: {
		"count": 18, "life": 0.32, "size": 0.16, "shape": STAR, "speed": 2.4,
		"spread": 180.0, "direction": Vector3.UP, "gravity": Vector3(0.0, -6.0, 0.0),
		"radius": 0.2, "alpha": 1.0,
	},
	RING: {
		"radius": 0.4, "grow": 1.6, "life": 0.4, "alpha": 0.9, "band": 0.3,
	},
	AURA: {
		"radius": 0.65, "count": 10, "life": 0.9, "size": 0.11, "shape": DOT,
		"height": 0.95, "rise": 0.25, "spin": 1.2, "duration": 0.0, "alpha": 0.85,
	},
	PROJECTILE: {
		"direction": Vector3.RIGHT, "speed": 16.0, "range": 14.0, "size": 0.3,
		"shape": SHARD, "trail": true, "impact": true, "impact_count": 14,
		"impact_life": 0.26,
	},
	ZONE: {
		"radius": 1.6, "count": 28, "life": 1.6, "size": 0.13, "shape": DOT,
		"rise": 0.35, "duration": 0.0, "alpha": 0.9,
	},
}

static var _textures: Dictionary = {}
static var _particle_materials: Dictionary = {}
static var _glow_materials: Dictionary = {}
static var _ramps: Dictionary = {}
static var _ribbon_material: StandardMaterial3D
static var _projectile_script: GDScript


## Copy of the default options of `form`, empty for an unknown form.
static func defaults(form: StringName) -> Dictionary:
	if not DEFAULTS.has(form):
		return {}
	return DEFAULTS[form].duplicate(true)


## One-shot spray of sparks at world point `at`, added under `parent`.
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
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	particles.emission_sphere_radius = maxf(0.0, float(o.radius))
	particles.direction = aim
	particles.spread = clampf(float(o.spread), 0.0, 180.0)
	particles.gravity = o.gravity
	particles.initial_velocity_min = float(o.speed) * 0.35
	particles.initial_velocity_max = maxf(0.0, float(o.speed))
	particles.scale_amount_min = 0.45
	particles.scale_amount_max = 1.0
	particles.angle_min = 0.0
	particles.angle_max = 360.0
	particles.color_ramp = ramp(element, float(o.alpha))
	particles.mesh = particle_mesh(o.shape, float(o.size))
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(particles)
	particles.global_position = at
	# `finished` is the natural end; the timer is the fallback for frames where
	# the node does not process, and both are safe to call twice.
	_free_after(particles, particles.lifetime + 0.15)
	particles.finished.connect(particles.queue_free)
	particles.restart()
	return particles


## One-shot flat ring that grows from `radius` to `radius + grow` and fades.
## Returns the mesh node, or null when `parent` is not in the scene tree or
## `element` is unknown.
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
	particles.color_ramp = ramp(element, float(o.alpha))
	particles.mesh = particle_mesh(o.shape, float(o.size))
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.position = Vector3(0.0, float(o.height), 0.0)
	body.add_child(particles)
	if float(o.duration) > 0.0:
		_free_after(particles, float(o.duration))
	return particles


## Looping floor motes for a ground zone disc of `radius` metres, added under
## `host` at its local origin. Use `ElementZone` for a damaging zone; this is
## the look on its own. Returns the particle node, or null when `host` is not in
## the scene tree or `element` is unknown.
static func zone(host: Node3D, element: StringName, opts: Dictionary = {}) -> CPUParticles3D:
	if host == null or not is_instance_valid(host) or not host.is_inside_tree():
		return null
	if not Elements.exists(element):
		return null
	var o := _merged(ZONE, opts)
	var particles := CPUParticles3D.new()
	particles.name = "FxZone"
	particles.amount = maxi(1, int(o.count))
	particles.lifetime = maxf(0.1, float(o.life))
	particles.preprocess = particles.lifetime
	particles.emitting = true
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	particles.emission_ring_axis = Vector3.UP
	particles.emission_ring_radius = maxf(0.02, float(o.radius)) * 0.9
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
	particles.color_ramp = ramp(element, float(o.alpha))
	particles.mesh = particle_mesh(o.shape, float(o.size))
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	particles.position = Vector3(0.0, 0.06, 0.0)
	host.add_child(particles)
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
	var arriving: Variant = o.get("on_arrive")
	if arriving is Callable:
		slug.on_arrive = arriving
	slug.build(element, o.shape, float(o.size), bool(o.trail), parent)
	parent.add_child(slug)
	slug.global_position = from
	return slug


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
## `albedo_color` on a copy to tint one mesh.
static func particle_material(shape: StringName) -> StandardMaterial3D:
	if not SHAPES.has(shape):
		shape = DOT
	if _particle_materials.has(shape):
		return _particle_materials[shape]
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.vertex_color_use_as_albedo = true
	material.albedo_texture = shape_texture(shape)
	_particle_materials[shape] = material
	return material


## QuadMesh of `size` metres across with the cached particle material of
## `shape`. Give it to `CPUParticles3D.mesh` for a custom particle node.
static func particle_mesh(shape: StringName, size: float) -> QuadMesh:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(maxf(0.01, size), maxf(0.01, size))
	mesh.material = particle_material(shape)
	return mesh


## Cached unshaded billboard material of one glowing sprite of `element` in
## `shape`, already tinted hot. Use it on a `QuadMesh` or `Sprite3D` to draw a
## spell head, an orb or a marker.
static func glow_material(element: StringName, shape: StringName) -> StandardMaterial3D:
	if not SHAPES.has(shape):
		shape = DOT
	var key := "%s|%s" % [element, shape]
	if _glow_materials.has(key):
		return _glow_materials[key]
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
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
## sided and vertex colour as albedo. `ring` uses it; a custom slash, beam or
## trail mesh can use it too.
static func ribbon_material() -> StandardMaterial3D:
	if _ribbon_material != null:
		return _ribbon_material
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.vertex_color_use_as_albedo = true
	_ribbon_material = material
	return material


static func _merged(form: StringName, opts: Dictionary) -> Dictionary:
	var out: Dictionary = DEFAULTS[form].duplicate(true)
	for key in opts.keys():
		out[key] = opts[key]
	return out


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


static func _draw_shape(shape: StringName) -> Image:
	var size := 32
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var centre := Vector2(size * 0.5 - 0.5, size * 0.5 - 0.5)
	var reach := float(size) * 0.5
	for y in size:
		for x in size:
			var dx := absf(float(x) - centre.x) / reach
			var dy := absf(float(y) - centre.y) / reach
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
				_:
					alpha = pow(clampf(1.0 - d, 0.0, 1.0), 2.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, alpha))
	return image


static func _ring_mesh(element: StringName, outer: float, inner_factor: float, alpha: float) -> ImmediateMesh:
	var mesh := ImmediateMesh.new()
	var hot := Elements.hot_of(element)
	var main := Elements.color_of(element)
	var soft := Elements.soft_of(element)
	var inner := outer * inner_factor
	var steps := 40
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, ribbon_material())
	for i in steps + 1:
		var angle := TAU * float(i) / float(steps)
		var dir := Vector3(cos(angle), 0.0, sin(angle))
		mesh.surface_set_color(Color(soft, 0.0))
		mesh.surface_add_vertex(dir * inner + Vector3.UP * 0.03)
		mesh.surface_set_color(Color(main.lerp(hot, 0.5), alpha))
		mesh.surface_add_vertex(dir * outer + Vector3.UP * 0.03)
	mesh.surface_end()
	return mesh
