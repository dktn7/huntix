extends SceneTree

# Checks the audio system in the real scene: every sound and music loop is a
# loaded WAV, the buses route to Master, title and combat music switch and keep
# playing under pause, menu, movement and enemy hooks play their sounds, and the
# real gameplay events play the right effects: wave start, light and heavy
# swings, a hit, hurt, a kill, an upgrade bought, a down, a respawn, a win and a
# loss. Headless with the dummy audio driver, so this checks the hooks and
# streams only, not how the mix sounds to the ear.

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
var step_before := 0
var land_before := 0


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
	# A level-up card pick pauses the stage. This suite checks the sounds, so it
	# takes the first card whenever one opens.
	var card_picker := current_scene.get_node_or_null("Stage/Cards") as Cards
	if card_picker and card_picker.is_open():
		card_picker.pick(0)
	match phase:
		0:
			if tick == 1:
				first_id = current_scene.get_instance_id()
				setup()
				step_before = audio.count_of(&"step")
				land_before = audio.count_of(&"land")
				var title := current_scene.get_node("HUD/Title") as TitleScreen
				verify(audio.current_music == &"title_music" and audio.music_target == &"title_music", "the title screen starts the title music")
				verify((audio.get_node("Music") as AudioStreamPlayer).bus == &"Music", "music plays on the Music bus")
				# Title menu navigation and confirm go through the real methods.
				title._move(1)
				title._move(-1)
				verify(title.selected == 0, "Down and Up return to Enter the Hunt")
				verify(audio.count_of(&"menu_move") == 2, "moving the title menu plays the move sound")
				title._confirm()
				verify(audio.count_of(&"menu_confirm") == 1, "confirming Enter the Hunt plays the confirm sound")
				stage.max_deaths = 999
				stage.spawn_gap = 0.05
				stage.walk_between_waves = false  # Isolate the timed arena fixture.
				stage.wave_gap = 0.1
			elif tick == 2:
				verify(audio is GameAudio, "the scene has the Audio node")
				if audio == null:
					quit(1)
					return false
				verify(audio.IDS.size() == 21, "21 sounds are defined")
				verify(audio.SFX_IDS.size() == 19 and audio.MUSIC_IDS.size() == 2, "19 sound effects and 2 music loops are defined")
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
				var loops_ok := true
				for id in audio.MUSIC_IDS:
					var wav := audio.stream_for(id) as AudioStreamWAV
					if wav == null or wav.loop_mode != AudioStreamWAV.LOOP_FORWARD or wav.loop_begin != 0 or wav.loop_end <= 0:
						loops_ok = false
				verify(loops_ok, "both music loops are set to loop forward")
				var title_wav := audio.stream_for(&"title_music") as AudioStreamWAV
				var combat_wav := audio.stream_for(&"combat_music") as AudioStreamWAV
				verify(title_wav != null and title_wav.get_length() > 10.0, "the title loop is longer than ten seconds")
				verify(combat_wav != null and combat_wav.get_length() > 10.0, "the combat loop is longer than ten seconds")
				verify(AudioServer.get_bus_index(&"SFX") >= 0 and AudioServer.get_bus_send(AudioServer.get_bus_index(&"SFX")) == &"Master", "the SFX bus sends to Master")
				var music_bus := AudioServer.get_bus_index(&"Music")
				verify(music_bus >= 0 and AudioServer.get_bus_send(music_bus) == &"Master", "the Music bus sends to Master")
				verify(absf(AudioServer.get_bus_volume_db(music_bus) - GameAudio.MUSIC_BUS_DB) < 0.05, "the Music bus sits at its mix level")
				verify(not audio.play(&"title_music"), "play() refuses a music id")
				verify(audio.current_music == &"combat_music" and audio.music_target == &"combat_music", "starting the run switches to the combat music")
				verify(audio.count_of(&"wave") == 1, "wave 1 plays the wave sound when the run starts")
				verify(audio.count_of(&"hit") == 0, "no hit sound before any hit")
				verify(audio.count_of(&"upgrade") == 0, "no upgrade sound before any buy")
				# The Settings card makes its own move and back sounds.
				var settings := current_scene.get_node("HUD/SettingsMenu") as SettingsMenu
				settings.open()
				settings._move(1)
				settings.close()
				verify(audio.count_of(&"menu_move") == 3, "moving the Settings card plays the move sound")
				verify(audio.count_of(&"menu_back") == 1, "closing the Settings card plays the back sound")
			elif tick >= 3:
				freeze_enemies()
				match tick:
					3:
						verify(stage.enemies.size() >= 1, "wave 1 has an enemy")
						if stage.enemies.is_empty():
							return false
						enemy = stage.enemies[0]
						# Movement hooks: a light contact is a step, a hard one a landing.
						actor.ground_contact.emit(actor.global_position, 0.18)
						actor.ground_contact.emit(actor.global_position, 0.8)
						# Respawn hook.
						(actor.get_node("Respawn") as Respawn).respawned.emit()
						# Enemy telegraph and melee swing hooks on the first grunt.
						enemy.state_changed.emit(Enemy.State.TELEGRAPH, Enemy.State.AGGRO)
						enemy.attacked.emit(enemy.global_position)
						# Move the enemy in one tick and swing on the next, so the
						# physics space sees the new body position first.
						enemy.global_position = actor.global_position + Vector3(1.6, 0.2, 0.0)
						actor.direction = Vector3.RIGHT
					4:
						verify(audio.count_of(&"step") == step_before + 1, "a light ground contact plays the step sound")
						verify(audio.count_of(&"land") == land_before + 1, "a hard landing plays the land sound")
						verify(audio.count_of(&"respawn") == 1, "a respawn plays the respawn sound")
						verify(audio.count_of(&"enemy_windup") == 1, "an enemy telegraph plays the wind-up sound")
						verify(audio.count_of(&"enemy_swing") == 1 and audio.count_of(&"bolt_fire") == 0, "a melee enemy attack plays the swing sound, not the bolt sound")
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
				verify(audio.count_of(&"enemy_windup") == 12, "every enemy and boss telegraph plays the wind-up sound")
				verify(audio.count_of(&"enemy_swing") == 11, "each melee attack plays the enemy swing sound")
				verify(audio.count_of(&"bolt_fire") == 2, "each ranged attack plays the bolt sound")
				verify(audio.count_of(&"win") == 1, "a won stage plays the win sound")
				verify(audio.count_of(&"loss") == 0, "a won stage plays no loss sound")
				verify(audio.count_of(&"wave") == 4, "three waves and the boss entrance play the wave sound")
				verify(audio.music_target == &"", "the run music fades out at the win")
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
				# Fire each enemy's telegraph and attack signals before the kill,
				# so the hook counts cover every spawned enemy.
				e.state_changed.emit(Enemy.State.TELEGRAPH, Enemy.State.AGGRO)
				e.attacked.emit(e.global_position)
				e.health.kill()
			if stage.boss != null and is_instance_valid(stage.boss) and stage.boss.health != null and not stage.boss.health.is_dead:
				# Same hooks for the boss: one swipe swing and one fire-pool cast.
				var boss: Boss = stage.boss
				boss.set_physics_process(false)
				boss.telegraph_started.emit(&"swipe")
				boss.attacked.emit(&"swipe")
				boss.attacked.emit(&"fire-pools")
				boss.health.kill()
		2:
			if current_scene.get_instance_id() == first_id:
				return false
			t += 1
			if t == 1:
				setup()
				stage.max_deaths = 1
				verify(audio is GameAudio, "a loaded scene has its own Audio node")
				verify(audio.current_music == &"combat_music", "a reloaded scene in a live run starts the combat music")
				verify(audio.count_of(&"wave") == 1, "a loaded scene plays the wave sound once")
				verify(audio.count_of(&"win") == 0 and audio.count_of(&"loss") == 0, "a loaded scene starts with no result sound")
				verify(counts_before == 4, "the previous scene played a wave sound per wave and for the boss")
			elif t == 2:
				var game := current_scene.get_node("GameState") as GameState
				var pause_menu := current_scene.get_node("HUD/PauseMenu") as PauseMenu
				var moves := audio.count_of(&"menu_move")
				var confirms := audio.count_of(&"menu_confirm")
				var backs := audio.count_of(&"menu_back")
				game.set_paused(true)
				verify(pause_menu.is_open(), "the pause menu opens")
				verify(audio.current_music == &"combat_music" and (audio.get_node("Music") as AudioStreamPlayer).playing, "the combat music keeps playing while paused")
				pause_menu._move(1)
				verify(audio.count_of(&"menu_move") == moves + 1, "moving the pause menu plays the move sound")
				pause_menu._activate()
				verify(pause_menu.panel == "stats" and audio.count_of(&"menu_confirm") == confirms + 1, "opening a pause sheet plays the confirm sound")
				verify(pause_menu.handle_back() and pause_menu.panel == "" and audio.count_of(&"menu_back") == backs + 1, "closing a pause sheet plays the back sound")
				game.set_paused(false)
				verify(not pause_menu.is_open() and audio.count_of(&"menu_back") == backs + 2, "resuming from the pause menu plays the back sound")
			elif t == 3:
				actor.health.kill()
			elif t == 4:
				verify(stage.state == Stage.LOST, "the last down loses the stage")
				verify(audio.count_of(&"down") == 1, "the down plays the down sound")
				verify(audio.count_of(&"loss") == 1, "a lost stage plays the loss sound")
				verify(audio.count_of(&"win") == 0, "a lost stage plays no win sound")
				verify(audio.music_target == &"", "the run music fades out at the loss")
				preload("res://tests/finish_run.gd").finish(self, bool(missed))
	return false
