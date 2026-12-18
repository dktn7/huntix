extends SceneTree

const SIDE_SHEET = preload("res://base/side.png")
const FRONT_SHEET = preload("res://base/front.png")
const REAR_SHEET = preload("res://base/rear.png")

# Drives eight directions in sequence and checks facing, sheet and turn amount.
const SEGMENTS = [
	{"name": "north (away)", "x": 0.0, "y": -1.0, "facing": 2, "depth": true, "flip": false, "turn": false},
	{"name": "north east", "x": 0.71, "y": -0.71, "facing": 2, "depth": true, "flip": false, "turn": true},
	{"name": "east", "x": 1.0, "y": 0.0, "facing": 0, "depth": false, "flip": false, "turn": false},
	{"name": "south east", "x": 0.71, "y": 0.71, "facing": 0, "depth": false, "flip": false, "turn": true},
	{"name": "south (toward)", "x": 0.0, "y": 1.0, "facing": 1, "depth": true, "flip": false, "turn": false},
	{"name": "south west", "x": -0.71, "y": 0.71, "facing": 1, "depth": true, "flip": false, "turn": true},
	{"name": "west", "x": -1.0, "y": 0.0, "facing": 0, "depth": false, "flip": true, "turn": false},
	{"name": "north west", "x": -0.71, "y": -0.71, "facing": 0, "depth": false, "flip": true, "turn": true},
]
const SPAN := 24
const START := 10

var tick := 0
var actor
var missed := 0

func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	change_scene_to_file("res://city_breach.tscn")

func aim(x: float, y: float):
	for axis in 2:
		var event := InputEventJoypadMotion.new()
		event.axis = axis
		event.axis_value = x if axis == 0 else y
		Input.parse_input_event(event)
	Input.flush_buffered_events()

func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1

func _physics_process(_dt):
	if not current_scene:
		return false
	actor = current_scene.get_node("Dabik")
	if tick == 0:
		current_scene.get_node("HUD/Title").begin()
		current_scene.get_node("Stage").stop()
	tick += 1
	var step := tick - START
	if step < 0:
		return false
	var index := step / SPAN
	var phase := step % SPAN
	if index >= SEGMENTS.size():
		preload("res://tests/finish_run.gd").finish(self, bool(missed))
		return false
	var segment: Dictionary = SEGMENTS[index]
	if phase == 1:
		aim(segment.x, segment.y)
	if phase == SPAN - 1:
		var speed := Vector2(actor.velocity.x, actor.velocity.z).length()
		verify(actor.facing == segment.facing, segment.name + " facing")
		verify(actor.depth == segment.depth, segment.name + " sheet")
		if segment.depth:
			var want_sheet := FRONT_SHEET if segment.facing == 1 else REAR_SHEET
			verify(actor.sprite.texture == want_sheet, segment.name + " sheet")
			verify(actor.sprite.frame < 8, segment.name + " cycle")
		else:
			verify(actor.sprite.texture == SIDE_SHEET and actor.sprite.flip_h == segment.flip and actor.sprite.frame < 12, segment.name + " run")
		verify(absf(actor.yaw) > 0.2 if segment.turn else absf(actor.yaw) < 0.1, segment.name + " turn")
		verify(speed <= actor.SPEED + 0.01, segment.name + " normalized")
	return false
