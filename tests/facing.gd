extends SceneTree

const IDLE_SHEET = preload("res://base/idle.png")
const SIDE_SHEET = preload("res://base/side.png")
const FRONT_SHEET = preload("res://base/front.png")
const REAR_SHEET = preload("res://base/rear.png")
const CITY_SHEET = preload("res://base/city.png")

var tick := 0
var actor
var failed := false

func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	change_scene_to_file("res://city_breach.tscn")

func aim(x: float, depth: float):
	for axis in 2:
		var event := InputEventJoypadMotion.new()
		event.axis = axis
		event.axis_value = x if axis == 0 else depth
		Input.parse_input_event(event)
	Input.flush_buffered_events()

func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	failed = failed or not ok

func _physics_process(_dt):
	if not current_scene:
		return false
	actor = current_scene.get_node("Dabik")
	if tick == 0:
		current_scene.get_node("HUD/Title").begin()
		current_scene.get_node("Stage").stop()
	tick += 1
	match tick:
		10: aim(0,-1)
		30:
			verify(actor.position.z<0 and actor.facing==2 and actor.depth and actor.sprite.texture==REAR_SHEET and actor.sprite.frame<8,"away uses back cycle")
			aim(0,0)
		45:
			verify(actor.facing==2 and actor.depth and actor.sprite.texture==IDLE_SHEET and actor.sprite.frame>=16 and actor.sprite.frame<24,"back facing persists at rest")
			aim(0,1)
		65:
			verify(actor.velocity.z>0 and actor.facing==1 and actor.depth and actor.sprite.texture==FRONT_SHEET and actor.sprite.frame<8,"forward uses front cycle")
			aim(-1,0)
		85:
			verify(actor.velocity.x<0 and actor.facing==0 and not actor.depth and actor.sprite.texture==SIDE_SHEET and actor.sprite.frame<12 and actor.sprite.flip_h,"left uses mirrored run")
			aim(1,0)
		105:
			verify(actor.velocity.x>0 and actor.facing==0 and not actor.depth and actor.sprite.texture==SIDE_SHEET and actor.sprite.frame<12 and not actor.sprite.flip_h,"right uses forward run")
			aim(0,-1)
		120:
			aim(0.7,-0.72)
		140:
			verify(actor.facing==2 and actor.depth,"diagonal retains depth facing without flicker")
			verify(absf(actor.yaw)>0.2 and Vector2(actor.velocity.x,actor.velocity.z).length()<=actor.SPEED+0.01,"diagonal turns and stays normalized")
			aim(0,-1)
			var jump := InputEventJoypadButton.new()
			jump.button_index = JOY_BUTTON_A
			jump.pressed = true
			Input.parse_input_event(jump)
			Input.flush_buffered_events()
		160:
			verify(actor.position.y>1 and actor.depth and actor.sprite.texture==CITY_SHEET and actor.sprite.frame>=4 and actor.sprite.frame<=7,"jump uses back tuck")
			aim(0,0)
		210: preload("res://tests/finish_run.gd").finish(self, bool(failed))
	return false
