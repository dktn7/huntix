class_name FxProjectile
extends Node3D

## A visual projectile built by `Fx.projectile`: a glowing head that flies in a
## straight flat line with a particle trail, then plays the impact burst and
## frees itself. It is presentation only and never damages a body. Connect
## `arrived` or set `on_arrive` to let gameplay act where it lands.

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
var impact_count := 14
## Seconds the impact burst lives.
var impact_life := 0.26
## Play the impact burst on arrival.
var impact := true
## Optional callback called with the arrival point, right after `arrived`.
var on_arrive: Callable = Callable()

var _travelled := 0.0
var _done := false
var _impact_parent: Node


## Builds the head and trail. `Fx.projectile` calls this before adding the node
## to the tree; `parent` is the node that receives the impact burst.
func build(for_element: StringName, head_shape: StringName, head_size: float, trail: bool, parent: Node) -> void:
	element = for_element
	_impact_parent = parent
	var size := maxf(0.02, head_size)
	var head := MeshInstance3D.new()
	head.name = "Head"
	var quad := QuadMesh.new()
	quad.size = Vector2(size * 1.6, size * 1.6)
	quad.material = Fx.glow_material(element, head_shape)
	head.mesh = quad
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(head)
	if not trail:
		return
	var motes := CPUParticles3D.new()
	motes.name = "Trail"
	motes.amount = 24
	motes.lifetime = 0.22
	motes.local_coords = false
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = size * 0.18
	motes.direction = -direction
	motes.spread = 9.0
	motes.gravity = Vector3.ZERO
	motes.initial_velocity_min = 0.15
	motes.initial_velocity_max = 0.55
	motes.scale_amount_min = 0.4
	motes.scale_amount_max = 1.0
	motes.angle_min = 0.0
	motes.angle_max = 360.0
	motes.color_ramp = Fx.ramp(element, 0.85)
	motes.mesh = Fx.particle_mesh(Fx.DOT, size * 0.7)
	motes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	motes.emitting = true
	add_child(motes)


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
			"size": 0.16, "speed": 2.6, "radius": 0.18,
		})
	queue_free()
