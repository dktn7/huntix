extends SceneTree

var tick := 0
var failed := false
var hits := 0
var other: Node
var foe: Enemy
var crate: StaticBody3D
var hp := 0.0

func _initialize():
	change_scene_to_file("res://city_breach.tscn")

func check(ok: bool, label: String):
	print("PASS " if ok else "FAIL ",label)
	failed = failed or not ok

func record(body: Node, _normal: Vector3, _speed: float):
	hits += 1
	other = body

func _physics_process(_dt):
	if not current_scene: return false
	var stage: Stage = current_scene.get_node("Stage")
	var p = stage.player
	tick += 1
	match tick:
		1:
			current_scene.get_node("HUD/Title").begin()
			stage._queue.clear()
			stage.set_physics_process(false)
			current_scene.get_node("HUD/WaveBanner").hide()
			p.contact.bumped.connect(record)
			p.position = Vector3(-9,0,12)
			hp = p.health.current_health
			current_scene.follow_hunter(1)
			Input.action_press("left")
		42:
			check(hits == 1 and other is StaticBody3D and p.position.x >= -13.01,"clinic stops a run once")
			check(p.contact.flash.visible and p.sprite.position != p.contact.resting,"brief contact and recoil")
		61:
			check(hits == 1 and not p.contact.flash.visible and p.sprite.position == p.contact.resting,"no buzz against wall")
			Input.action_press("up")
		79:
			check(p.position.z < 11,"diagonal slides around terminal")
			Input.action_release("left")
			Input.action_release("up")
			p.position = Vector3(0,0,17)
			p.velocity = Vector3.ZERO
			Input.action_press("right")
		99:
			check(p.position.x < 1.4 and hits == 2,"Metro railing blocks side entry")
			Input.action_release("right")
			p.position = Vector3(-4,0,0)
			p.velocity = Vector3.ZERO
			stage._spawn({"kind":&"grunt","point":Vector3(1,0,0)})
			foe = stage.enemies.back()
			foe.set_physics_process(false)
			current_scene.follow_hunter(1)
		103: Input.action_press("right")
		151:
			check(other == foe and hits == 3 and p.position.x < .31,"enemy blocks and reacts once")
			check(p.health.current_health == hp and foe.health.current_health == foe.health.max_health,"no contact damage")
			Input.action_release("right")
			stage._clear_enemies()
			stage._set_block(1)
			stage.wave = 2
			stage.changed.emit()
			crate = current_scene.get_node("Crossings/Damage").pieces[2]
			p.position = Vector3(crate.position.x,0,1)
			p.velocity = Vector3.ZERO
			current_scene.follow_hunter(1)
			Input.action_press("up")
		169: Input.action_press("blink")
		171: Input.action_release("blink")
		196:
			check(other == crate and hits == 4 and p.position.z > -3.6,"blink hits cargo")
			p.direction = Vector3.BACK
			p.attack.heavy()
			check(crate.visible,"swing away at close range misses")
			p.attack.clear_cooldown()
		211:
			p.direction = Vector3.FORWARD
			p.attack.heavy()
			check(not crate.visible and crate.collision_layer == 0,"broken crate stops blocking")
		232:
			Input.action_release("up")
			check(p.position.z < -4,"walk into cleared footprint")
			stage.stop()
			stage.start()
			check(crate.visible and crate.collision_layer == 1,"restart restores solid cargo")
			stage._queue.clear()
			stage.set_physics_process(false)
			p.position = Vector3(11,0,0)
			p.velocity = Vector3.ZERO
			hits = 0
			Input.action_press("right")
		280:
			check(hits == 1 and other == null and is_equal_approx(p.position.x,15.5),"closed gate gives one boundary cue")
			stage.route_open = true
			p.exit_open = true
			stage.changed.emit()
		304:
			Input.action_release("right")
			check(hits == 1 and p.position.x > 17,"open gate permits travel")
			preload("res://tests/finish_run.gd").finish(self,failed)
	return false
