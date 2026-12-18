extends SceneTree

var tick := 0
var failed := false
var target: Enemy
var hp := 0.
var wood: Node3D
var valve: Node3D

func _initialize():
	change_scene_to_file("res://city_breach.tscn")

func check(ok: bool, label: String):
	print("PASS " if ok else "FAIL ",label)
	failed = failed or not ok

func _physics_process(_dt):
	if not current_scene: return false
	tick += 1
	var s: Stage = current_scene.get_node("Stage")
	var p = s.player
	var fx = current_scene.get_node("Crossings/Damage")
	match tick:
		1:
			current_scene.get_node("HUD/Title").begin()
			s._queue.clear()
			s._set_block(1)
			s.wave = 2
			s.changed.emit()
			current_scene.get_node("HUD/WaveBanner").hide()
			wood = fx.pieces[2]
			p.position = Vector3(wood.position.x-1.68,0,-3.38)
			current_scene.follow_hunter(1)
		10:
			p.direction = Vector3.LEFT
			p.attack.heavy()
			check(wood.visible,"swing away misses")
			p.attack.clear_cooldown()
		36:
			p.direction = Vector3(1,0,-1).normalized()
			p.attack.heavy()
			check(not wood.visible,"diagonal heavy breaks wood")
		51: Input.action_press("down")
		64: Input.action_press("blink")
		69: Input.action_release("blink")
		78:
			Input.action_release("down")
			check(p.position.z > 1.5,"dodge clears debris")
		95:
			s._set_block(2)
			s.wave = 3
			s.changed.emit()
			valve = fx.pieces[8]
			p.position = Vector3(valve.position.x,0,-2.4)
			p.direction = Vector3.FORWARD
			current_scene.follow_hunter(1)
			s._spawn({"kind":&"grunt","point":Vector3(p.position.x+2.4,.2,-2.5)})
			target = s.enemies[0]
			target.set_physics_process(false)
			hp = target.health.current_health
		119:
			p.attack.light()
			check(valve.visible,"light swing leaves valve intact")
		146:
			p.attack.heavy()
			check(not valve.visible and is_equal_approx(hp-target.health.current_health,fx.STEAM_DAMAGE),"steam hits nearby enemy once")
			p.attack.clear_cooldown()
			p.attack.heavy()
			check(is_equal_approx(hp-target.health.current_health,fx.STEAM_DAMAGE),"spent valve cannot repeat")
		198:
			s._clear_enemies()
			s._set_block(3)
			p.position = Vector3(102,0,8)
			s._spawn_boss()
			s.boss.position = Vector3(113,0,3)
			s.boss.direction = (p.position-s.boss.position).normalized()
			current_scene.follow_hunter(1)
		224:
			s.boss._start_charge(16,.68,1,0,.6)
		275:
			check(fx.debris.get_children().any(func(item): return item is MeshInstance3D and item.mesh is PlaneMesh),"charge leaves a scorch")
		307:
			s.stop()
			s.start()
			check(wood.visible and valve.visible,"new run restores fixtures")
		309:
			check(fx.debris.get_child_count()==0,"new run clears debris")
			preload("res://tests/finish_run.gd").finish(self,failed)
	return false
