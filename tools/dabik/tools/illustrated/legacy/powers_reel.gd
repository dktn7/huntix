extends SceneTree
var tick := 0
func _initialize():
	change_scene_to_file("res://legacy/duel.tscn")
func key(a,k):
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = true
	a._input(e)
func _physics_process(_dt):
	if not current_scene: return false
	var a = current_scene.get_node("Dabik")
	tick += 1
	match tick:
		18: key(a,KEY_TAB)
		45: Input.action_press("right")
		49: Input.action_release("right")
		52: Input.action_press("jump")
		54: Input.action_release("jump")
		68: key(a,KEY_J)
		110: key(a,KEY_E)
		163: key(a,KEY_Q)
		184,199,207,283,294,591: key(a,KEY_J)
		355: key(a,KEY_F)
	if tick%20==0:
		print(tick," ",a.action," ",a.hp," vs ",a.enemy_hp," surge ",a.surge," gap ",a.rival.position.x-a.position.x)
	if tick==675: quit()
	return false
