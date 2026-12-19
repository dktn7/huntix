extends SceneTree

# One frame of the Ruin Den exactly as the game frames it: no placed camera, no
# cleared wave, just the follow rig doing its job. Used to judge camera changes
# honestly, since the world stills place their own camera on purpose.
#   godot --path . --fixed-fps 60 --audio-driver Dummy --resolution 1280x720 --script tools/shot_ruin_gameplay.gd
# Writes docs/stage-01/ruin-gameplay.png.

const SETTLE := 90

var tick := 0
var city
var stage
var player


func _initialize():
	change_scene_to_file("res://ruin_den.tscn")


func _physics_process(_delta):
	if not current_scene:
		return false
	city = current_scene
	stage = city.get_node("Stage")
	player = city.get_node("Dabik")
	tick += 1
	var cards: Node = city.get_node_or_null("HUD/CardScreen")
	if cards != null and cards.get("active"):
		cards.set("active", false)
		cards.set("visible", false)
	paused = false
	if tick == 1:
		city.get_node("HUD/Title").begin()
		var enter := InputEventKey.new()
		enter.keycode = KEY_ENTER
		enter.physical_keycode = KEY_ENTER
		enter.pressed = true
		Input.parse_input_event(enter)
		Input.flush_buffered_events()
		return false
	# Walk him east a little so the shot is a moving frame, not the spawn pose.
	if tick > 20 and tick < 60:
		var step := InputEventKey.new()
		step.keycode = KEY_D
		step.physical_keycode = KEY_D
		step.pressed = true
		Input.parse_input_event(step)
		Input.flush_buffered_events()
	if tick >= SETTLE:
		var image: Image = city.get_viewport().get_texture().get_image()
		image.save_png("res://docs/stage-01/ruin-gameplay.png")
		print("SAVED ruin-gameplay")
		quit(0)
	return false
