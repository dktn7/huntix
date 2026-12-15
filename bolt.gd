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

var _age := 0.0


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
