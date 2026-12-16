extends SceneTree
var ticks := 0
var failed := false
var counts := {}
func _initialize():
	change_scene_to_file("res://legacy/preview.tscn")
func press(a,code):
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	a._input(event)
func _physics_process(_dt):
	if not current_scene:
		return false
	ticks += 1
	var a = current_scene.get_node("Dabik")
	if ticks==24:
		press(a,KEY_J)
	if ticks==46:
		press(a,KEY_K)
	if ticks>=24 and ticks<120:
		var expected := "attack_light" if ticks<60 else "attack_heavy"
		if a.clip!=expected:
			failed=true
		var id = a.clip+str(a.index)
		counts[id]=counts.get(id,0)+1
	if ticks==120:
		for clip in ["attack_light","attack_heavy"]:
			for i in a.POLISHED.get_frame_count(clip):
				failed = failed or counts.get(clip+str(i),0) != int(a.POLISHED.get_frame_duration(clip,i))
		failed = failed or a.clip!="" or a.sprite.offset.y!=182
	if ticks==138:
		a.sprite.flip_h=true
		press(a,KEY_K)
	if ticks==170:
		press(a,KEY_J)
	if ticks==198:
		failed = failed or a.clip!="attack_light" or not a.sprite.flip_h
	if ticks==234:
		failed = failed or a.clip!=""
	if ticks==252:
		print("FAIL" if failed else "PASS"," light into heavy and mirrored heavy into light ",counts)
		quit(1 if failed else 0)
	return false
