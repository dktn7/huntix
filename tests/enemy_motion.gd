extends SceneTree

# Deterministic review of the actual timers. Leave damage and projectiles on.
# Also runs as a movie with --fixed-fps 30 --write-movie /tmp/review.avi.
var tick := 0
var stage: Stage
var actor
var missed := 0
var hits := 0
var foe: Enemy
var boss: Boss
var contacts := {"grunt":2, "ranged":0, "bruiser":4}
var base_y := 0.0

func _initialize():
	change_scene_to_file("res://city_breach.tscn")

func check(ok: bool, label: String):
	if not ok:
		missed += 1
		printerr("FAIL ",tick," ",label)

func contact(_point):
	var sprite := foe.body as AnimatedSprite3D
	check(sprite.animation == &"attack" and sprite.frame == contacts[foe.kind], "release "+foe.kind)
	check(sprite.flip_h == (foe.position.x > actor.position.x), "release facing")
	print("Contact ",foe.kind," ",sprite.animation," ",sprite.frame," at ",tick)
	hits += 1

func spawn(kind: StringName, x: float):
	stage._spawn({"kind":kind,"point":actor.global_position+Vector3(x,0,0)})
	foe = stage.enemies.back()
	foe.xp_reward = 0 # Keep the card picker out of the review.
	base_y = foe.body.position.y
	foe.attacked.connect(contact)
	foe._begin_telegraph()

func _physics_process(_delta):
	if not current_scene: return false
	tick += 1
	match tick:
		1:
			current_scene.get_node("HUD/Title").begin()
			stage = current_scene.get_node("Stage")
			stage.stop()
			current_scene.get_node("HUD/WaveBanner").visible = false
			actor = current_scene.get_node("Dabik")
			actor.get_node("Health").max_health = 9999
			actor.get_node("Health").current_health = 9999
		10: spawn(&"grunt",1.45)
		55,161,295:
			check(foe.body.animation == &"recover" or foe.state != Enemy.State.RECOVER,"settle")
			foe.health.damage(10000,actor,Vector3.ZERO)
			check(stage.enemies.is_empty(),"immediate removal")
			check(stage.get_children().any(func(n): return n is AnimatedSprite3D and n.animation==&"dead"),"death art")
		94: spawn(&"ranged",-5.0)
		202: spawn(&"bruiser",1.6)
		334:
			check(not stage.get_children().any(func(n): return n is AnimatedSprite3D),"death cleaned up")
			boss = load("res://vrael.tscn").instantiate()
			current_scene.add_child(boss)
			boss.target = actor
			boss.global_position = actor.global_position+Vector3(1.9,0,0)
			boss._attack_index = 1
			boss._begin_attack()
		375:
			check(boss.body.flip_h and boss.body.animation == &"attack","swipe contact")
		402:
			check(hits == 3,"one release per enemy")
			print("Enemy motion failures ",missed)
			preload("res://tests/finish_run.gd").finish(self, bool(missed))
	if is_instance_valid(foe) and foe.state==Enemy.State.TELEGRAPH:
		check(is_equal_approx(foe.body.position.y,base_y*foe.body.scale.y),"foot pivot")
	return false
