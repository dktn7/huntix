extends SceneTree

# Captures the stage HUD: a wave in progress and the clear panel.
# Run with a display: DISPLAY=:0 godot --path . --script tools/capture_stage.gd
var tick := 0
var stage: Stage
var actor

func _initialize():
	change_scene_to_file("res://city_breach.tscn")

func shot(name: String):
	var image := current_scene.get_viewport().get_texture().get_image()
	image.save_png("res://docs/stage-01/%s.png" % name)
	print("SAVED ", name, " ", image.get_size())

func _physics_process(_delta):
	if not current_scene:
		return false
	actor = current_scene.get_node("Dabik")
	stage = current_scene.get_node("Stage")
	tick += 1
	match tick:
		1:
			current_scene.get_node("HUD/Title").begin()
		2:
			# Fast waves for the capture only.
			stage.spawn_gap = 0.05
			stage.wave_gap = 0.1
			stage.max_deaths = 99
		60:
			# Bring the two wave enemies into view.
			var spots := [actor.global_position + Vector3(2.4, 0, 0.4), actor.global_position + Vector3(-2.4, 0, -0.8)]
			for i in stage.enemies.size():
				var enemy: Enemy = stage.enemies[i]
				enemy.global_position = spots[i % spots.size()]
		86:
			print("swing ", actor.attack.light())
		90:
			shot("stage-wave")
		94:
			for enemy in stage.enemies.duplicate():
				enemy.health.kill()
		160:
			for enemy in stage.enemies.duplicate():
				enemy.health.kill()
		230:
			for enemy in stage.enemies.duplicate():
				enemy.health.kill()
		250:
			print("state ", stage.state, " kills ", stage.kills)
			shot("stage-clear")
		260:
			quit(0)
	return false
