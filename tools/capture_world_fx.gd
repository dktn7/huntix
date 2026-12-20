extends SceneTree

# Photographs the effects that carry a fight, so they can be judged on the street
# rather than described: a ground hazard with debris lying in it, a ranged bolt
# with its trail in flight, and the ring a Shadow Step leaves:
#   godot --path . --audio-driver Dummy --resolution 1280x720 --script tools/capture_world_fx.gd
# Writes docs/stage-01/world-effects.png.

const ROW := [
	[Elements.FLAME, -4.4],
	[Elements.SHADOW, -1.5],
	[Elements.VOID, 1.5],
	[Elements.LIGHTNING, 4.4],
]

var tick := 0
var actor
var stage: Stage
var bolt: Bolt


func _initialize():
	change_scene_to_file("res://city_breach.tscn")


func _physics_process(_delta):
	if not current_scene:
		return false
	actor = current_scene.get_node("Dabik")
	stage = current_scene.get_node("Stage")
	tick += 1
	if tick == 1:
		current_scene.get_node("HUD/Title").begin()
	elif tick == 2:
		var enter := InputEventKey.new()
		enter.keycode = KEY_ENTER
		enter.physical_keycode = KEY_ENTER
		enter.pressed = true
		Input.parse_input_event(enter)
		Input.flush_buffered_events()
	elif tick == 6:
		var here: Vector3 = actor.global_position
		for entry in ROW:
			stage.open_zone(entry[0], Vector3(here.x + entry[1], 0.0, here.z + 2.6), actor)
		# A bolt crossing the road in the element of the zone it was thrown in.
		stage.zone = 4
		# A shot in the near lane, where the camera reads it largest.
		bolt = (load("res://bolt.tscn") as PackedScene).instantiate() as Bolt
		bolt.element = stage.zone_element()
		current_scene.add_child(bolt)
		bolt.global_position = Vector3(here.x - 2.4, 1.15, here.z + 0.5)
		bolt.speed = 2.4
		bolt.direction = Vector3.RIGHT
		# A second shot further up the street, to show it in the fight.
		var far := (load("res://bolt.tscn") as PackedScene).instantiate() as Bolt
		far.element = stage.zone_element()
		current_scene.add_child(far)
		far.global_position = Vector3(here.x + 1.4, 1.35, here.z + 3.4)
		far.speed = 3.6
		far.direction = Vector3.LEFT
		var magic = actor.get_node_or_null("Magic")
		if magic != null:
			var landing: Vector3 = here + Vector3(2.6, 0.0, -1.2)
			magic._cast_flash(landing, landing + Vector3(1.4, 0.0, 0.0))
	elif tick == 20:
		var camera := current_scene.get_viewport().get_camera_3d()
		if camera != null and bolt != null:
			print("bolt on screen at ", camera.unproject_position(bolt.global_position), " of ", current_scene.get_viewport().get_visible_rect().size)
		var image := current_scene.get_viewport().get_texture().get_image()
		image.save_png("res://docs/stage-01/world-effects.png")
		print("SAVED world-effects")
		quit(0)
	return false
