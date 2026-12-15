extends SceneTree

# Checks the audio hooks in the real scene: every sound has a stream, and the
# real events play the right sound: wave start, light and heavy swings, a hit,
# hurt, a kill, an upgrade bought, a down, a win and a loss. Headless with the
# dummy audio driver, so this checks the hooks only, not the sound itself.

var tick := 0
var phase := 0
var t := 0
var missed := 0
var first_id := 0
var stage: Stage
var actor
var audio: GameAudio
var enemy: Enemy
var frozen := {}
var counts_before := 0


func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	change_scene_to_file("res://city_breach.tscn")


func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1


func setup():
	actor = current_scene.get_node("Dabik")
	stage = current_scene.get_node("Stage")
	audio = current_scene.get_node_or_null("Audio") as GameAudio
	frozen.clear()


func freeze_enemies():
	for e in stage.enemies:
		if not frozen.has(e):
			frozen[e] = true
			e.set_physics_process(false)


func key(code: Key):
	var down := InputEventKey.new()
	down.physical_keycode = code
	down.keycode = code
	down.pressed = true
	Input.parse_input_event(down)
	var up := InputEventKey.new()
	up.physical_keycode = code
	up.keycode = code
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()


func _physics_process(_delta):
	if not current_scene:
		return false
	tick += 1
	match phase:
		0:
			if tick == 1:
				first_id = current_scene.get_instance_id()
				setup()
				current_scene.get_node("HUD/Title").begin()
				stage.max_deaths = 999
				stage.spawn_gap = 0.05
				stage.wave_gap = 0.1
			elif tick == 2:
				verify(audio is GameAudio, "the scene has the Audio node")
				if audio == null:
					quit(1)
					return false
				verify(audio.IDS.size() == 10, "ten sounds are defined")
				var missing := 0
				var bad := 0
				for id in audio.IDS:
					var stream := audio.stream_for(id)
					if stream == null:
						missing += 1
					elif not (stream is AudioStreamWAV) or (stream as AudioStreamWAV).get_length() <= 0.0:
						bad += 1
				verify(missing == 0, "every sound has a stream")
				verify(bad == 0, "every stream is a WAV with a length")
				verify(audio.count_of(&"wave") == 1, "wave 1 plays the wave sound when the run starts")
				verify(audio.count_of(&"hit") == 0, "no hit sound before any hit")
				verify(audio.count_of(&"upgrade") == 0, "no upgrade sound before any buy")
			elif tick >= 3:
				freeze_enemies()
				match tick:
					3:
						verify(stage.enemies.size() >= 1, "wave 1 has an enemy")
						if stage.enemies.is_empty():
							return false
						enemy = stage.enemies[0]
						# Move the enemy in one tick and swing on the next, so the
						# physics space sees the new body position first.
						enemy.global_position = actor.global_position + Vector3(1.6, 0.2, 0.0)
						actor.direction = Vector3.RIGHT
					4:
						actor.attack.clear_cooldown()
						verify(actor.attack.light(), "the light swing starts")
					5:
						verify(audio.count_of(&"swing_light") == 1, "a light swing plays the light swing sound")
						verify(audio.count_of(&"hit") == 1, "the landed swing plays the hit sound")
						verify(audio.count_of(&"swing_heavy") == 0, "a light swing plays no heavy sound")
						actor.attack.clear_cooldown()
						verify(actor.attack.heavy(), "the heavy swing starts")
					6:
						verify(audio.count_of(&"swing_heavy") == 1, "a heavy swing plays the heavy swing sound")
						verify(audio.count_of(&"hit") == 2, "the heavy swing plays a second hit sound")
						verify(actor.health.damage(5.0), "a hit lands on the player")
					7:
						verify(audio.count_of(&"hurt") == 1, "damage on the player plays the hurt sound")
						verify(audio.count_of(&"down") == 0, "damage alone plays no down sound")
						stage.essence.add(30)
						key(KEY_1)
					8:
						verify(stage.upgrades.level_of(&"blades") == 1, "key 1 buys BLADES")
						verify(audio.count_of(&"upgrade") == 1, "a bought upgrade plays the upgrade sound")
						enemy.health.kill()
					9:
						verify(audio.count_of(&"kill") == 1, "an enemy death plays the kill sound")
						verify(audio.count_of(&"win") == 0, "a kill in wave 1 does not play the win sound")
						actor.health.kill()
					10:
						verify(audio.count_of(&"down") == 1, "the player going down plays the down sound")
						verify(audio.count_of(&"loss") == 0, "a single down does not play the loss sound")
						# Finish the waves quickly to reach the win.
						stage.deaths = 0
						t = 0
						phase = 1
		1:
			# Clear every enemy as soon as it appears until the stage finishes.
			t += 1
			if stage.state == Stage.WON:
				verify(audio.count_of(&"kill") == Stage.TOTAL, "every kill plays the kill sound")
				verify(audio.count_of(&"win") == 1, "a won stage plays the win sound")
				verify(audio.count_of(&"loss") == 0, "a won stage plays no loss sound")
				verify(audio.count_of(&"wave") == 3, "each of the three waves plays the wave sound")
				counts_before = audio.count_of(&"wave")
				phase = 2
				t = 0
				change_scene_to_file("res://city_breach.tscn")
				return false
			if t > 60 * 20:
				verify(false, "the stage reaches a win in time")
				quit(1)
				return false
			for e in stage.enemies:
				e.set_physics_process(false)
				e.health.kill()
		2:
			if current_scene.get_instance_id() == first_id:
				return false
			t += 1
			if t == 1:
				setup()
				stage.max_deaths = 1
				verify(audio is GameAudio, "a loaded scene has its own Audio node")
				verify(audio.count_of(&"wave") == 1, "a loaded scene plays the wave sound once")
				verify(audio.count_of(&"win") == 0 and audio.count_of(&"loss") == 0, "a loaded scene starts with no result sound")
				verify(counts_before == 3, "the previous scene played three wave sounds")
			elif t == 2:
				actor.health.kill()
			elif t == 3:
				verify(stage.state == Stage.LOST, "the last down loses the stage")
				verify(audio.count_of(&"down") == 1, "the down plays the down sound")
				verify(audio.count_of(&"loss") == 1, "a lost stage plays the loss sound")
				verify(audio.count_of(&"win") == 0, "a lost stage plays no win sound")
				quit(1 if missed else 0)
	return false
