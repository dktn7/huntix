extends SceneTree

# One frame of any zone, framed by that zone's own camera: the same idea as
# shot_ruin_gameplay, generalised, so zones can be compared honestly instead of
# from placed stills.
#   godot --path . --fixed-fps 60 --audio-driver Dummy --resolution 1280x720 --script tools/shot_zone.gd -- --scene=res://city_breach.tscn --out=city-gameplay.png

const SETTLE := 90

var tick := 0
var city
var scene_path := "res://city_breach.tscn"
var out_name := "city-gameplay.png"


func _initialize():
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--scene="):
			scene_path = arg.trim_prefix("--scene=")
		elif arg.begins_with("--out="):
			out_name = arg.trim_prefix("--out=")
	change_scene_to_file(scene_path)


func _physics_process(_delta):
	if not current_scene:
		return false
	city = current_scene
	tick += 1
	var cards: Node = city.get_node_or_null("HUD/CardScreen")
	if cards != null and cards.get("active"):
		cards.set("active", false)
		cards.set("visible", false)
	paused = false
	if tick == 1:
		var title: Node = city.get_node_or_null("HUD/Title")
		if title != null and title.has_method("begin"):
			title.begin()
		var enter := InputEventKey.new()
		enter.keycode = KEY_ENTER
		enter.physical_keycode = KEY_ENTER
		enter.pressed = true
		Input.parse_input_event(enter)
		Input.flush_buffered_events()
		return false
	if tick > 20 and tick < 70:
		var step := InputEventKey.new()
		step.keycode = KEY_D
		step.physical_keycode = KEY_D
		step.pressed = true
		Input.parse_input_event(step)
		Input.flush_buffered_events()
	if tick >= SETTLE:
		var image: Image = city.get_viewport().get_texture().get_image()
		image.save_png("res://docs/stage-01/%s" % out_name)
		print("SAVED ", out_name)
		quit(0)
	return false
