extends SceneTree

# Captures the level 2 and level 3 card screens for a visual check.
# Run with a display: DISPLAY=:0 godot --path . --script tools/capture_cards.gd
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
	for enemy in stage.enemies:
		enemy.set_physics_process(false)

func _process(_delta):
	if not current_scene:
		return false
	tick += 1
	var stage = current_scene.get_node("Stage")
	var levels = stage.get_node("Levels")
	var cards = stage.get_node("Cards")
	var screen = current_scene.get_node("HUD/CardScreen")
	match tick:
		1:
			current_scene.get_node("HUD/Title").begin()
			stage.max_deaths = 999
			stage.spawn_gap = 0.05
			stage.wave_gap = 0.1
		3:
			hold_enemies()
		6:
			hold_enemies()
		10:
			hold_enemies()
			levels.add_xp(60)
			screen.selected = 1
			screen.queue_redraw()
		30:
			shot("cards-level2")
		34:
			cards.pick(2)
		38:
			levels.add_xp(100)
			screen.selected = 1
			screen.queue_redraw()
		58:
			shot("cards-level3")
		62:
			quit(0)
	if tick < 58 and tick % 5 == 0:
		hold_enemies()
	return false
