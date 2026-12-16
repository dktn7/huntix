extends SceneTree
var tick := 0
var seen := {}
var failed := false
func _initialize():
	change_scene_to_file("res://legacy/duel.tscn")
func check(ok,what):
	print("PASS " if ok else "FAIL ",what)
	failed = failed or not ok
func _physics_process(_dt):
	if not current_scene: return false
	tick += 1
	var a = current_scene.get_node("Dabik")
	var guarding = a.sprite.texture==a.guard.TEXTURE
	if guarding: seen[a.sprite.frame]=true
	match tick:
		1:
			a.rival.position.x = 5.3
			a.wait_before_start = 240
		38:
			check(not guarding,"distant breach idle")
			a.wait_before_start = 0
		104:
			check(guarding and a.sprite.offset.y==196,"engage and anchor")
			a.wait_before_start = 125
			a.windup = 0
		193:
			check(seen.size()==10,"eight poses, entry and blink")
			var key := InputEventKey.new()
			key.keycode = KEY_J
			key.pressed = true
			a._input(key)
		203: check(a.enemy_hp==91,"attack from stance")
		231:
			check(guarding,"stance after contact")
			a.rival.position.x = -2.9
			a.wait_before_start = 140
		246:
			check(guarding and a.sprite.flip_h,"mirrored stance")
			Input.action_press("jump")
		248: Input.action_release("jump")
		252: check(not guarding and a.sprite.offset.y==182,"jump releases stance")
		308:
			check(guarding,"landing resumes stance")
			a.rival.position.x = -6.0
			a.wait_before_start = 180
		348: check(guarding,"linger")
		396:
			check(not guarding and a.sprite.offset.y==182,"return to street idle")
			quit(1 if failed else 0)
	return false
