extends SceneTree

# Captures the enemy placeholder in the real stage for a visual check.
# Run with a display: DISPLAY=:0 godot --path . --script tools/capture_enemy.gd
var tick := 0
var enemy: Enemy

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
	match tick:
		1:
			current_scene.get_node("HUD/Title").begin()
		2:
			# Keep the wave spawner out of the shot.
			current_scene.get_node("Stage").stop()
		4:
			enemy = (load("res://brute.tscn") as PackedScene).instantiate() as Enemy
			current_scene.add_child(enemy)
			enemy.global_position = actor.global_position + Vector3(2.6, 0, 0)
			enemy.target = actor
			enemy.activate(true)
		20:
			print("player health ", actor.health.current_health)
			shot("enemy-placeholder")
		24: quit(0)
	return false
