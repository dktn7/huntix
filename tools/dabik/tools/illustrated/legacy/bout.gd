extends SceneTree
var tick := 0
var wrong := false
func _initialize():
	change_scene_to_file("res://legacy/duel.tscn")
func press(a,code):
	var key := InputEventKey.new()
	key.keycode = code
	key.pressed = true
	a._input(key)
func _physics_process(_dt):
	if not current_scene: return false
	tick += 1
	if tick==262: press(current_scene.get_node("Dabik"),KEY_K)
	if tick==155: Input.action_press("blink")
	if tick==157: Input.action_release("blink")
	var a = current_scene.get_node("Dabik")
	if tick in [54,65,72,177,188,195]:
		press(a,KEY_J)
	if tick%10==0:
		print(tick," ",a.clip," ",a.index," hp ",a.hp," vs ",a.enemy_hp," range ",a.rival.position.x-a.position.x," warn ",a.windup)
	if tick==380:
		wrong = a.enemy_hp!=0 or a.hp!=100
		print("FAIL" if wrong else "PASS"," Duel")
		quit(1 if wrong else 0)
	return false
