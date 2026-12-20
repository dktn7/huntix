extends SceneTree

# Photographs one ground hazard of each element on the street, so the footprints
# can be judged against the road rather than described, and a fire pool and a
# void rift side by side, which is the pair that used to read as one colour:
#   godot --path . --audio-driver Dummy --resolution 1280x720 --script tools/capture_hazards.gd
# Writes docs/stage-01/hazard-footprints.png.

const ROW := [
	[Elements.FLAME, -5.2],
	[Elements.SHADOW, -2.2],
	[Elements.VOID, 2.2],
	[Elements.LIGHTNING, 5.2],
]
const PAIR := [Elements.FLAME, Elements.VOID]

var tick := 0
var actor
var stage: Stage


func _initialize():
	change_scene_to_file("res://city_breach.tscn")


func shot(name: String):
	var image := current_scene.get_viewport().get_texture().get_image()
	image.save_png("res://docs/stage-01/%s.png" % name)
	print("SAVED ", name)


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
			stage.open_zone(entry[0], Vector3(here.x + entry[1], 0.0, here.z + 3.0), actor)
		# The pair that has to read as two different hazards, not one wash.
		for index in PAIR.size():
			stage.open_zone(PAIR[index], Vector3(here.x + 0.9 + 1.1 * float(index), 0.0, here.z - 2.4), actor)
	elif tick == 45:
		shot("hazard-footprints")
		quit(0)
	return false
