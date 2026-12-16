extends SceneTree
var tick := 0
func _initialize():
	change_scene_to_file("res://legacy/duel.tscn")
func _physics_process(_dt):
	if not current_scene: return false
	tick += 1
	var a = current_scene.get_node("Dabik")
	if tick==1:
		a.rival.position.x = 5.2
		a.wait_before_start = 34
	if tick==68: a.wait_before_start = 84
	if tick in [173,185,193,304,315,323]:
		var e := InputEventKey.new()
		e.keycode = KEY_J
		e.pressed = true
		a._input(e)
	if tick==273: Input.action_press("blink")
	if tick==275: Input.action_release("blink")
	if tick==392:
		print("Stance reel ",a.hp," vs ",a.enemy_hp)
		quit()
	return false
