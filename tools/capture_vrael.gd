extends SceneTree

# Plays VRAEL's redrawn rows in the real stage and photographs them, for a check
# that does not depend on the courtyard wave flow:
#   godot --path . --audio-driver Dummy --resolution 1280x720 --script tools/capture_vrael.gd
# The body node is an AnimatedSprite3D, so a row is shown by playing it by name.

const ROWS := ["charge_windup", "charge_active", "recover", "hurt", "dead", "pool_spawn"]
const HOLD := [14, 10, 12, 10, 26, 22]

var tick := 0
var actor
var boss: Node3D
var row := 0
var row_start := 0

func _initialize():
	change_scene_to_file("res://city_breach.tscn")

func shot(name: String):
	var image := current_scene.get_viewport().get_texture().get_image()
	image.save_png("res://docs/stage-01/%s.png" % name)
	print("SAVED ", name)

func _physics_process(_delta):
	if not current_scene:
		return false
	tick += 1
	actor = current_scene.get_node("Dabik")
	match tick:
		1:
			current_scene.get_node("HUD/Title").begin()
		2:
			current_scene.get_node("Stage").stop()
			current_scene.get_node("HUD/WaveBanner").visible = false
		4:
			boss = (load("res://vrael.tscn") as PackedScene).instantiate()
			current_scene.add_child(boss)
			boss.global_position = actor.global_position + Vector3(2.4, 0, 0.2)
			boss.set("target", actor)
			# The state machine repaints its own row every frame, so the body is
			# held still and the rows are played by hand.
			boss.set_physics_process(false)
			row_start = tick
	if boss == null:
		return false
	var body := boss.get_node_or_null("Body") as AnimatedSprite3D
	if body == null or row >= ROWS.size():
		return false
	if tick - row_start == 1:
		body.play(ROWS[row])
	if tick - row_start == HOLD[row]:
		shot("vrael-%s" % ROWS[row])
		row += 1
		row_start = tick
		if row >= ROWS.size():
			quit(0)
	return false
