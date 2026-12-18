extends SceneTree

# A continuous analogue orbit, not eight preselected sprite directions.
var tick := 0
var failed := false
var angles := {}
var travel := 0.0
var last := Vector2.ZERO
const CENTRE := Vector2(36,5)
const RADIUS := 4.3

func _initialize():
	change_scene_to_file("res://city_breach.tscn")

func check(ok: bool, what: String):
	print("PASS " if ok else "FAIL ",what)
	failed = failed or not ok

func stick(v: Vector2):
	for axis in 2:
		var motion := InputEventJoypadMotion.new()
		motion.axis = axis
		motion.axis_value = v[axis]
		Input.parse_input_event(motion)
	Input.flush_buffered_events()

func _physics_process(_dt):
	if not current_scene: return false
	tick += 1
	var s: Stage = current_scene.get_node("Stage")
	var p = s.player
	if tick == 1:
		current_scene.get_node("HUD/Title").begin()
		s._queue.clear()
		s._set_block(1)
		s.wave = 2
		s.changed.emit()
		p.position = Vector3(CENTRE.x+RADIUS,0,CENTRE.y)
		s._spawn({"kind":&"grunt","point":Vector3(CENTRE.x,0,CENTRE.y)})
		s.enemies[0].set_physics_process(false)
		current_scene.follow_hunter(1)
	var radial := Vector2(p.position.x,p.position.z)-CENTRE
	if tick <= 235:
		if tick > 1:
			travel += last.angle_to(radial)
			angles[roundi(p.direction.signed_angle_to(Vector3.RIGHT,Vector3.UP)*30)] = true
			if absf(radial.length()-RADIUS) > .5 or not p.is_on_floor(): failed = true
		last = radial
		var unit := radial.normalized()
		stick((Vector2(-unit.y,unit.x)+unit*(RADIUS-radial.length())).normalized())
	elif tick == 236:
		check(not failed and travel > TAU,"grounded full circle around a target")
		check(angles.size()>100,"continuous headings between sprite poses")
		stick(Vector2.RIGHT)
	elif tick == 253:
		stick(Vector2.LEFT)
	elif tick == 258:
		check(p.velocity.x < 0,"reverse within five physics ticks")
		stick(Vector2.ZERO)
		preload("res://tests/finish_run.gd").finish(self,failed)
	return false
