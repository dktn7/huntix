extends SceneTree

# Continuous traversal with spawns held for an unobstructed art review.
var tick := 0
var failures := 0
var pursuer: Enemy

func verify(ok: bool, what: String):
	print("PASS " if ok else "FAIL ",what)
	if not ok: failures += 1

func _initialize():
	change_scene_to_file("res://city_breach.tscn")

func _physics_process(_dt):
	if not current_scene: return false
	tick += 1
	var district = current_scene.get_node("District")
	var actor = current_scene.hunter
	var stage: Stage = current_scene.get_node("Stage")
	match tick:
		1:
			current_scene.get_node("HUD/Title").begin()
			stage.set_physics_process(false)
			current_scene.get_node("HUD/WaveBanner").hide()
			actor.position = Vector3(-12.4,0,12.5)
			actor.health.set_health(60)
			current_scene.follow_hunter(1.0)
		10:
			for side in [-1,1]:
				var start: Transform3D = actor.global_transform
				start.origin = Vector3(side*12.65,.05,9.3)
				verify(not actor.test_move(start,Vector3.FORWARD*6),"clear through passage %d" % side)
				start.origin.z = 3.3
				verify(not actor.test_move(start,Vector3.BACK*6),"return through passage %d" % side)
				for edge in [-1,1]:
					start.origin.x = side*12.65+edge*3.08
					verify(actor.test_move(start,Vector3.BACK*6),"solid pier %d/%d" % [side,edge])
		20:
			verify(district.arcades.fronts[-1].visible,"west clinic visible")
			Input.action_press("interact")
		22: Input.action_release("interact")
		54:
			verify(district.used.has(-1) and actor.health.current_health > 60,"clinic active")
			verify(district.arcades.indicators[-1].light_energy < 1,"spent clinic dims")
			Input.action_press("right")
		254: Input.action_release("right")
		284:
			verify(actor.position.x > 12 and actor.is_on_floor(),"walk across south plaza")
			verify(district.arcades.fronts[1].visible,"substation visible")
			Input.action_press("up")
		338:
			Input.action_release("up")
			verify(not district.arcades.fronts[1].visible,"cutaway clears fighter")
		365:
			verify(district.arcades.fronts[-1].visible,"other street remains visible")
			var arcades = district.arcades
			var other := Node3D.new()
			other.position = Vector3(-10,0,2)
			arcades.update_cutaways([actor,other])
			verify(not arcades.fronts[-1].visible,"second fighter clears west facade")
			other.position.z = 8.6
			arcades.update_cutaways([actor,other])
			verify(not arcades.fronts[-1].visible,"no flicker at doorway")
			other.position.z = 9.2
			arcades.update_cutaways([actor,other])
			verify(arcades.fronts[-1].visible,"restore when fighter clears doorway")
			other.free()
			actor.position = Vector3(-9.57,0,12)
			stage._queue.clear()
			stage.set_physics_process(true)
			stage._spawn({"kind":&"grunt","point":Vector3(-9.57,0,1)})
			pursuer = stage.enemies.back()
			pursuer.notice_range = 30
		555:
			verify(pursuer.position.z > 9.0,"grunt rounds clinic pier to pursue hunter")
			preload("res://tests/finish_run.gd").finish(self,failures>0)
	return false
