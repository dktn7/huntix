extends SceneTree

# Captures the husk in the real stage for a visual check: how it stands beside
# the grunt, its burst, and the patch it leaves where it falls. Run with a
# display:
#   godot --path . --audio-driver Dummy --resolution 1280x720 --script tools/capture_husk.gd

const WINDUP_HOLD := 12

var tick := 0
var actor
var grunt: Enemy
var husk: Enemy
var windup_at := -1

func _initialize():
	change_scene_to_file("res://city_breach.tscn")

func shot(name: String):
	var image := current_scene.get_viewport().get_texture().get_image()
	image.save_png("res://docs/stage-01/%s.png" % name)
	print("SAVED ", name, " ", image.get_size())

func place(path: String, offset: Vector3) -> Enemy:
	var enemy := (load(path) as PackedScene).instantiate() as Enemy
	current_scene.add_child(enemy)
	enemy.global_position = actor.global_position + offset
	enemy.target = actor
	enemy.activate(true)
	return enemy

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
			grunt = place("res://grunt.tscn", Vector3(-2.6, 0, 0))
			husk = place("res://husk.tscn", Vector3(2.6, 0, 0))
		10:
			shot("husk-roster")
		16:
			# Clear the comparison so the burst is the only thing in the frame.
			grunt.queue_free()
			husk.global_position = actor.global_position + Vector3(1.6, 0, 0)
	if husk == null:
		return false
	if windup_at < 0 and husk.state == Enemy.State.TELEGRAPH and husk.move_name() == &"burst":
		windup_at = tick
	if windup_at > 0 and tick - windup_at == WINDUP_HOLD:
		shot("husk-windup")
	if windup_at > 0 and husk.state == Enemy.State.RECOVER:
		shot("husk-burst")
		husk.health.kill()
		shot("husk-patch")
		print("husk dead: ", not husk.alive)
		quit(0)
	return false
