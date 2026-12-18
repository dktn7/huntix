extends SceneTree

# Clockwise from north. Exercise both attacks on the real player and material.
const ROWS := [3,2,4,1,0,1,4,2]
var tick := 0
var failed := false

func _initialize():
	change_scene_to_file("res://city_breach.tscn")

func check(ok: bool, label: String):
	print("PASS " if ok else "FAIL ",label)
	failed = failed or not ok

func _physics_process(_delta):
	if not current_scene: return false
	var s: Stage = current_scene.get_node("Stage")
	var p = s.player
	if tick == 0:
		current_scene.get_node("HUD/Title").begin()
		s.stop()
		current_scene.get_node("HUD/WaveBanner").hide()
		p.position = Vector3(0,0,2)
		current_scene.follow_hunter(1)
	var i := tick / 78
	var phase := tick % 78
	if i < 8:
		var aim := Vector3.FORWARD.rotated(Vector3.UP,-i*PI/4)
		if phase in [0,23]:
			p.face_point(p.position + aim)
			if phase == 0: p.attack.light()
			else: p.attack.heavy()
		elif phase in [3,31]:
			var pose: int = ROWS[i]*8+(2 if phase == 3 else 6)
			check(p.sprite.texture == p.STRIKE_SHEET and p.sprite.frame == pose and p.sprite.flip_h == (i>4), "contact %d at %d" % [pose,i])
			check(p.sprite.material_override.get_shader_parameter("sheet") == p.sprite.texture and p.sprite.offset.y == 182., "sheet and anchor")
		elif phase == 22 or phase == 73:
			check(p.sprite.texture == p.STRIKE_SHEET and p.sprite.frame == ROWS[i]*8, "guard between attacks")
		elif phase == 77:
			check(p.action_clip == &"" and p.sprite.texture == p.IDLE_SHEET,"settle")
			p.attack.clear_cooldown()
	else:
		match phase:
			0:
				p.direction = Vector3.LEFT
				p.attack.heavy()
				Input.action_press("right")
			7: check(p.sprite.flip_h and p.strike_row == 4,"turn preserves committed attack")
			18:
				check(p.action_clip == &"" and not p.sprite.flip_h and not p.attack.can_attack(),"moving recovery keeps cooldown")
				Input.action_release("right")
				p.attack.clear_cooldown()
				p.attack.light()
				Input.action_press("blink")
			21:
				Input.action_release("blink")
				check(p.action_clip == &"" and p.blink_time > 0,"blink interrupts stance")
			35:
				p.attack.clear_cooldown()
				for key in ["up", "left", "jump", "light"]:
					Input.action_press(key)
			39:
				check(not p.is_on_floor() and p.sprite.frame == 18 and p.sprite.flip_h and p.sprite.texture == p.STRIKE_SHEET, "jump and strike toward the rear left")
				for key in ["up", "left", "jump", "light"]:
					Input.action_release(key)
			52:
				check(p.action_clip == &"" and not p.is_on_floor() and p.sprite.texture != p.STRIKE_SHEET, "airborne recovery returns to jump")
				preload("res://tests/finish_run.gd").finish(self,failed)
	tick += 1
	return false
