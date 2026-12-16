extends SceneTree
var tick := 0
func _initialize():
	change_scene_to_file("res://legacy/duel.tscn")
func _physics_process(_dt):
	if not current_scene: return false
	tick += 1
	var a = current_scene.get_node("Dabik")
	if tick in [54,65,83]:
		var key := InputEventKey.new()
		key.keycode = KEY_J
		key.pressed = true
		a._input(key)
	if tick==126:
		var ok: bool = a.enemy_hp==62 and a.hp==100 and a.clip==""
		print("PASS" if ok else "FAIL"," delayed third input")
		quit(0 if ok else 1)
	return false
