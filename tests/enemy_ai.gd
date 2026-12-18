extends SceneTree

# Checks the enemy director and the archetype behaviour: attack tokens, one
# slot per enemy, the wind-up that a hit cancels, the bruiser armour and its
# stagger threshold, the ranged enemy that keeps its distance and fires, the
# retreat and the bolt hit.

const GRUNT := "res://grunt.tscn"
const RANGED := "res://ranged.tscn"
const BRUISER := "res://bruiser.tscn"
const BOLT := "res://bolt.tscn"

var tick := 0
var phase := 0
var t := 0
var actor
var director: EnemyDirector
var missed := 0

var grunts: Array = []
var grunt: Enemy
var bruiser: Enemy
var ranged: Enemy
var interrupted := false
var armoured := false
var saw_bolt := false
var bolt_hurt := false
var retreat_from := 0.0
var edge: Array = []
var second: Enemy
var shooter_killed := false
var camper: Enemy
var saw_shove := false

func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	change_scene_to_file("res://city_breach.tscn")

func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1

func spawn(path: String, offset: Vector3) -> Enemy:
	var enemy := (load(path) as PackedScene).instantiate() as Enemy
	current_scene.add_child(enemy)
	enemy.global_position = actor.global_position + offset
	enemy.target = actor
	enemy.activate(true)
	if director:
		director.register(enemy)
	return enemy

func bolts() -> int:
	var count := 0
	for child in current_scene.get_children():
		if child is Bolt:
			count += 1
	return count

func gap_to_actor(enemy: Enemy) -> float:
	return Vector2(enemy.global_position.x - actor.global_position.x,
		enemy.global_position.z - actor.global_position.z).length()

func _physics_process(_delta):
	if not current_scene:
		return false
	actor = current_scene.get_node("Dabik")
	tick += 1
	if phase > 0:
		t += 1
	if director and actor:
		director.tick(actor.global_position)
	match phase:
		0:
			if tick == 1:
				current_scene.get_node("HUD/Title").begin()
				current_scene.get_node("Stage").stop()
				director = EnemyDirector.new()
				director.tokens_max = 2
			elif tick == 2:
				for offset in [Vector3(1.2, 0, 0), Vector3(-1.2, 0, 0),
						Vector3(0, 0, 1.2), Vector3(0, 0, -1.2)]:
					grunts.append(spawn(GRUNT, offset))
			elif tick == 20:
				verify(director.attackers().size() <= 2, "at most two enemies attack at once")
				verify(director.attackers().size() >= 1, "at least one enemy attacks")
				var waiting := false
				for enemy in grunts:
					if enemy.state == Enemy.State.WAIT:
						waiting = true
				verify(waiting, "an enemy without a token waits its turn")
				var points := []
				for enemy in grunts:
					points.append(director.slot_position(enemy))
				var apart := true
				for i in points.size():
					for j in range(i + 1, points.size()):
						if Vector2(points[i].x - points[j].x, points[i].z - points[j].z).length() < 0.4:
							apart = false
				verify(apart, "every enemy holds its own slot")
				var ringed := true
				for point in points:
					var gap := Vector2(point.x - actor.global_position.x, point.z - actor.global_position.z).length()
					if absf(gap - 2.9) > 0.4:
						ringed = false
				verify(ringed, "slots sit at the preferred distance")
			elif tick == 22:
				for enemy in director.attackers().duplicate():
					enemy.health.kill()
			elif tick == 30:
				verify(director.attackers().size() >= 1, "a freed token goes to a waiting enemy")
				for enemy in grunts:
					enemy.queue_free()
				director.clear()
				grunts.clear()
				phase = 1
				t = 0
		1:
			if t == 1:
				actor.health.set_health(100.0)
				actor.health.invulnerability_left = 0.0
				grunt = spawn(GRUNT, Vector3(1.2, 0, 0))
				interrupted = false
			elif grunt and not interrupted and grunt.state == Enemy.State.TELEGRAPH:
				interrupted = true
				grunt.health.damage(5.0, actor)
				verify(grunt.state == Enemy.State.HURT, "a hit during the wind-up cancels the attack")
				verify(actor.health.current_health == 100.0, "the cancelled attack never lands")
			elif t == 90:
				verify(interrupted, "the enemy reached a wind-up")
				grunt.queue_free()
				director.clear()
				actor.health.set_health(100.0)
				phase = 2
				t = 0
		2:
			if t == 1:
				bruiser = spawn(BRUISER, Vector3(1.7, 0, 0))
				armoured = false
			elif bruiser and not armoured and bruiser.state == Enemy.State.TELEGRAPH and bruiser.state_time >= 0.5:
				armoured = true
				bruiser.health.damage(5.0, actor, Vector3(4, 0, 0))
				verify(bruiser.state == Enemy.State.TELEGRAPH, "an armoured bruiser finishes its wind-up")
			elif t == 210:
				# Slower than it used to be on purpose: a body takes a beat to
				# decide, and a bruiser has further to walk before it swings.
				verify(armoured, "the bruiser reached the armoured half of its wind-up")
				verify(actor.health.current_health < 100.0, "the armoured wind-up lands its hit")
				bruiser.queue_free()
				director.clear()
				actor.health.set_health(100.0)
				phase = 3
				t = 0
		3:
			if t == 1:
				bruiser = spawn(BRUISER, Vector3(6, 0, 0))
			elif t == 10:
				bruiser.health.damage(5.0, actor, Vector3(4, 0, 0))
				verify(bruiser.state != Enemy.State.HURT, "one light hit does not stagger a bruiser")
			elif t == 12:
				bruiser.health.damage(5.0, actor, Vector3(4, 0, 0))
				verify(bruiser.state != Enemy.State.HURT, "two light hits do not stagger a bruiser")
			elif t == 14:
				bruiser.health.damage(5.0, actor, Vector3(4, 0, 0))
				verify(bruiser.state == Enemy.State.HURT, "three light hits in the window stagger a bruiser")
			elif t == 60:
				bruiser.queue_free()
				director.clear()
				actor.health.set_health(100.0)
				phase = 4
				t = 0
		4:
			if t == 1:
				ranged = spawn(RANGED, Vector3(7, 0, 0))
				saw_bolt = false
				bolt_hurt = false
			if bolts() > 0:
				saw_bolt = true
			if actor.health.current_health < 100.0:
				bolt_hurt = true
			if t == 20:
				verify(gap_to_actor(ranged) > 5.0, "the ranged enemy keeps its distance")
			elif t == 140:
				verify(saw_bolt, "the ranged enemy fires a bolt")
				verify(bolt_hurt, "the bolt hurts the player")
				retreat_from = gap_to_actor(ranged)
				ranged.global_position = actor.global_position + Vector3(2, 0, 0)
			elif t == 170:
				verify(gap_to_actor(ranged) > 3.0, "the ranged enemy backs away when the player closes in")
				verify(absf(ranged.global_position.x) <= 15.55 and absf(ranged.global_position.z) <= 4.15, "the ranged enemy stays on the street")
				ranged.set_physics_process(false)
				for child in current_scene.get_children():
					if child is Bolt:
						child.queue_free()
				actor.health.set_health(100.0)
				actor.health.invulnerability_left = 0.0
				phase = 5
				t = 0
		5:
			if t == 1:
				var bolt := (load(BOLT) as PackedScene).instantiate() as Bolt
				current_scene.add_child(bolt)
				bolt.global_position = actor.global_position + Vector3(3, 1.2, 0)
				bolt.setup(ranged, Vector3.LEFT, 8.0)
			elif t == 40:
				verify(actor.health.current_health <= 92.0, "a bolt removes 8 health")
				verify(bolts() == 0, "a bolt that lands is gone")
				phase = 6
				t = 0
		6:
			if t == 1:
				# Near a street edge two slot angles can mirror onto the same
				# point, so the ring has to reject a crowded destination.
				actor.global_position = Vector3(14.5, 0, 0)
				for offset in [Vector3(2, 0, 0), Vector3(-2, 0, 0),
						Vector3(0, 0, 2), Vector3(0, 0, -2)]:
					edge.append(spawn(GRUNT, offset))
			elif t == 10:
				var points := []
				for enemy in edge:
					points.append(director.slot_position(enemy))
				var apart := true
				for i in points.size():
					for j in range(i + 1, points.size()):
						if Vector2(points[i].x - points[j].x, points[i].z - points[j].z).length() < 0.85:
							apart = false
				verify(apart, "slots stay apart at the street edge")
				var distinct := {}
				for point in points:
					distinct[Vector2(snappedf(point.x, 0.1), snappedf(point.z, 0.1))] = true
				verify(distinct.size() == points.size(), "no two enemies share a slot at the street edge")
				for enemy in edge:
					enemy.queue_free()
				edge.clear()
				director.clear()
				actor.global_position = Vector3(0, 0, 0)
				actor.health.set_health(100.0)
				actor.health.invulnerability_left = 0.0
				phase = 7
				t = 0
		7:
			if t == 1:
				second = spawn(RANGED, Vector3(6, 0, 0))
				shooter_killed = false
			elif not shooter_killed and bolts() > 0:
				shooter_killed = true
				second.health.kill()
			elif t == 120:
				verify(shooter_killed, "the ranged enemy fired before it died")
				verify(actor.health.current_health < 100.0, "a bolt still hurts after its shooter dies")
				phase = 8
				t = 0
		8:
			if t == 1:
				# A bruiser answers a player who camps inside its reach with a
				# shove instead of another slam.
				actor.global_position = Vector3(0, 0, 0)
				actor.health.set_health(100.0)
				actor.health.invulnerability_left = 0.0
				camper = spawn(BRUISER, Vector3(1.0, 0, 0))
				saw_shove = false
			elif camper and is_instance_valid(camper):
				# A camper stays in reach: the condition is the player holding
				# position inside 1.5 units, so the test keeps them there.
				actor.global_position = camper.global_position + Vector3(-1.0, 0, 0)
				if camper.move_name() == &"shove":
					saw_shove = true
			# The slam's own cooldown has to run out before the shove can follow,
			# so the camper has to hold on a little past the 2 s trigger.
			if t == 320:
				verify(saw_shove, "a bruiser shoves a player who camps in its reach")
				verify(actor.health.current_health > 0.0, "the camper survives the shove")
				phase = 9
				t = 0
		9:
			if t == 10:
				preload("res://tests/finish_run.gd").finish(self, bool(missed))
	return false
