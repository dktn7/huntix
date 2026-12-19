extends SceneTree

# Three frames of ZARTH's reveal and the fight that follows, taken from the game's
# own camera: the reveal pushes in on the wall, the duel frame then has to hold the
# hunter and the boss together. Written to judge the perspective rig where it
# matters, since a placed camera cannot show a shot the rig drives.
#   godot --path . --fixed-fps 60 --audio-driver Dummy --resolution 1280x720 --script tools/shot_ruin_boss.gd

const SHOTS := [50, 170, 280]

var tick := 0
var index := 0
var city
var stage


func _initialize():
	change_scene_to_file("res://ruin_den.tscn")


func _physics_process(_delta):
	if not current_scene:
		return false
	if index >= SHOTS.size():
		quit(0)
		return true
	city = current_scene
	stage = city.get_node("Stage")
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
	if tick == 6:
		stage._spawn_boss()
		return false
	if tick >= SHOTS[index]:
		var image: Image = city.get_viewport().get_texture().get_image()
		var shot := "ruin-boss-%d" % index
		image.save_png("res://docs/stage-01/%s.png" % shot)
		print("SAVED ", shot)
		index += 1
	return false
