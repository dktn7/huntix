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
		if mode == "far":
			stage.player.position.x = -15.0
		stage.boss_started.connect(func(_b): entries += 1)
		stage.spawn_gap = .02
		stage.wave_gap = .05
		stage.boss_gap = .18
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
		if mode == "pause":
			if shown == 20:
				paused_at = shot.elapsed
				current_scene.get_node("GameState").set_paused(true)
			if shown == 41:
				check(shot.elapsed == paused_at, "advanced while paused")
				current_scene.get_node("GameState").set_paused(false)
		if mode == "skip" and shown == 15:
			var key := InputEventKey.new()
			key.keycode = KEY_ENTER
			key.pressed = true
			Input.parse_input_event(key)
			Input.flush_buffered_events()
		if mode == "pad" and shown == 22:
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
			if mode != "far":
				check(frame.has_point(cam.unproject_position(stage.boss.position)),"boss off camera")
		if after == 42:
			check(entries == 1 and not shot.visible and not shot.sting.playing,"handoff")
			check(stage.boss_fight_time > 0 and stage.player.can_process(),"fight inactive")
			check(shown >= 225 if mode in ["","pause","far"] else shown <= 23,"duration")
			print("Entrance frames ",shown," boss starts ",entries," failures ",missed)
			preload("res://tests/finish_run.gd").finish(self,missed>0)
	if ticks > 550:
		printerr("FAIL entrance timeout")
		quit(1)
	return false
