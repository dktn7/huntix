extends SceneTree
var ticks := 0
var failed := false
func _initialize():
	change_scene_to_file("res://legacy/duel.tscn")
func check(ok, what):
	print("PASS " if ok else "FAIL ",what)
	if not ok: failed = true
func pad(a,b):
	var e := InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = true
	a._input(e)
func _physics_process(_dt):
	if not current_scene: return false
	ticks += 1
	var a = current_scene.get_node("Dabik")
	match ticks:
		5:
			a.rival.position = Vector3(1.5,0,1.8)
			a.wait_before_start = 0
			a.recovery = 150
			pad(a,JOY_BUTTON_X)
		18: check(a.enemy_hp==100 and a.freeze==0 and a.clip=="attack_chain","lane miss")
		42:
			a.rival.position.z = 0
			pad(a,JOY_BUTTON_X)
		80:
			check(a.enemy_hp==91 and a.clip=="","single tap and recovery")
			pad(a,JOY_BUTTON_X)
		100: pad(a,JOY_BUTTON_X)
		126:
			check(a.enemy_hp==71 and a.clip=="","two taps")
			a.recovery = 0
			a.rival.position.x = a.position.x+1.5
		168: check(a.hp==80 and a.clip=="hurt","incoming hit and stagger")
		195:
			a.rival.position.x = a.position.x+1.5
			pad(a,JOY_BUTTON_Y)
		235: check(a.enemy_hp==42,"heavy interrupts windup")
		270:
			pad(a,JOY_BUTTON_X)
		274: Input.action_press("blink")
		276:
			check(a.blink_time>0 and a.clip=="","blink cancel")
			Input.action_release("blink")
		850:
			check(a.hp==0 and a.clip=="dead" and a.paused,"defeat holds")
			quit(1 if failed else 0)
	return false
