class_name Bolt
extends Node3D

## The energy bolt a ranged enemy fires. It flies flat toward the player, and
## the first body on another team with a live `Health` child takes the hit.
## It is a sphere query each physics step, the same way `Attack` finds bodies,
## so a bolt never needs a collision layer of its own.

## A body took the hit and the bolt is gone.
signal hit_landed(target: Node, damage: float)

## Travel speed in units per second.
@export var speed := 12.0
## Seconds before the bolt fades even when it hits nothing.
@export var lifetime := 2.0
## Damage handed to the body it hits.
@export var damage := 8.0
## Radius of the hit sphere around the bolt.
@export var radius := 0.3
## Push speed given to the body it hits.
@export var push := 3.0

## Team of the shooter. Bodies with the same team are passed through.
var team := "enemy"
## Node that fired it, so it cannot hit itself.
var shooter: Node
## Flat unit vector the bolt travels along.
var direction := Vector3.RIGHT
## Element of the head, its trail and the burst it leaves where it lands. A
## stage sets it from the zone it is fighting in, so the Spire's bolts throw
## lightning and the Ruin Den's bolts burn.
@export var element: StringName = Elements.LIGHTNING

var _age := 0.0
var _trail: CPUParticles3D
var _looked := false


## Points the bolt from `from` toward `toward`. The ranged enemy calls this
## right after adding it to the scene.
func setup(owner_node: Node, toward: Vector3, hit_damage: float = -1.0) -> void:
	shooter = owner_node
	if hit_damage >= 0.0:
		damage = hit_damage
	var flat := Vector3(toward.x, 0.0, toward.z)
	direction = flat.normalized() if flat.length() > 0.01 else Vector3.RIGHT
	if owner_node is Node3D:
		team = str(owner_node.get("team"))
	_look()
	# A bolt added to the scene before it was pointed still needs its trail sent
	# the right way.
	if _trail != null:
		_trail.direction = -direction


func _ready() -> void:
	_look()


## Gives the bolt a body of its own: a glowing head in its element and a trail of
## motes that stay where they were let go, so a bolt crossing the road leaves a
## streak instead of a floating bead. Built once, when the bolt joins the tree.
func _look() -> void:
	if _looked or not is_inside_tree():
		return
	_looked = true
	var head := MeshInstance3D.new()
	head.name = "Head"
	var quad := QuadMesh.new()
	quad.size = Vector2(radius, radius) * 3.4
	quad.material = Fx.glow_material(element, Fx.SHARD)
	head.mesh = quad
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(head)
	_trail = CPUParticles3D.new()
	_trail.name = "Trail"
	_trail.amount = 26
	_trail.lifetime = 0.26
	_trail.local_coords = false
	_trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_trail.emission_sphere_radius = radius * 0.35
	_trail.direction = -direction
	_trail.spread = 8.0
	_trail.gravity = Vector3.ZERO
	_trail.initial_velocity_min = 0.08
	_trail.initial_velocity_max = 0.35
	_trail.scale_amount_min = 0.4
	_trail.scale_amount_max = 1.0
	_trail.color_ramp = Fx.ramp(element, 0.8)
	_trail.emission_sphere_radius = radius * 0.5
	_trail.mesh = Fx.particle_mesh(Fx.DOT, radius * 1.1)
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trail.emitting = true
	add_child(_trail)


## The burst a bolt leaves where it lands, in its own element.
func _impact(at: Vector3) -> void:
	var holder := get_parent()
	if holder == null or not is_instance_valid(holder) or not holder.is_inside_tree():
		return
	Fx.burst(holder, element, at, {
		"count": 12, "life": 0.24, "size": 0.14, "shape": Fx.STAR,
		"speed": 2.2, "radius": 0.14,
	})


func _physics_process(dt: float) -> void:
	_age += dt
	if _age >= lifetime:
		queue_free()
		return
	global_position += direction * speed * dt
	for body in _bodies_at(global_position):
		if body == shooter:
			continue
		if body.get("team") == team:
			continue
		var health := _health_of(body)
		if health == null or health.is_dead:
			continue
		# The shooter can die while its bolt is still in the air.
		var source: Node = shooter if is_instance_valid(shooter) else null
		if health.damage(damage, source, direction * push):
			hit_landed.emit(body, damage)
			_impact(global_position)
			queue_free()
			return


func _health_of(body: Node) -> Health:
	var direct := body.get_node_or_null("Health") as Health
	if direct:
		return direct
	if body is Health:
		return body as Health
	return null


func _bodies_at(point: Vector3) -> Array:
	if not is_inside_tree():
		return []
	var space := get_world_3d().direct_space_state
	var shape := SphereShape3D.new()
	shape.radius = radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, point)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var found := []
	for hit in space.intersect_shape(query, 8):
		var body = hit.get("collider")
		if body and not found.has(body):
			found.append(body)
	return found
