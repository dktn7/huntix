extends SceneTree

# Photographs the Ruin Den's history rather than its fights: the working utility
# run, the seal they poured and gave up on, the years of seepage after it, the
# second set of prints, and the two places the city above still leaks through.
#   godot --path . --fixed-fps 60 --audio-driver Dummy --resolution 1280x720 --script tools/capture_ruin_world.gd
# Writes docs/stage-01/ruin-world-<n>.png.

const SHOTS := [
	{"name": "run", "x": 8.0, "z": -2.6, "look": [7.0, 2.0, -9.6], "cam": [7.0, 7.6, 12.0]},
	{"name": "seal", "x": 25.0, "z": -2.4, "look": [27.4, 2.2, -4.0], "cam": [21.0, 7.0, 13.0]},
	{"name": "after", "x": 58.0, "z": -2.0, "look": [56.0, 1.4, -8.0], "cam": [56.0, 7.4, 10.0]},
	{"name": "rescue", "x": -5.0, "z": 2.6, "look": [-5.0, 0.2, 3.6], "cam": [-5.0, 6.4, 13.0]},
	{"name": "city", "x": 63.0, "z": -1.6, "look": [64.0, 5.6, -8.4], "cam": [61.0, 6.6, 9.0]},
	{"name": "drain", "x": 85.0, "z": -2.2, "look": [86.0, 0.1, -6.0], "cam": [86.0, 5.4, 6.0]},
]
const SETTLE := 30

var tick := 0
var index := 0
var started := -1
var look_at_point := Vector3.ZERO
var city
var stage
var player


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
	player = city.get_node("Dabik")
	tick += 1
	# A level-up card pauses the tree and covers the shot; keep it off every frame.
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
	if started < 0:
		_setup(SHOTS[index])
		city.camera.look_at(look_at_point, Vector3.UP)
		started = tick
		return false
	if tick - started >= SETTLE:
		var image: Image = city.get_viewport().get_texture().get_image()
		var shot := "ruin-world-%d" % index
		image.save_png("res://docs/stage-01/%s.png" % shot)
		print("SAVED ", shot, " ", SHOTS[index].name)
		index += 1
		started = -1
	return false


func _setup(shot: Dictionary) -> void:
	var cards: Node = city.get_node_or_null("HUD/CardScreen")
	if cards != null and cards.get("active"):
		cards.set("active", false)
		cards.set("visible", false)
	paused = false
	for enemy in stage.enemies.duplicate():
		if is_instance_valid(enemy) and enemy.health != null and not enemy.health.is_dead:
			enemy.health.damage(9999.0, player)
	# Dabik clamps to block_x +/- LIMIT, so the arena has to be the one the shot is
	# taken in or he is pulled back out of frame.
	var block_index := clampi(int(float(shot.x) / Stage.BLOCK), 0, 3)
	stage._set_block(block_index)
	var health: Node = player.get_node_or_null("Health")
	if health != null:
		health.reset()
	player.reset_state()
	player.global_position = Vector3(float(shot.x), 0.05, float(shot.z))
	player.velocity = Vector3.ZERO
	# A documented shot, not a gameplay one: the camera is placed to frame the
	# thing being described, so the follow camera is taken off it for the frame.
	city.hold_camera = true
	var cam_points: Array = shot.cam
	var look_point: Array = shot.look
	city.camera.position = Vector3(float(cam_points[0]), float(cam_points[1]), float(cam_points[2]))
	look_at_point = Vector3(float(look_point[0]), float(look_point[1]), float(look_point[2]))
	city.camera.look_at(look_at_point, Vector3.UP)
