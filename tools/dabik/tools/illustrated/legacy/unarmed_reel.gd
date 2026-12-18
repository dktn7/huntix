extends SceneTree

var tick := 0

func _initialize():
	change_scene_to_file("res://unarmed.tscn")

func _physics_process(_dt):
	if not current_scene: return false
	tick += 1
	var a = current_scene.get_node("Dabik")
	match tick:
		1: a.equip("steel")
		24: a.defending = true
		105: a.equip("frost")
		185: Input.action_press("up")
		208: Input.action_release("up")
		285: a.equip("steel")
		345: a.equip("")
		42,52,65,151,270,280,296:
			var event := InputEventKey.new()
			event.keycode = KEY_J
			event.pressed = true
			a._input(event)
		129: Input.action_press("jump")
		133: Input.action_release("jump")
		211: Input.action_press("left")
		224: Input.action_press("blink")
		229: Input.action_release("blink")
		235: Input.action_release("left")
		364: quit()
	return false
