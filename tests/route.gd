extends SceneTree

const IDLE_SHEET = preload("res://base/idle.png")

var tick := 0
var actor
var misses := 0
var steps := 0
var landings := 0
var contacts_connected := false

func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	change_scene_to_file("res://city_breach.tscn")

func stick(axis, value):
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	Input.parse_input_event(event)

func key(code, down):
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = down
	Input.parse_input_event(event)

func button(code, down):
	var event := InputEventJoypadButton.new()
	event.button_index = code
	event.pressed = down
	Input.parse_input_event(event)

func check(ok, description):
	print(tick, " ", "PASS " if ok else "FAIL ", description, " ", actor.position)
	if not ok:
		misses += 1

func _physics_process(_delta):
	if not current_scene:
		return false
	actor = current_scene.get_node("Dabik")
	if not contacts_connected:
		current_scene.get_node("HUD/Title").begin()
		current_scene.get_node("Stage").stop()
		actor.ground_contact.connect(contact)
		contacts_connected = true
	tick += 1
	match tick:
		10:
			check(actor.is_on_floor() and abs(actor.position.y)<0.01,"grounded spawn")
			stick(JOY_AXIS_LEFT_X,0.1)
		20:
			check(abs(actor.position.x)<0.01,"stick deadzone")
			stick(JOY_AXIS_LEFT_X,1)
		54:
			check(actor.position.x>3 and actor.sprite.frame<12,"controller run")
			button(JOY_BUTTON_A,true)
		56: button(JOY_BUTTON_A,false)
		75:
			check(actor.position.y>1 and actor.sprite.frame>=12,"controller jump")
			check(current_scene.camera.position.x>2,"camera follows")
		108:
			check(landings == 1, "single landing reaction")
			check(actor.is_on_floor(),"landing")
			button(JOY_BUTTON_B,true)
		110: button(JOY_BUTTON_B,false)
		114:
			check(actor.blink_time>0,"blink")
			button(JOY_BUTTON_B,true)
		119:
			check(actor.blink_time<=0 and actor.cooldown>0,"cooldown")
			button(JOY_BUTTON_B,false)
		132:
			check(actor.sprite.texture==IDLE_SHEET and actor.sprite.frame>=8 and actor.sprite.frame<16,"no running at wall")
			check(actor.position.x<=15.51 and actor.position.x>15,"right boundary")
			stick(JOY_AXIS_LEFT_X,0)
			key(KEY_A,true)
			key(KEY_W,true)
		190:
			check_skyline("back lane skyline")
			check(actor.position.z<-4 and actor.position.z>=-4.11,"depth clamp")
			check(actor.sprite.flip_h,"turn left")
			key(KEY_W,false)
			key(KEY_S,true)
		237:
			key(KEY_A,false)
			key(KEY_S,false)
		260:
			check(actor.position.z>-1 and actor.is_on_floor() and actor.sprite.texture==IDLE_SHEET,"stop and idle")
			key(KEY_S,true)
		300:
			check(actor.position.z>4.1 and actor.position.z<6,"cross into the plaza")
			check_skyline("front lane skyline")
			key(KEY_S,false)
			key(KEY_W,true)
		335: key(KEY_W,false)
		365:
			check(steps > 8, "distance based foot contacts")
			preload("res://tests/finish_run.gd").finish(self, bool(misses))
	Input.flush_buffered_events()
	return false

func check_skyline(description):
	# What matters is that the top of the frame is backdrop rather than void. With
	# the perspective lens that backdrop is the graded sky with the painted strip
	# sitting on its horizon; with the orthographic one it is the strip alone.
	var camera: Camera3D = current_scene.camera
	var grade: MeshInstance3D = current_scene.get("sky_grade")
	if grade != null:
		var quad := grade.mesh as QuadMesh
		var top_edge := grade.position + camera.basis.y * quad.size.y * 0.5
		check(camera.unproject_position(top_edge).y <= 0,description)
		return
	var sky: Sprite3D = current_scene.skyline
	var top := sky.position + camera.basis.y * sky.pixel_size * sky.texture.get_height() / 2.0
	check(camera.unproject_position(top).y <= 0,description)

func contact(_at: Vector3, strength: float):
	if strength > 0.3:
		landings += 1
	else:
		steps += 1
