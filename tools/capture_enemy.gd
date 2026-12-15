extends SceneTree

# Captures the enemy placeholder in the real stage for a visual check.
# Run with a display: DISPLAY=:0 godot --path . --script tools/capture_enemy.gd
var tick := 0

func _initialize():
	change_scene_to_file("res://city_breach.tscn")

func shot(name: String):
	var image := current_scene.get_viewport().get_texture().get_image()
	image.save_png("res://docs/stage-01/%s.png" % name)
	print("SAVED ", name, " ", image.get_size())

func _physics_process(_delta):
	if not current_scene:
		return false
	tick += 1
	var actor = current_scene.get_node("Dabik")
	var enemy = current_scene.get_node("Brute")
	match tick:
		4:
			enemy.activate(true)
			enemy.global_position = actor.global_position + Vector3(2.6, 0, 0)
		20:
			print("player health ", actor.health.current_health)
			shot("enemy-placeholder")
		24: quit(0)
	return false
