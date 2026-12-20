extends SceneTree

var failed := false
var tick := 0
var district
var victim: Enemy
var before: float

func _initialize():
	change_scene_to_file("res://city_breach.tscn")

func verify(ok: bool, message: String):
	print("PASS " if ok else "FAIL ",message)
	failed = failed or not ok

func use_station(pad: bool, down: bool):
	var key := InputEventKey.new()
	key.physical_keycode = KEY_F
	key.pressed = down
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_LEFT_SHOULDER
	button.pressed = down
	Input.parse_input_event(button if pad else key)
	Input.flush_buffered_events()

func _physics_process(_delta):
	if not current_scene: return false
	var stage: Stage = current_scene.get_node("Stage")
	var actor = current_scene.hunter
	tick += 1
	match tick:
		1:
			stage.spawn_gap = 100
			current_scene.get_node("HUD/Title").begin()
			district = current_scene.get_node("District")
			Input.action_press("down")
		175:
			Input.action_release("down")
			verify(is_equal_approx(actor.position.z,18.1) and actor.is_on_floor(),"walk to south boundary")
				# The camera has to be behind the hunter and travel with him, whichever
			# lens it uses: an orthographic rig sits further back than a perspective one.
			verify(current_scene.camera.position.z > actor.position.z + 6.0,"camera reaches concourse")
			verify(stage.enemies[0].position.z > 4.1,"enemy follows across road")
			actor.position = Vector3(-12.6,0,12)
			actor.health.reset()
		180,190,200: use_station(false,true)
		181,191,201: use_station(false,false)
		185:
			verify(district.used.is_empty(),"full HP preserves charge")
			verify(district.displays[-1].visible and not district.displays.has(1),"only nearby first aid prompt")
			actor.health.set_health(40)
		195:
			verify(is_equal_approx(actor.health.current_health,75),"keyboard first aid")
		205:
			verify(is_equal_approx(actor.health.current_health,75),"cannot reuse")
			actor.position = Vector3(13,0,13)
		210,220: use_station(true,true)
		211,221: use_station(true,false)
		215:
			verify(not district.used.has(1),"east passage has no interaction")
			victim = stage.enemies[0]
			victim.position = Vector3(10,0,12)
			before = victim.health.current_health
		225:
			verify(not district.used.has(1) and victim.health.current_health == before,"east input cannot damage enemies")
			stage.stop()
			stage.start()
			verify(district.used.is_empty(),"restart recharges stations")
			actor.position = Vector3(-5,0,-4)
		231: use_station(false,true)
		232: use_station(false,false)
		236:
			verify(actor.position.z > 15,"metro south")
			verify(not district.stops[0].visible and not district.stops[1].visible,"train prompts disappear at exit")
			actor.position = Vector3(0,0,17.7)
		241: use_station(true,true)
		242: use_station(true,false)
		246:
			verify(actor.position.z < 0,"metro north")
			preload("res://tests/finish_run.gd").finish(self,failed)
	return false
