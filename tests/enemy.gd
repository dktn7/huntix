extends SceneTree

# Checks the melee enemy in the real scene: notice range, chase, the wind-up
# that warns before the hit, the damage, the cooldown, friendly fire, waiting
# out of notice range, death, the hidden body and the return after the respawn
# delay.

const RESPAWN_DELAY := 0.5
const GRUNT := "res://grunt.tscn"
const SPAWN := Vector3(6, 0.2, 0.5)

var tick := 0
var actor
var enemy: Enemy
var body: Node3D
var missed := 0
var start_gap := 0.0
var other: Enemy

func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	change_scene_to_file("res://city_breach.tscn")

func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1

func _physics_process(_delta):
	if not current_scene:
		return false
	actor = current_scene.get_node("Dabik")
	tick += 1
	match tick:
		1:
			current_scene.get_node("HUD/Title").begin()
			current_scene.get_node("Stage").stop()
		2:
			enemy = (load(GRUNT) as PackedScene).instantiate() as Enemy
			var respawn := Respawn.new()
			respawn.name = "Respawn"
			respawn.respawn_delay = RESPAWN_DELAY
			enemy.add_child(respawn)
			enemy.position = SPAWN
			enemy.notice_range = 9.0
			current_scene.add_child(enemy)
			body = enemy.get_node("Body")
			enemy.activate(true)
			enemy.global_position = actor.global_position + Vector3(6, 0, 0)
			start_gap = enemy.global_position.distance_to(actor.global_position)
		4:
			verify(enemy.target == actor, "enemy found the player")
			verify(enemy.alive and enemy.health.current_health == enemy.health.max_health, "enemy starts alive at full health")
			verify(body.visible, "enemy body is shown when active")
			verify(not enemy.preview_visible(), "no swing arc is drawn while the enemy is idle")
		24:
			var gap := Vector2(enemy.global_position.x - actor.global_position.x, enemy.global_position.z - actor.global_position.z).length()
			verify(gap < start_gap - 0.5, "enemy walks toward the player")
			# A second enemy inside the first swing, frozen so it cannot act.
			other = (load(GRUNT) as PackedScene).instantiate() as Enemy
			other.position = actor.global_position + Vector3(0.8, 0, 0)
			current_scene.add_child(other)
			other.activate(true)
			other.set_physics_process(false)
		30:
			enemy.global_position = actor.global_position + Vector3(1.2, 0, 0)
		34:
			# Sideways mid-wind-up: the body has to turn onto the player again, or
			# the arc it showed points where the swing will not open.
			actor.global_position += Vector3(0, 0, 0.25)
		40:
			verify(enemy.state == Enemy.State.TELEGRAPH, "enemy winds up before it hits")
			verify(actor.health.current_health == 100.0, "the wind-up does not hurt yet")
			verify(enemy.preview_visible(), "the wind-up draws the arc it will land")
			verify(is_equal_approx(enemy.preview_radius(), enemy.attack.light_reach),
				"the arc is drawn at the reach the swing will use")
			var to_player: Vector3 = actor.global_position - enemy.global_position
			var bearing := atan2(to_player.x, to_player.z)
			var facing := atan2(enemy.direction.x, enemy.direction.z)
			verify(absf(angle_difference(facing, bearing)) < 0.05,
				"the body keeps turning onto the player through the wind-up")
			verify(absf(angle_difference(enemy.preview_facing(), facing)) < 0.05,
				"the arc follows the body's facing through the wind-up")
		60:
			verify(actor.health.current_health < 100.0, "enemy hurts the player")
			verify(actor.health.current_health <= 93.0, "enemy light hit removes 7 health")
			verify(other.health.current_health == other.health.max_health, "enemy swing does not hurt other enemies")
			other.queue_free()
		62:
			verify(enemy.cooldown_left() > 0.0 or actor.health.is_invulnerable, "enemy swing started a cooldown")
			verify(not enemy.preview_visible(), "the arc is gone once the swing has landed")
		76:
			enemy.global_position = actor.global_position + Vector3(20, 0, 0)
		78:
			# A body that just swung is still backing off on this tick, which is
			# its own recovery rather than a chase. What matters is that it is not
			# closing on a player it cannot see.
			var toward_player := enemy.global_position.direction_to(actor.global_position)
			var flat_velocity := Vector2(enemy.velocity.x, enemy.velocity.z)
			verify(flat_velocity.dot(Vector2(toward_player.x, toward_player.z)) <= 0.01,
				"enemy does not chase a player out of notice range")
		84:
			enemy.health.kill()
		86:
			verify(not enemy.alive, "enemy dies")
			verify(not body.visible, "dead enemy is hidden")
			verify(enemy.velocity == Vector3.ZERO, "dead enemy does not move")
		116:
			verify(enemy.alive, "enemy returns after the respawn delay")
			verify(enemy.health.current_health == enemy.health.max_health, "returning enemy is at full health")
			verify(body.visible, "returning enemy is shown")
			var back := enemy.global_position
			verify(absf(back.x - 6.0) < 0.3 and absf(back.z - 0.5) < 0.3, "enemy returns to its spawn point")
		130:
			preload("res://tests/finish_run.gd").finish(self, bool(missed))
	return false
