class_name Attack
extends Node

## Reusable melee attack for the player and for future enemies.
## It only asks a hit body for a `Health` child named "Health" and calls
## `damage` on it. What a hit looks like belongs to presentation: connect
## `swung` and `hit_landed` for effects, audio and screen shake.
##
## The owner needs two things: a `direction` Vector3 and an `alive` bool. A node
## without them still works; every hit is allowed and the swing goes right.
## A body with the same `team` as the owner is skipped, so enemies never hit
## each other. A body without a `team` is always a valid target.

## A swing started. `toward` is a flat unit vector.
signal swung(origin: Vector3, toward: Vector3, heavy: bool)
## A hit landed on a body with a live `Health` child.
signal hit_landed(target: Node, damage: float, at: Vector3)
## The cooldown ended and a swing is possible again.
signal ready_changed(ready: bool)

## Damage of the fast swing. Set from the active weapon by `refresh_weapon()`.
@export var light_damage: float = 12.0
## Damage of the slow swing. Set from the active weapon by `refresh_weapon()`.
@export var heavy_damage: float = 26.0
## Distance from the body centre to the middle of the light hit sphere.
@export var light_reach: float = 1.9
## Distance for the heavy swing.
@export var heavy_reach: float = 2.4
## Seconds before the next light swing.
@export var light_cooldown: float = 0.32
## Seconds before the next heavy swing.
@export var heavy_cooldown: float = 0.85
## Radius of the hit sphere.
@export var hit_radius: float = 0.8
## Height of the hit sphere above the actor origin.
@export var hit_height: float = 1.05
## Push speed given to a hit target. It is the length of the knockback vector.
@export var light_push: float = 4.0
@export var heavy_push: float = 7.0

## Actor that owns this component. Defaults to the parent node.
var actor: Node3D
## Seconds left before another swing.
var cooldown_left: float = 0.0
## Multiplier on every swing's damage. Level-up cards raise it; 1.0 is base.
var damage_mult: float = 1.0
## Active weapon item. Starts as the unrolled Twin Curved Daggers.
var weapon: Dictionary = Weapons.starter_item()
## Flat BLADES upgrade level. Each level adds 4 light and 8 heavy damage
## after the weapon roll and buffs, before `damage_mult`.
var blade_level: int = 0


func _ready() -> void:
	actor = get_parent() as Node3D
	refresh_weapon()


## Makes `item` the active weapon and updates damage, cooldowns and reach from
## its roll, buffs and traits. Unknown items fall back to the starter weapon.
func set_weapon(item: Dictionary) -> void:
	if Weapons.effective(item).is_empty():
		weapon = Weapons.starter_item()
	else:
		weapon = Weapons.deserialize(Weapons.serialize(item))
	refresh_weapon()


## Copy of the active weapon item.
func weapon_item() -> Dictionary:
	return weapon


## Sets the BLADES upgrade level and recomputes the swing numbers.
func set_blade_level(level: int) -> void:
	var use_level := maxi(0, level)
	if use_level == blade_level:
		return
	blade_level = use_level
	refresh_weapon()


## Recomputes light and heavy damage, cooldowns and reach from the active
## weapon, roll, buffs, traits and BLADES flat bonus. Card damage stays in
## `damage_mult`, so the order is roll, buffs, BLADES flat, then card.
func refresh_weapon() -> void:
	var stats := Weapons.effective(weapon, blade_level)
	if stats.is_empty():
		weapon = Weapons.starter_item()
		stats = Weapons.effective(weapon, blade_level)
	light_damage = float(stats["light_damage"])
	heavy_damage = float(stats["heavy_damage"])
	light_cooldown = float(stats["light_cooldown"])
	heavy_cooldown = float(stats["heavy_cooldown"])
	light_reach = float(stats["light_reach"])
	heavy_reach = float(stats["heavy_reach"])


func _process(delta: float) -> void:
	if cooldown_left <= 0.0:
		return
	cooldown_left = maxf(0.0, cooldown_left - delta)
	if cooldown_left == 0.0:
		ready_changed.emit(true)


## True when the owner is alive and no cooldown is running.
func can_attack() -> bool:
	return cooldown_left <= 0.0 and _actor_alive()


## Swings fast. Returns true when the swing happened.
func light() -> bool:
	return swing(light_damage, light_reach, light_cooldown, false)


## Swings slow and hard. Returns true when the swing happened.
func heavy() -> bool:
	return swing(heavy_damage, heavy_reach, heavy_cooldown, true)


## Custom swing. Returns true when the swing happened, false when the owner is
## dead or the cooldown is open.
## Call it from `_physics_process`. A shape query outside the physics step finds
## no bodies, so a swing from `_process` would look like a miss.
func swing(damage: float, reach: float, cooldown: float = 0.3, is_heavy: bool = false) -> bool:
	if not actor or not is_inside_tree() or not can_attack():
		return false
	var toward := _toward()
	var origin := actor.global_position + Vector3.UP * hit_height
	var at := origin + toward * reach
	cooldown_left = maxf(cooldown, 0.0)
	swung.emit(origin, toward, is_heavy)
	var my_team = actor.get("team")
	for body in _bodies_at(at):
		var health := _health_of(body)
		if health == null or health.is_dead:
			continue
		if my_team != null and body.get("team") == my_team:
			continue
		var push := toward * (heavy_push if is_heavy else light_push)
		var dealt := damage * damage_mult
		if health.damage(dealt, actor, push):
			hit_landed.emit(body, dealt, at)
	return true


## Ends the cooldown at once. Use for respawns and for tests.
func clear_cooldown() -> void:
	cooldown_left = 0.0


func _toward() -> Vector3:
	var flat := Vector3.ZERO
	if actor:
		var direction = actor.get("direction")
		if direction is Vector3:
			flat = Vector3(direction.x, 0.0, direction.z)
	return flat.normalized() if flat.length() > 0.01 else Vector3.RIGHT


func _actor_alive() -> bool:
	if actor == null:
		return true
	var alive = actor.get("alive")
	return true if alive == null else bool(alive)


func _health_of(body: Node) -> Health:
	var direct := body.get_node_or_null("Health") as Health
	if direct:
		return direct
	if body is Health:
		return body as Health
	return null


func _bodies_at(point: Vector3) -> Array:
	if actor == null or not actor.is_inside_tree():
		return []
	var space := actor.get_world_3d().direct_space_state
	var shape := SphereShape3D.new()
	shape.radius = hit_radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, point)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	if actor is CollisionObject3D:
		query.exclude = [(actor as CollisionObject3D).get_rid()]
	var found := []
	for hit in space.intersect_shape(query, 8):
		var body = hit.get("collider")
		if body and body != actor and not found.has(body):
			found.append(body)
	return found
