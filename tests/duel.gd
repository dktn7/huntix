extends SceneTree

# Deterministic playback. Cross the HP threshold during a wind-up, then
# observe the full phase change and first release without moving the boss.
var ticks := 0
var live := 0
var failed := false
var speed := 1.0
var transitions := 0

func _initialize():
	speed = Engine.time_scale
	change_scene_to_file("res://city_breach.tscn")

func check(ok: bool, message: String):
	if not ok:
		printerr("FAIL ",live," ",message)
		failed = true

func _physics_process(_dt):
	if not current_scene: return false
	ticks += 1
	var stage: Stage = current_scene.get_node("Stage")
	if ticks == 1:
		current_scene.get_node("HUD/Title").begin()
		stage.spawn_gap = .02
		stage.walk_between_waves = false  # Isolate the timed arena fixture.
		stage.wave_gap = .05
		stage.player.position = Vector3(-7,0,7)
	if stage.cards.is_open(): stage.cards.pick(0)
	for enemy in stage.enemies.duplicate(): enemy.health.kill()
	if ticks > 850:
		quit(1)
		return false
	if not stage.boss: return false
	live += 1
	var b := stage.boss
	var cam: Camera3D = current_scene.camera
	var screen := root.get_visible_rect()
	for point in [stage.player.position,stage.player.position+Vector3.UP*2.9,b.position,b.position+Vector3.UP*5.0]:
		check(screen.has_point(cam.unproject_position(point)),"fighter cropped")
	match live:
		1:
			b.phase_changed.connect(func(_p): transitions += 1)
			Input.action_press("right")
		50:
			b.health.damage(235,stage.player)
		68:
			check(b.phase == 1,"early phase")
			b.health.damage(5,stage.player)
		76:
			check(b.phase == 2 and Engine.time_scale < speed and not b.body.is_playing(),"phase beat")
			if "cancel" in OS.get_cmdline_user_args() or "kill" in OS.get_cmdline_user_args():
				Input.action_release("right")
				if "kill" in OS.get_cmdline_user_args():
					b.health.kill()
				else:
					stage.stop()
				check(is_equal_approx(Engine.time_scale,speed),"cancel restores time")
				preload("res://tests/finish_run.gd").finish(self,failed)
		108:
			check(is_equal_approx(Engine.time_scale,speed),"time restored")
		136:
			Input.action_release("right")
		260:
			check(transitions == 1,"single transition")
			# Simulate a sudden relocation such as the Metro during a chase.
			for x in [-15.5,15.5]:
				for z in [-4.1,18.1]:
					stage.player.position = Vector3(x,0,z)
					b.position = Vector3(-x*.91,0,14-z)
					current_scene.follow_hunter(.08)
					for at in [b.position,b.position+Vector3.UP*5,stage.player.position,stage.player.position+Vector3.UP*3]:
						check(screen.has_point(cam.unproject_position(at)),"opposite corner cropped")
			print("Duel complete, failures ",failed)
			preload("res://tests/finish_run.gd").finish(self,failed)
	return false
