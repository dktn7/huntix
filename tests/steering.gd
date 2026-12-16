extends SceneTree

# Steering behaviour checks. Run headless:
#   godot --headless --fixed-fps 60 --script tests/steering.gd

var steering := EnemySteering.new()
var missed := 0

var tick := 0

## The nodes the separation cases need have to be in the tree, so every case runs
## on a physics tick rather than during _initialize.
func _physics_process(_delta) -> bool:
	tick += 1
	if tick < 2:
		return false
	_run()
	print("CHECKS ", missed, " failed")
	quit(0 if missed == 0 else 1)
	return false

func verify(condition: bool, label: String) -> void:
	print("PASS " if condition else "FAIL ", label)
	if not condition:
		missed += 1

func _run() -> void:
	_arrive()
	_seek()
	_separation()
	_walls()

func _arrive() -> void:
	print("ARRIVE")
	var from := Vector3.ZERO
	var to := Vector3(4, 0, 0)
	var full := steering.arrive(from, to, 4.0)
	verify(is_equal_approx(full.x, 4.0) and absf(full.z) < 0.001, "arrive runs at full speed far out")
	var near := steering.arrive(Vector3(3.0, 0, 0), to, 4.0)
	verify(near.x < 4.0 and near.x > 0.0, "arrive eases in near the target")
	var at := steering.arrive(to, to, 4.0)
	verify(at.length() < 0.001, "arrive stops on the target")
	var slow := steering.arrive(from, to, 0.0)
	verify(slow.length() < 0.001, "arrive with no speed does nothing")
	var flat := steering.arrive(Vector3.ZERO, Vector3(0, 5, 3), 4.0)
	verify(absf(flat.y) < 0.001 and flat.z > 3.0, "arrive ignores height")

func _seek() -> void:
	print("SEEK")
	var out := steering.seek(Vector3.ZERO, Vector3(3, 0, 4), 5.0)
	verify(is_equal_approx(out.length(), 5.0), "seek keeps the asked speed")
	verify(is_equal_approx(out.z, 4.0), "seek points at the target")
	verify(steering.seek(Vector3.ZERO, Vector3.ZERO, 5.0).length() < 0.001, "seek with no distance does nothing")

func _separation() -> void:
	print("SEPARATION")
	var other := Node3D.new()
	root.add_child(other)
	other.global_position = Vector3(0.4, 0, 0)
	var push := steering.separate(Vector3.ZERO, [other])
	verify(push.x < 0.0, "separation pushes away from a close neighbour")
	verify(push.length() > 0.5, "separation push is felt at close range")
	other.global_position = Vector3(6, 0, 0)
	verify(steering.separate(Vector3.ZERO, [other]).length() < 0.001, "separation ignores a distant neighbour")
	other.global_position = Vector3.ZERO
	var stacked := steering.separate(Vector3.ZERO, [other])
	verify(stacked.length() > 0.0, "separation splits bodies that share a spot")
	verify(steering.separate(Vector3.ZERO, []).length() < 0.001, "separation with no neighbours is nothing")
	other.queue_free()

func _walls() -> void:
	print("WALLS")
	var area := Rect2(-5.0, -2.0, 10.0, 4.0)
	var into_left := steering.inside(Vector3(-4.9, 0, 0), Vector3(-3, 0, 1), area, 0.4)
	verify(is_equal_approx(into_left.x, 0.0), "inside drops the part of the motion that crosses a wall")
	verify(is_equal_approx(into_left.z, 1.0), "inside keeps the part that slides along the wall")
	var inward := steering.inside(Vector3.ZERO, Vector3(2, 0, 0), area, 0.4)
	verify(is_equal_approx(inward.x, 2.0), "inside leaves free motion alone")
	var shoved := steering.clamp_inside(Vector3(9, 0, 9), area, 0.4)
	print("  shoved ", shoved, " area ", area, " end ", area.end)
	verify(shoved.x <= 4.6001 and shoved.z <= 1.6001, "clamp_inside pulls a body back onto the road")
	verify(is_equal_approx(shoved.y, 0.0), "clamp_inside leaves the height alone")
