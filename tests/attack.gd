extends SceneTree

# Checks the melee attack: reach, cooldown, damage, dead targets, a dead owner
# and the signals. Targets are plain bodies with a Health child, the same shape
# an enemy will have.

var tick := 0
var actor
var attack: Attack
var near: StaticBody3D
var far: StaticBody3D
var near_health: Health
var far_health: Health
var hit_count := 0
var swing_count := 0
var missed := 0

func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	change_scene_to_file("res://city_breach.tscn")

func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1

func on_hit(_target: Node, _damage: float, _at: Vector3):
	hit_count += 1

func on_swing(_origin: Vector3, _toward: Vector3, _heavy: bool):
	swing_count += 1

func make_target(at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.6
	shape.shape = sphere
	# The collider sits at body height, the way a character's capsule does.
	shape.position = Vector3(0, 1.0, 0)
	body.add_child(shape)
	var health := Health.new()
	health.name = "Health"
	# The immunity window belongs to the health task; here it would hide hits.
	health.invulnerability_time = 0.0
	body.add_child(health)
	current_scene.add_child(body)
	body.global_position = at
	return body

func _physics_process(_delta):
	if not current_scene:
		return false
	actor = current_scene.get_node("Dabik")
	attack = actor.get_node("Attack")
	if tick == 0:
		current_scene.get_node("HUD/Title").begin()
		current_scene.get_node("Stage").stop()
	tick += 1
	match tick:
		2:
			actor.get_node("Respawn").respawn_delay = 100.0
			near = make_target(actor.global_position + Vector3(1.3, 0, 0))
			near_health = near.get_node("Health")
			attack.hit_landed.connect(on_hit)
			attack.swung.connect(on_swing)
		6:
			verify(attack is Attack, "player has an attack component")
			verify(attack.light_damage == 12.0 and attack.heavy_damage == 26.0, "default damage")
			verify(attack.can_attack(), "attack ready at spawn")
			verify(hit_count == 0 and swing_count == 0, "no swing yet")
		8:
			verify(attack.light(), "light swing starts")
			verify(near_health.current_health == 88.0, "light hit removes 12 health")
			verify(hit_count == 1 and swing_count == 1, "hit and swing reported")
		9:
			verify(not attack.light(), "cooldown blocks a second swing")
			verify(near_health.current_health == 88.0, "blocked swing deals no damage")
		10:
			attack.clear_cooldown()
			verify(attack.heavy(), "heavy swing starts after the cooldown")
			verify(near_health.current_health == 62.0, "heavy hit removes 26 health")
			verify(hit_count == 2, "heavy swing reported")
			# A body needs a physics step to move, so pull the target out early.
			near.global_position = actor.global_position + Vector3(-6, 0, 0)
		12:
			far = make_target(actor.global_position + Vector3(8, 0, 0))
			far_health = far.get_node("Health")
			attack.clear_cooldown()
			verify(attack.light(), "swing into empty space starts")
			verify(far_health.current_health == 100.0, "out of reach target keeps health")
			verify(hit_count == 2, "miss reports no hit")
		14:
			near.global_position = actor.global_position + Vector3(1.3, 0, 0)
		16:
			near_health.kill()
			attack.clear_cooldown()
			verify(attack.light(), "swing at a dead target starts")
			verify(hit_count == 2, "dead target reports no hit")
			verify(near_health.current_health == 0.0, "dead target stays empty")
		17:
			verify(far_health.current_health == 100.0, "far target still untouched")
		18:
			actor.health.kill()
			verify(not attack.can_attack(), "downed player cannot attack")
			verify(not attack.light(), "downed player swing is refused")
		20:
			actor.health.reset()
			actor.reset_state()
			verify(attack.can_attack(), "attack works again after the respawn state")
		22:
			preload("res://tests/finish_run.gd").finish(self, bool(missed))
	return false
