extends SceneTree

# The world beats as a player actually meets them: the zone's own follow camera,
# nothing placed. The `ruin-world-*` stills frame each beat with a camera put where
# the subject is; these are the same beats from where the game stands, which is the
# only honest way to judge spacing, scale and light.
#   godot --path . --fixed-fps 60 --audio-driver Dummy --resolution 1280x720 --script tools/shot_ruin_beats.gd
# Writes docs/stage-01/ruin-beat-<n>.png.

const BEATS := [
	{"name": "portal", "x": -12.0},
	{"name": "run", "x": 6.0},
	{"name": "seal", "x": 25.5},
	{"name": "gap", "x": 28.5},
	{"name": "after", "x": 56.0},
	{"name": "rescue", "x": -4.0},
	{"name": "city", "x": 64.0},
	{"name": "drain", "x": 86.0},
]
const SETTLE := 40

var tick := 0
var index := 0
var started := -1
var city
var stage
var player


func _initialize():
	change_scene_to_file("res://ruin_den.tscn")


func _physics_process(_delta):
	if not current_scene:
		return false
	if index >= BEATS.size():
		quit(0)
		return true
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
	if started < 0:
		_setup(BEATS[index])
		started = tick
		return false
	for enemy in stage.enemies.duplicate():
		if is_instance_valid(enemy) and enemy.health != null and not enemy.health.is_dead:
			enemy.health.damage(9999.0, player)
	if tick - started >= SETTLE:
		var image: Image = city.get_viewport().get_texture().get_image()
		var shot := "ruin-beat-%d" % index
		image.save_png("res://docs/stage-01/%s.png" % shot)
		print("SAVED ", shot, " ", BEATS[index].name)
		index += 1
		started = -1
	return false


func _setup(beat: Dictionary) -> void:
	var block_index := clampi(roundi(float(beat.x) / Stage.BLOCK), 0, 3)
	stage._set_block(block_index)
	var health: Node = player.get_node_or_null("Health")
	if health != null:
		health.reset()
	player.reset_state()
	# Standing where the beat is, not posed: the camera does the rest on its own.
	player.global_position = Vector3(float(beat.x), 0.05, 0.0)
	player.velocity = Vector3.ZERO
	city.hold_camera = false
