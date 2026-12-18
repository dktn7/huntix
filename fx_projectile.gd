class_name FxProjectile
extends Node3D

## A visual projectile built by `Fx.projectile`: a glowing head with a soft
## halo and a particle trail that fly in a straight flat line, then play an
## element impact burst and ring and free themselves. It is presentation only
## and never damages a body. Connect `arrived` or set `on_arrive` to let
## gameplay act where it lands.

## The projectile reached the end of its range. `at` is the world point.
signal arrived(at: Vector3)

## Flat unit vector the projectile travels along.
var direction := Vector3.RIGHT
## Travel speed in metres per second.
var speed := 16.0
## Distance in metres from the start to where it arrives.
var distance := 14.0
## Element of the head, trail and impact burst.
var element: StringName = Elements.FLAME
## Number of sparks in the impact burst.
var impact_count := 18
## Seconds the impact burst lives.
var impact_life := 0.3
## Play the impact burst on arrival.
var impact := true
## Play a flat shockwave ring on arrival.
var impact_ring := true
## Optional callback called with the arrival point, right after `arrived`.
var on_arrive: Callable = Callable()

var _travelled := 0.0
var _done := false
var _impact_parent: Node


## Builds the head, halo and trail. `Fx.projectile` calls this before adding
## the node to the tree; `parent` is the node that receives the impact effects.
func build(for_element: StringName, head_shape: StringName, head_size: float, trail: bool, parent: Node) -> void:
	element = for_element
	_impact_parent = parent
	var size := maxf(0.02, head_size)
	var halo := MeshInstance3D.new()
	halo.name = "Halo"
	var halo_quad := QuadMesh.new()
	halo_quad.size = Vector2(size * 3.0, size * 3.0)
	halo_quad.material = Fx.glow_material(element, Fx.DOT, true)
	halo.mesh = halo_quad
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)
	var head := MeshInstance3D.new()
	head.name = "Head"
	var quad := QuadMesh.new()
	quad.size = Vector2(size * 1.9, size * 1.9)
	quad.material = Fx.glow_material(element, head_shape, true)
	head.mesh = quad
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(head)
	if not trail:
		return
	var motes := CPUParticles3D.new()
	motes.name = "Trail"
	motes.amount = 40
	motes.lifetime = 0.4
	motes.preprocess = 0.4
	motes.local_coords = false
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = size * 0.18
	motes.direction = -direction
	motes.spread = 8.0
	motes.gravity = Vector3.ZERO
	motes.initial_velocity_min = 0.25
	motes.initial_velocity_max = 1.2
	motes.damping_min = 1.0
	motes.damping_max = 2.0
	motes.scale_amount_min = 0.55
	motes.scale_amount_max = 1.0
	motes.scale_amount_curve = _shrink_curve()
	motes.angle_min = 0.0
	motes.angle_max = 360.0
	motes.color_ramp = Fx.ramp(element, 0.95)
	motes.mesh = Fx.particle_mesh(Fx.DOT, size * 1.0, true)
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.emitting = true
	add_child(motes)
	var sparks := CPUParticles3D.new()
	sparks.name = "Sparks"
	sparks.amount = 12
	sparks.lifetime = 0.36
	sparks.preprocess = 0.36
	sparks.local_coords = false
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = size * 0.12
	sparks.direction = -direction
	sparks.spread = 14.0
	sparks.gravity = Vector3(0.0, -0.8, 0.0)
	sparks.initial_velocity_min = 0.6
	sparks.initial_velocity_max = 1.8
	sparks.scale_amount_min = 0.45
	sparks.scale_amount_max = 1.0
	sparks.angle_min = 0.0
	sparks.angle_max = 360.0
	sparks.angular_velocity_min = -200.0
	sparks.angular_velocity_max = 200.0
	sparks.color_ramp = Fx.ramp(element, 1.0)
	sparks.mesh = Fx.particle_mesh(Fx.STAR, size * 0.55, true)
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sparks.emitting = true
	add_child(sparks)


func _shrink_curve() -> Curve:
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(0.5, 0.55))
	curve.add_point(Vector2(1.0, 0.1))
	return curve


func _physics_process(dt: float) -> void:
	if _done:
		return
	var step := minf(speed * dt, distance - _travelled)
	global_position += direction * step
	_travelled += step
	if _travelled >= distance - 0.0001:
		_arrive()


func _arrive() -> void:
	if _done:
		return
	_done = true
	set_physics_process(false)
	var at := global_position
	arrived.emit(at)
	if on_arrive.is_valid():
		on_arrive.call(at)
	var holder: Node = _impact_parent if is_instance_valid(_impact_parent) else get_parent()
	if impact and holder != null and is_instance_valid(holder) and holder.is_inside_tree():
		Fx.burst(holder, element, at, {
			"count": impact_count, "life": impact_life, "shape": Fx.STAR,
			"size": 0.2, "speed": 3.2, "radius": 0.16, "additive": true,
		})
		if impact_ring:
			Fx.ring(holder, element, at, {
				"radius": 0.25, "grow": maxf(0.7, float(impact_count) * 0.05),
				"life": maxf(0.24, impact_life), "alpha": 0.9, "band": 0.24,
			})
	queue_free()
