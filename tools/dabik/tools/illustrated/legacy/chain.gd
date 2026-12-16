extends SceneTree

var tick := 0
var failed := false
var peaks := []
func _initialize():
	change_scene_to_file("res://legacy/preview.tscn")

func press(a, code):
	var key := InputEventKey.new()
	key.keycode = code
	key.pressed = true
	a._input(key)

func _physics_process(_dt):
	if not current_scene:
		return false
	var a = current_scene.get_node("Dabik")
	tick += 1
	if tick in [30,108,192]:
		a.sprite.flip_h = tick == 108
		if tick == 192:
			press(a,KEY_F3)
		press(a,KEY_7)
		peaks.clear()
	var start := 192 if tick>=192 else (108 if tick>=108 else 30)
	var speed := 4 if tick>=192 else 1
	var age := tick-start
	if age>=0 and age<46*speed:
		failed = failed or a.clip!="attack_chain" or a.sprite.flip_h!=(start==108)
		if a.sprite.frame in [4,65,68] and a.elapsed < 0.001:
			peaks.append(age)
	if age==46*speed:
		failed = failed or a.clip!="" or a.sprite.offset.y!=182 or peaks!=[8*speed,16*speed,30*speed]
		print("Chain peaks ",peaks)
	if tick==402:
		print("FAIL" if failed else "PASS"," Chain both directions and quarter speed")
		quit(1 if failed else 0)
	return false
