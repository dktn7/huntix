extends SceneTree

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
	tick += 1
	match tick:
		10: aim(0,-1)
		30:
			verify(actor.position.z<0 and actor.sprite.frame==26 and not actor.sprite.flip_h,"away uses original back pose")
			aim(0,0)
		45:
			verify(actor.sprite.frame==26,"back facing persists at rest")
			aim(0,1)
		65:
			verify(actor.velocity.z>0 and actor.sprite.frame==25,"forward uses original front pose")
			aim(-1,0)
		85:
			verify(actor.velocity.x<0 and actor.sprite.frame<12 and actor.sprite.flip_h,"left uses mirrored run")
			aim(1,0)
		105:
			verify(actor.velocity.x>0 and actor.sprite.frame<12 and not actor.sprite.flip_h,"right uses forward run")
			aim(0,-1)
		120:
			aim(0.7,-0.72)
		140:
			verify(actor.sprite.frame==26,"diagonal retains depth facing without flicker")
			verify(Vector2(actor.velocity.x,actor.velocity.z).length()<=actor.SPEED+0.01,"diagonal speed normalized")
			aim(0,-1)
			var jump := InputEventJoypadButton.new()
			jump.button_index = JOY_BUTTON_A
			jump.pressed = true
			Input.parse_input_event(jump)
			Input.flush_buffered_events()
		160:
			verify(actor.position.y>1 and actor.sprite.frame==26,"jump retains back facing")
		180:
			aim(0,0)
		210: quit(1 if failed else 0)
	return false
