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
var _head: Node3D
var _looked := false
static var _solid: Dictionary = {}
static var _streaks: Dictionary = {}
static var _bodies: Dictionary = {}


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
	# A bolt added to the scene before it was pointed still needs aiming.
	_aim()


func _ready() -> void:
	_look()


## Gives the bolt a body of its own: a quarrel, not an orb. A bright tip and a
## shaft, both cut to point down the line the bolt travels, with a tight streak
## of motes left behind it, so a shot reads as aimed at where it is going instead
## of drifting through the air. Built once, when the bolt joins the tree.
func _look() -> void:
	if _looked or not is_inside_tree():
		return
	_looked = true
	var material := solid_material(element)
	_head = Node3D.new()
	_head.name = "Head"
	add_child(_head)
	var tip := MeshInstance3D.new()
	tip.name = "Tip"
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = maxf(0.02, radius * 0.17)
	cone.height = maxf(0.1, radius * 0.62)
	cone.radial_segments = 6
	cone.rings = 1
	tip.mesh = cone
	tip.material_override = material
	tip.rotation.x = PI * 0.5
	tip.position.z = radius * 0.42
	tip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_head.add_child(tip)
	var shaft := MeshInstance3D.new()
	shaft.name = "Shaft"
	var rod := BoxMesh.new()
	rod.size = Vector3(maxf(0.014, radius * 0.06), maxf(0.014, radius * 0.06), maxf(0.24, radius * 1.5))
	shaft.mesh = rod
	shaft.material_override = body_material(element)
	shaft.position.z = -radius * 0.36
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_head.add_child(shaft)
	_trail = CPUParticles3D.new()
	_trail.name = "Trail"
	_trail.amount = 24
	_trail.lifetime = 0.16
	_trail.local_coords = false
	_trail.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_trail.emission_sphere_radius = radius * 0.18
	_trail.spread = 3.0
	_trail.gravity = Vector3.ZERO
	_trail.initial_velocity_min = 0.5
	_trail.initial_velocity_max = 1.4
	_trail.scale_amount_min = 0.4
	_trail.scale_amount_max = 1.0
	_trail.color_ramp = Fx.ramp(element, 0.75)
	_trail.mesh = Fx.particle_mesh(Fx.DOT, radius * 0.8)
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trail.emitting = true
	add_child(_trail)
	_build_streak()
	_aim()


## The line the bolt draws behind itself: a tapering spike off the back of the
## shaft, so a shot reads as an arrow across the road and not a bead floating
## through it. Solid geometry rather than a flat plate, so it holds up from the
## side-on camera. Built in the head's own space, so it follows where it aims.
func _build_streak() -> void:
	if _head == null:
		return
	var streak := MeshInstance3D.new()
	streak.name = "Streak"
	var wisp := CylinderMesh.new()
	wisp.top_radius = 0.0
	wisp.bottom_radius = maxf(0.05, radius * 0.45)
	wisp.height = maxf(0.5, radius * 4.6)
	wisp.radial_segments = 5
	wisp.rings = 1
	streak.mesh = wisp
	streak.material_override = streak_material(element)
	streak.rotation.x = -PI * 0.5
	streak.position.z = -maxf(0.2, radius * 2.1)
	streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_head.add_child(streak)


## Cached material for the streak: the element's hot tone, half transparent and
## unshaded, so it glows without ever hiding what it flies past.
static func streak_material(for_element: StringName) -> StandardMaterial3D:
	if _streaks.has(for_element):
		return _streaks[for_element]
	var wisp := StandardMaterial3D.new()
	wisp.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	wisp.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	wisp.cull_mode = BaseMaterial3D.CULL_DISABLED
	wisp.albedo_color = Color(Elements.color_of(for_element), 0.55)
	_streaks[for_element] = wisp
	return wisp


## Points the quarrel down the line it travels, and the streak back along it.
func _aim() -> void:
	var flat := Vector3(direction.x, 0.0, direction.z)
	flat = flat.normalized() if flat.length() > 0.01 else Vector3.RIGHT
	if _head != null:
		var right := flat.cross(Vector3.UP).normalized()
		_head.basis = Basis(right, right.cross(flat).normalized(), flat)
	if _trail != null:
		_trail.direction = -flat


## Cached material for the quarrel itself: the shared glow colour and shape
## texture with the billboard turned off, so the head can hold a direction.
static func solid_material(for_element: StringName) -> StandardMaterial3D:
	if _solid.has(for_element):
		return _solid[for_element]
	var glow := (Fx.glow_material(for_element, Fx.SHARD) as StandardMaterial3D).duplicate() as StandardMaterial3D
	glow.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	glow.albedo_color = Elements.hot_of(for_element)
	_solid[for_element] = glow
	return glow


## Cached material for the shaft: the element's own colour, so the quarrel reads
## as a dart of that element instead of a white chip against the road.
static func body_material(for_element: StringName) -> StandardMaterial3D:
	if _bodies.has(for_element):
		return _bodies[for_element]
	var body := StandardMaterial3D.new()
	body.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	body.albedo_color = Elements.color_of(for_element)
	_bodies[for_element] = body
	return body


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
