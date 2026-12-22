extends SceneTree

# A normal-speed walkthrough of a zone, recorded as numbered frames so it can be
# encoded afterwards. The repo requires a rendered walkthrough for every zone
# build, and a still cannot show whether the place reads while it moves.
#
#   godot --path . --fixed-fps 60 --audio-driver Dummy --resolution 1280x720 \
#     --script tools/walk_zone.gd -- --scene=res://shadow_core.tscn --out=C:/tmp/walk --seconds=12
#
# Then: ffmpeg -framerate 30 -i C:/tmp/walk/frame_%04d.png -c:v libx264 -pix_fmt yuv420p out.mp4

const SETTLE := 60

var tick := 0
var scene_path := "res://city_breach.tscn"
var out_dir := "user://walk"
var seconds := 12.0
var city
var hunter
var frames := 0
var captured := 0


func _initialize():
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--scene="):
			scene_path = arg.trim_prefix("--scene=")
		elif arg.begins_with("--out="):
			out_dir = arg.trim_prefix("--out=")
		elif arg.begins_with("--seconds="):
			seconds = float(arg.trim_prefix("--seconds="))
	DirAccess.make_dir_recursive_absolute(out_dir)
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
		hunter = city.get_node_or_null("Dabik")
	if tick < SETTLE:
		return false
	# Walk the lane at normal speed, with a jump and a blink now and then so the
	# recording shows contact, landing and the camera following rather than a
	# straight glide.
	Input.action_press("right")
	if hunter != null:
		var phase := (tick - SETTLE) % 150
		if phase == 40 or phase == 110:
			Input.action_press("jump")
		elif phase == 42 or phase == 112:
			Input.action_release("jump")
		if phase == 70:
			Input.action_press("blink")
		elif phase == 72:
			Input.action_release("blink")
	# Every second frame: 30 fps out of a 60 fps simulation.
	if tick % 2 == 0:
		var image := root.get_texture().get_image()
		if image != null:
			image.save_png(out_dir.path_join("frame_%04d.png" % captured))
			captured += 1
	if float(tick - SETTLE) / 60.0 >= seconds:
		Input.action_release("right")
		print("WALKED %s frames=%d" % [scene_path, captured])
		quit(0)
	return false
