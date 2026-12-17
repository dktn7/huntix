extends SceneTree

var failed := false
var ticks := 0
var clock: float

func _initialize():
	change_scene_to_file("res://city_breach.tscn")

func check(ok: bool, detail: String):
	print("PASS " if ok else "FAIL ", detail)
	failed = failed or not ok

func _physics_process(_dt):
	if not current_scene: return false
	ticks += 1
	var stage: Stage = current_scene.get_node("Stage")
	var fire = current_scene.get_node("District/Ruins/Firefront")
	match ticks:
		1:
			current_scene.get_node("HUD/Title").begin()
			stage.player.position = Vector3(-6.8,0,18)
		8:
			var flame = fire.foreground[1].mesh.material
			check(flame.get_shader_parameter("strength") < .2,"foreground clears the hunter")
			stage.player.position = Vector3.ZERO
		15:
			check(fire.foreground[1].mesh.material.get_shader_parameter("strength") > .9,"flames recover")
			stage.entrance.begin()
			clock = fire.clock
		22:
			check(fire.clock > clock,"fire moves during entrance")
			current_scene.get_node("GameState").set_paused(true)
			clock = fire.clock
		28:
			check(is_equal_approx(clock,fire.clock),"player pause freezes flames")
			current_scene.get_node("GameState").set_paused(false)
			stage.entrance.cancel()
		34:
			check(fire.clock > clock,"fire resumes")
			preload("res://tests/finish_run.gd").finish(self,failed)
	return false
