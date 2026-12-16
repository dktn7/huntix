extends SceneTree

# Captures the mana bar, XP plate, level-up flash, Shadow Step and Shadow Clone
# for a visual check.
# Run with a display: DISPLAY=:0 godot --path . --script tools/capture_magic.gd
var tick := 0

func _initialize():
	SaveData.path = "user://save_capture.cfg"
	change_scene_to_file("res://city_breach.tscn")

func shot(name: String):
	var image := current_scene.get_viewport().get_texture().get_image()
	image.save_png("res://docs/stage-01/%s.png" % name)
	print("SAVED ", name, " ", image.get_size())

func hold_enemies():
	var stage = current_scene.get_node("Stage")
	for i in stage.enemies.size():
		var enemy = stage.enemies[i]
		enemy.set_physics_process(false)
		if i == 0:
			enemy.global_position = Vector3(0.0, 0.2, 0.0)
		else:
			enemy.global_position = Vector3(-14.0 if i % 2 == 0 else 14.0, 0.2, 3.5 if i % 3 == 0 else -3.5)

func _process(_delta):
	if not current_scene:
		return false
	tick += 1
	var actor = current_scene.get_node("Dabik")
	var stage = current_scene.get_node("Stage")
	var magic = actor.get_node("Magic")
	var levels = stage.get_node("Levels")
	match tick:
		1:
			current_scene.get_node("HUD/Title").begin()
			stage.max_deaths = 999
			stage.spawn_gap = 0.05
			stage.wave_gap = 0.1
		3:
			hold_enemies()
		8:
			hold_enemies()
			actor.global_position = Vector3(-3.0, 0.0, 0.0)
			actor.direction = Vector3.RIGHT
			actor.velocity = Vector3.ZERO
		14:
			shot("magic-hud")
		16:
			magic.cast(Magic.STEP)
		20:
			shot("magic-step")
		24:
			levels.add_xp(60)
		36:
			shot("magic-levelup")
		45:
			levels.add_xp(100)
		180:
			hold_enemies()
			actor.global_position = Vector3(2.5, 0.0, 1.5)
			actor.direction = Vector3.LEFT
			actor.velocity = Vector3.ZERO
			magic.cast(Magic.CLONE)
		186:
			shot("magic-clone")
		192:
			quit(0)
	if tick < 180:
		hold_enemies()
	return false
