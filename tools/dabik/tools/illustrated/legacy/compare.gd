extends SceneTree
var ticks := 0
var n := 0
var wait := 0
func _initialize():
	change_scene_to_file("res://legacy/preview.tscn")
func key(a,k):
	var event := InputEventKey.new()
	event.keycode = k
	event.pressed = true
	a._input(event)
func _physics_process(_dt):
	if not current_scene:
		return false
	var a = current_scene.get_node("Dabik")
	ticks += 1
	if ticks==10:
		key(a,KEY_F2)
		if a.library != a.ORIGINAL: quit(1)
	if ticks<11: return false
	if wait==0:
		key(a,KEY_R)
		if n==6:
			key(a,KEY_F2)
			if a.library!=a.POLISHED or a.sprite.offset.y!=182 or a.sprite.hframes!=6: quit(1)
			else:
				print("PASS both libraries, six inputs, reset")
				quit()
			return false
		key(a,KEY_1+n)
		wait = [8,14,8,16,18,24][n]
	elif wait==1:
		var ok = a.clip==a.NAMES[n] and a.index == [7,13,7,15,17,23][n]
		if not ok:
			printerr("FAIL ",n," ",a.index)
			quit(1)
		n+=1
	else:
		wait -= 1
		return false
	wait -= 1
	return false
