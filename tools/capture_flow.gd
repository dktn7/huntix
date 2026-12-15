extends SceneTree

# Captures the pause panel and the downed overlay for a visual check.
# Run with a display: DISPLAY=:0 godot --path . --script tools/capture_flow.gd
var tick := 0

func _initialize():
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
	var actor = current_scene.get_node("Dabik")
	match tick:
		1:
			current_scene.get_node("HUD/Title").begin()
		10:
			game.set_paused(true)
		22: shot("hud-paused")
		24:
			game.set_paused(false)
			actor.get_node("Respawn").respawn_delay = 5.0
			actor.health.kill()
		36: shot("hud-downed")
		38: quit(0)
	return false
