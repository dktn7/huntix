extends SceneTree

# Captures the Dabik animation kit presentation on the root scene for a visual
# check: idle, side/back/front run, jump, light and heavy attacks, Shadow Step,
# Shadow Clone, hurt, downed and revive.
# Run with a display: DISPLAY=:0 godot --path . --rendering-driver opengl3 --script tools/capture_anim.gd
var tick := 0
var phase := 0
var mark := 0
var actor
var magic
var stage

func _initialize():
	change_scene_to_file("res://city_breach.tscn")

func shot(name: String):
	var image := current_scene.get_viewport().get_texture().get_image()
	image.save_png("res://docs/stage-01/%s.png" % name)
	print("SAVED ", name, " ", image.get_size(), " clip=", actor.action_clip, " frame=", actor.sprite.frame)

func _physics_process(_delta):
	if not current_scene:
		return false
	if tick == 0:
		actor = current_scene.get_node("Dabik")
		magic = actor.get_node("Magic")
		stage = current_scene.get_node("Stage")
		current_scene.get_node("HUD/Title").begin()
		stage.stop()
	tick += 1
	match phase:
		0:
			if tick < 2:
				return false
			var banner = current_scene.get_node_or_null("HUD/WaveBanner")
			if banner:
				banner.visible = false
			if tick < 40:
				return false
			shot("anim-idle")
			actor.global_position = Vector3(0, 0, 0)
			actor.face_point(actor.global_position + Vector3.RIGHT)
			Input.action_press("right")
			phase = 1
			mark = tick
		1:
			if tick - mark == 26:
				shot("anim-run-side")
				Input.action_release("right")
				Input.action_press("up")
				actor.global_position = Vector3(0, 0, 0)
				actor.velocity = Vector3.ZERO
				phase = 2
				mark = tick
		2:
			if tick - mark == 26:
				shot("anim-run-back")
				Input.action_release("up")
				Input.action_press("down")
				actor.global_position = Vector3(0, 0, 0)
				actor.velocity = Vector3.ZERO
				phase = 3
				mark = tick
		3:
			if tick - mark == 26:
				shot("anim-run-front")
				Input.action_release("down")
				actor.global_position = Vector3(0, 0, 0)
				actor.velocity = Vector3.ZERO
				phase = 4
				mark = tick
		4:
			if tick - mark == 6:
				Input.action_press("up")
				phase = 5
				mark = tick
		5:
			if tick - mark == 10:
				Input.action_press("jump")
			elif tick - mark == 11:
				Input.action_release("jump")
			elif tick - mark == 32:
				shot("anim-jump")
				Input.action_release("up")
				actor.velocity = Vector3.ZERO
				actor.global_position = Vector3(0, 0, 0)
				phase = 6
				mark = tick
		6:
			if tick - mark == 24:
				actor.face_point(actor.global_position + Vector3.RIGHT)
				actor.attack.light()
				phase = 7
				mark = tick
		7:
			if tick - mark == 15:
				shot("anim-attack-light")
				phase = 8
		8:
			if actor.action_clip == &"":
				actor.face_point(actor.global_position + Vector3.RIGHT)
				actor.attack.heavy()
				phase = 9
				mark = tick
		9:
			if tick - mark == 33:
				shot("anim-attack-heavy")
				phase = 10
		10:
			if actor.action_clip == &"":
				actor.face_point(actor.global_position + Vector3.RIGHT)
				magic.spell_cast.emit(Magic.STEP)
				phase = 11
				mark = tick
		11:
			if tick - mark == 4:
				shot("anim-step")
				phase = 12
				mark = tick
		12:
			if actor.action_clip == &"":
				actor.face_point(actor.global_position + Vector3.LEFT)
				magic.spell_cast.emit(Magic.CLONE)
				phase = 13
				mark = tick
		13:
			if tick - mark == 4:
				shot("anim-clone")
				phase = 14
		14:
			if actor.action_clip == &"":
				actor.health.damage(5.0, null, Vector3.ZERO)
				phase = 15
				mark = tick
		15:
			if tick - mark == 4:
				shot("anim-hurt")
				phase = 16
		16:
			if actor.action_clip == &"":
				actor.health.kill()
				phase = 17
		17:
			if actor.action_clip == &"downed":
				mark = tick
				phase = 18
		18:
			if tick - mark == 4:
				shot("anim-downed")
				phase = 19
		19:
			if actor.action_clip == &"revive":
				if mark == 0 or actor.action_time < 0.05:
					mark = tick
			if actor.action_clip == &"revive" and tick - mark == 12:
				shot("anim-revive")
				phase = 20
		20:
			if actor.action_clip == &"":
				shot("anim-idle-after")
				print("DONE anim")
				quit(0)
			return false
	if tick > 1500:
		print("TIMEOUT phase=", phase)
		quit(1)
	return false
