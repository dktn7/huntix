extends SceneTree

# Captures the pause menu with the Abandon Run row and its confirm for a visual check.
# Run with a display: DISPLAY=:0 godot --path . --script tools/capture_pause.gd
var tick := 0

func _initialize():
	SaveData.path = "user://save_capture.cfg"
	change_scene_to_file("res://city_breach.tscn")

func shot(name: String):
	var image := current_scene.get_viewport().get_texture().get_image()
	image.save_png("res://docs/stage-01/%s.png" % name)
	print("SAVED ", name, " ", image.get_size())

func _process(_delta):
	if not current_scene:
		return false
	tick += 1
	var game = current_scene.get_node("GameState")
	var stage = current_scene.get_node("Stage")
	var menu = current_scene.get_node("HUD/PauseMenu")
	match tick:
		1:
			current_scene.get_node("HUD/Title").begin()
			stage.stop()
		4:
			game.set_paused(true)
		10:
			menu.selected = 4
			menu.queue_redraw()
		14:
			shot("pause-abandon-row")
			menu.selected = 4
			menu._activate()
		24:
			shot("pause-abandon-confirm")
		28:
			quit(0)
	return false
