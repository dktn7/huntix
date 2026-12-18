extends SceneTree

# Photographs the Ruin Den on screen rather than describing it: the shaft mouth
# with the work order and the boots that only go in, the first chamber mid-fight,
# the drill and the thermos in the chambers beyond, and the chamber that turns out
# to be the boss with its walls up.
#   godot --path . --fixed-fps 60 --audio-driver Dummy --resolution 1280x720 --script tools/capture_ruin_den.gd
# Writes docs/stage-01/ruin-den-<n>.png.
#
# The arena is moved the way a cleared wave moves it, through `Stage._set_block`,
# so each frame is a real chamber and not a teleport the clamp undoes.

const SHOTS := [
	{"block": 0, "x": -6.0, "fight": false, "seal": false, "settle": 26},
	{"block": 0, "x": 13.0, "fight": true, "seal": false, "settle": 30},
	{"block": 1, "x": 44.0, "fight": false, "seal": false, "settle": 26},
	{"block": 2, "x": 86.0, "fight": false, "seal": false, "settle": 26},
	{"block": 3, "x": 104.0, "fight": false, "seal": true, "settle": 110},
	{"block": 3, "x": 104.0, "fight": false, "seal": false, "settle": 168, "reveal": true},
	{"block": 3, "x": 104.0, "fight": false, "seal": false, "settle": 330, "duel": true},
]

var tick := 0
var index := 0
var started := -1
var stage
var city
var player
var crossings
var duel_placed := false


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
	crossings = city.get_node_or_null("RuinedCrossings")
	player = city.get_node("Dabik")
	tick += 1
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
		started = tick
		return false
	# The fight shot needs the hunter beside him, and he spawns a beat into it.
	if bool(SHOTS[index].get("duel", false)) and not duel_placed and stage.boss != null:
		duel_placed = true
		player.global_position = stage.boss.global_position + Vector3(-3.2, 0.05, 0.0)
		player.velocity = Vector3.ZERO
	if tick - started >= int(SHOTS[index].settle):
		var image: Image = city.get_viewport().get_texture().get_image()
		var shot := "ruin-den-%d" % index
		image.save_png("res://docs/stage-01/%s.png" % shot)
		print("SAVED ", shot)
		index += 1
		started = -1
	return false


func _setup(shot: Dictionary) -> void:
	var cards: Node = city.get_node_or_null("HUD/CardScreen")
	if cards != null and cards.get("active"):
		cards.set("active", false)
		cards.set("visible", false)
	paused = false
	stage._set_block(int(shot.block))
	if not bool(shot.fight):
		for enemy in stage.enemies.duplicate():
			if is_instance_valid(enemy) and enemy.health != null and not enemy.health.is_dead:
				enemy.health.damage(9999.0, player)
	if bool(shot.seal):
		crossings._seal_arena(null)
	if bool(shot.get("reveal", false)):
		# The stage's own boss path: the reveal runs, the wall opens, he stands up.
		stage.route_open = false
		stage._waiting_for_boss = true
		stage._boss_timer = 0.05
	var health: Node = player.get_node_or_null("Health")
	if health != null:
		health.reset()
	player.reset_state()
	player.global_position = Vector3(float(shot.x), 0.05, 0.0)
	player.velocity = Vector3.ZERO
