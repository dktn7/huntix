extends SceneTree
var t := 0
var failed := false
var landed := false
var frames := {}
func _initialize():
	change_scene_to_file("res://legacy/duel.tscn")

func key(a,k):
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = true
	a._input(e)

func check(ok,message):
	failed = failed or not ok
	print("PASS " if ok else "FAIL ",message)

func _physics_process(_dt):
	if not current_scene: return false
	t += 1
	var a = current_scene.get_node("Dabik")
	if a.gear.slot:
		var tex = a.sprite.material_override.get_shader_parameter("item_layer")
		if not tex or tex!=a.gear.layers.get(a.sprite.texture) or tex.get_size()!=a.sprite.texture.get_size():
			failed = true
		frames[a.sprite.texture.resource_path] = true
	if a.action=="land" and a.freeze==5:
		check(a.rival.frame==22,"landing reaction starts at impact")
	if a.action=="land" and a.age==7:
		landed = true
		key(a,KEY_K)
	match t:
		4:
			a.wait_before_start = 500
			a.rival.position.x = -1.25
			key(a,KEY_TAB)
		31:
			check(a.sprite.flip_h and a.gear.slot==1,"mirrored equipment")
			key(a,KEY_Q)
		34:
			key(a,KEY_K)
			check(a.follow=="","early input ignored")
		51:
			key(a,KEY_J)
			check(a.follow=="attack_chain","light buffered before Step exit")
		58: check(a.clip=="attack_chain" and a.action=="","Step into attack")
		98: key(a,KEY_E)
		121:
			key(a,KEY_K)
			Input.action_press("blink")
		123:
			check(a.blink_time>0 and not a.follow and a.action=="","Blink clears queued heavy")
			Input.action_release("blink")
		155:
			a.rival.position = a.position+Vector3.RIGHT*1.2
			Input.action_press("jump")
			key(a,KEY_J)
		157:
			check(a.air and not a.is_on_floor(),"simultaneous jump and light")
			Input.action_release("jump")
		199: check(landed and a.clip=="attack_heavy","plunge into heavy")
		265: Input.action_press("up")
		280:
			Input.action_release("up")
			Input.action_press("down")
		310:
			Input.action_release("down")
			check(frames.size()>=6 and not failed,"layer registration across movement, attacks and casts")
			quit(1 if failed else 0)
	return false
