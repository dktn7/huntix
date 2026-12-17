extends SceneTree

# Captures the HUD at full, damaged and empty health for a visual check.
# Run with a display: DISPLAY=:0 godot --path . --script tools/capture_health.gd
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
	var actor = current_scene.get_node("Dabik")
	match tick:
		1:
			current_scene.get_node("HUD/Title").begin()
		10: shot("hud-health-full")
		14: actor.health.damage(45.0)
		24: shot("hud-health-damaged")
		26:
			# The first hit's i-frames would swallow the second, so clear them.
			actor.health.invulnerability_left = 0.0
			actor.health.damage(43.0)
		30: shot("hud-health-low")
		34: actor.health.kill()
		40:
			shot("hud-health-empty")
			quit(0)
	return false
