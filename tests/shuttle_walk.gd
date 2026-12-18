extends SceneTree

# Isolate the transfer lane for the silent art review.
var tick := 0

func _initialize():
	change_scene_to_file("res://city_breach.tscn")

func _physics_process(_dt):
	if not current_scene: return false
	tick += 1
	var actor = current_scene.hunter
	match tick:
		1:
			current_scene.get_node("HUD/Title").begin()
			current_scene.get_node("Stage").set_physics_process(false)
			current_scene.get_node("HUD/WaveBanner").hide()
			actor.position = Vector3(-11,0,18)
			current_scene.follow_hunter(1)
		48: Input.action_press("right")
		220: Input.action_release("right")
		262:
			var reached: bool = actor.position.x > 8 and actor.is_on_floor()
			print("PASS shuttle crossing" if reached else "FAIL shuttle crossing")
			preload("res://tests/finish_run.gd").finish(self,not reached)
	return false
