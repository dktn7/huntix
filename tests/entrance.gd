extends SceneTree

var ticks := 0
var entries := 0
var shown := 0
var after := 0
var missed := 0
var original_position: Vector3
var original_time := 0.0
var mode := ""
var paused_at := 0.0
var airborne := false
var landed := false

func _initialize():
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	mode = " ".join(OS.get_cmdline_user_args())
	change_scene_to_file("res://city_breach.tscn")

func check(ok: bool, message: String):
	if not ok:
		printerr("FAIL ",message)
		missed += 1

func _physics_process(_delta):
	if not current_scene: return false
	ticks += 1
	var stage: Stage = current_scene.get_node("Stage")
	var shot = stage.entrance
	if ticks == 1:
		current_scene.get_node("HUD/Title").begin()
		if mode == "gate": stage.player.position = Stage.BOSS_SPAWN
		if mode == "far":
			stage.player.position.x = -15.0
			stage.player.position.z = 18.0
		stage.boss_started.connect(func(_b): entries += 1)
		stage.spawn_gap = .02
		stage.walk_between_waves = false  # Isolate the timed arena fixture.
		stage.wave_gap = .05
		stage.boss_gap = 1.2
	if stage.cards.is_open(): stage.cards.pick(0)
	for e in stage.enemies.duplicate(): e.health.kill()
	if shot.active:
		shown += 1
		if shown == 1:
			print("Shot begins ",ticks)
			original_position = stage.player.position
			original_time = stage.elapsed
			check(stage.kills == 11 and stage.enemies.is_empty(), "wave not cleared")
		check(not stage.boss and entries == 0 and stage.boss_fight_time == 0, "early boss")
		check(stage.player.position == original_position and stage.elapsed == original_time,"world advanced")
		if shot.elapsed > shot.CUT:
			var body = shot.arrival.figure
			if body.visible and body.position.y > 3.1:
				airborne = true
			if airborne and is_equal_approx(body.position.y,2.56):
				landed = true
		if mode == "cancel" and shown == 258:
			stage.stop()
			check(not shot.active and not shot.sting.playing,"cancel stopped reveal")
			check(not stage.boss and entries==0,"cancel before combat")
			check(current_scene.breakaway[0].visible and shot.arrival==null,"restored gate")
			check(stage.player.can_process() and is_equal_approx(current_scene.camera.size,11.2),"restored world")
			print("Cancel failures ",missed)
			preload("res://tests/finish_run.gd").finish(self,missed>0)
			return false
		if mode == "pause":
			if shown == 232:
				paused_at = shot.elapsed
				current_scene.get_node("GameState").set_paused(true)
			if shown == 253:
				check(shot.elapsed == paused_at, "advanced while paused")
				current_scene.get_node("GameState").set_paused(false)
		if mode == "skip" and shown == 15:
			var key := InputEventKey.new()
			key.keycode = KEY_ENTER
			key.pressed = true
			Input.parse_input_event(key)
			Input.flush_buffered_events()
		if mode == "pad" and shown == 234:
			var button := InputEventJoypadButton.new()
			button.button_index = JOY_BUTTON_Y
			button.pressed = true
			Input.parse_input_event(button)
			Input.flush_buffered_events()
	if stage.boss:
		after += 1
		if after == 2:
			var cam: Camera3D = current_scene.camera
			var frame := root.get_visible_rect()
			check(frame.has_point(cam.unproject_position(stage.player.position)),"hunter off camera")
			check(frame.has_point(cam.unproject_position(stage.boss.position)),"boss off camera")
			check(frame.has_point(cam.unproject_position(stage.boss.position+Vector3.UP*5)),"boss cropped")
			check(stage.boss.position.distance_to(stage.player.position)>3.5,"spawn clearance")
			check(shot.arrival.figure.flip_h == stage.boss.body.flip_h,"facing at handoff")
		if after == 42:
			check(entries == 1 and not shot.visible and not shot.sting.playing,"handoff")
			check(stage.boss_fight_time > 0 and stage.player.can_process(),"fight inactive")
			if mode in ["","pause","far","gate"]:
				check(shown >= 336 and airborne and landed,"breakthrough and landing")
			else:
				check(shown == (15 if mode=="skip" else 234),"skip duration")
			check(not shot.arrival.figure.visible and not shot.arrival.shutter.visible,"no duplicate")
			check(not current_scene.breakaway[0].visible,"rail removed")
			if mode == "far":
				check(current_scene.camera.size > 11.2,"expanded duel framing")
			else:
				check(is_equal_approx(current_scene.camera.size,11.2),"restored lens")
			print("Entrance frames ",shown," boss starts ",entries," failures ",missed)
			preload("res://tests/finish_run.gd").finish(self,missed>0)
	if ticks > 650:
		printerr("FAIL entrance timeout")
		quit(1)
	return false
