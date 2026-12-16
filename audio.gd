class_name GameAudio
extends Node

## Plays the sound of Stage 01: gameplay swings, hits, kills, hurt, downs,
## movement, enemy wind-ups and shots, upgrades, wave starts, wins and losses;
## menu sounds; and the title and combat music loops. Every sound is a WAV file
## under `res://audio`, built by `tools/build_audio.py`.
##
## It only listens to signals the gameplay components already emit, so
## gameplay never waits on audio. It expects the player at `../Dabik` (`Attack`,
## `Health`, `Respawn` and its `ground_contact` signal), the `../Stage` node and
## its `Upgrades` child, `../GameState` and the `../HUD/Title` node; each
## missing piece just turns off the sounds or music that need it.
##
## Music plays on the `Music` bus and sound effects on the `SFX` bus; both send
## to `Master`, so the Settings volume row and its mute still control
## everything. The node keeps processing while the tree is paused, so music
## continues under the title, Settings card and pause menu instead of stopping.
## Combat music drops in volume while paused and fades out when the run ends.

## A sound effect was played. `id` is one of `SFX_IDS`.
signal played(id: StringName)

## Sound effects. Every one is a one-shot stream.
const SFX_IDS: Array[StringName] = [
	&"swing_light",
	&"swing_heavy",
	&"hit",
	&"kill",
	&"hurt",
	&"down",
	&"upgrade",
	&"wave",
	&"win",
	&"loss",
	&"step",
	&"land",
	&"respawn",
	&"enemy_windup",
	&"enemy_swing",
	&"bolt_fire",
	&"menu_move",
	&"menu_confirm",
	&"menu_back",
]
## Music loops.
const MUSIC_IDS: Array[StringName] = [
	&"title_music",
	&"combat_music",
]
## Every sound this node owns, effects first and then music.
const IDS: Array[StringName] = [
	&"swing_light",
	&"swing_heavy",
	&"hit",
	&"kill",
	&"hurt",
	&"down",
	&"upgrade",
	&"wave",
	&"win",
	&"loss",
	&"step",
	&"land",
	&"respawn",
	&"enemy_windup",
	&"enemy_swing",
	&"bolt_fire",
	&"menu_move",
	&"menu_confirm",
	&"menu_back",
	&"title_music",
	&"combat_music",
]
## File of each sound effect.
const SFX_PATHS := {
	&"swing_light": "res://audio/sfx/swing_light.wav",
	&"swing_heavy": "res://audio/sfx/swing_heavy.wav",
	&"hit": "res://audio/sfx/hit.wav",
	&"kill": "res://audio/sfx/kill.wav",
	&"hurt": "res://audio/sfx/hurt.wav",
	&"down": "res://audio/sfx/down.wav",
	&"upgrade": "res://audio/sfx/upgrade.wav",
	&"wave": "res://audio/sfx/wave.wav",
	&"win": "res://audio/sfx/win.wav",
	&"loss": "res://audio/sfx/loss.wav",
	&"step": "res://audio/sfx/step.wav",
	&"land": "res://audio/sfx/land.wav",
	&"respawn": "res://audio/sfx/respawn.wav",
	&"enemy_windup": "res://audio/sfx/enemy_windup.wav",
	&"enemy_swing": "res://audio/sfx/enemy_swing.wav",
	&"bolt_fire": "res://audio/sfx/bolt_fire.wav",
	&"menu_move": "res://audio/sfx/menu_move.wav",
	&"menu_confirm": "res://audio/sfx/menu_confirm.wav",
	&"menu_back": "res://audio/sfx/menu_back.wav",
}
## File of each music loop.
const MUSIC_PATHS := {
	&"title_music": "res://audio/music/title_music.wav",
	&"combat_music": "res://audio/music/combat_music.wav",
}
## Per-sound trim in dB, applied on top of the SFX bus. Quiet steps and menu
## ticks sit under the combat hits; the full-scale level stays on the bus.
const SFX_GAIN_DB := {
	&"swing_light": -5.0,
	&"swing_heavy": -4.0,
	&"hit": -3.0,
	&"kill": -2.0,
	&"hurt": -2.0,
	&"down": -1.0,
	&"upgrade": -2.0,
	&"wave": -2.0,
	&"win": -1.0,
	&"loss": -1.0,
	&"step": -14.0,
	&"land": -6.0,
	&"respawn": -4.0,
	&"enemy_windup": -7.0,
	&"enemy_swing": -6.0,
	&"bolt_fire": -4.0,
	&"menu_move": -10.0,
	&"menu_confirm": -6.0,
	&"menu_back": -7.0,
}
## Bus names. Both buses are created at ready when the scene does not have them.
const SFX_BUS := &"SFX"
const MUSIC_BUS := &"Music"
## Music bus level under the SFX bus.
const MUSIC_BUS_DB := -7.0
## Per-loop trim before the Music bus. The title pad is dense and measures
## about 7 dB louder than the combat loop at the same peak, so it sits lower.
const MUSIC_TRACK_DB := {
	&"title_music": -6.0,
	&"combat_music": 0.0,
}
## Players used in turn, so several sounds in one frame all play.
const VOICES := 10
## Seconds a music loop takes to fade up from silence.
const MUSIC_FADE_IN := 0.6
## Seconds a music loop takes to fade out at the end of a run.
const MUSIC_FADE_OUT := 0.5
## Lower music gain while the game stays paused, so menu sounds stay clear.
const PAUSED_MUSIC_GAIN := 0.35
## How fast the paused gain moves to its target, in gain units per second.
const DUCK_SPEED := 3.0

## Stream of each sound id, loaded once at ready.
var streams := {}
## How many times each sound effect was played since the scene loaded.
var counts := {}
## Music that is loaded in the music player right now. Empty when stopped.
var current_music: StringName = &""
## Music that should play. Empty while the end-of-run fade-out runs.
var music_target: StringName = &""

var _players: Array[AudioStreamPlayer] = []
var _next := 0
var _music_player: AudioStreamPlayer
var _game: GameState
var _stage: Stage
var _music_fade := 0.0
var _duck := 1.0
var _duck_target := 1.0


func _ready() -> void:
	# Music keeps playing under the paused title, pause menu and Settings card.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses()
	_build_streams()
	_build_players()
	var actor := get_node_or_null("../Dabik")
	if actor:
		var attack_node := actor.get_node_or_null("Attack") as Attack
		if attack_node:
			attack_node.swung.connect(_on_swung)
			attack_node.hit_landed.connect(_on_hit_landed)
		var health_node := actor.get_node_or_null("Health") as Health
		if health_node:
			health_node.damaged.connect(_on_player_damaged)
		var respawn_node := actor.get_node_or_null("Respawn") as Respawn
		if respawn_node:
			respawn_node.death_started.connect(_on_player_down)
			respawn_node.respawned.connect(_on_respawned)
		if actor.has_signal(&"ground_contact"):
			actor.connect(&"ground_contact", _on_ground_contact)
	_stage = get_node_or_null("../Stage") as Stage
	if _stage:
		_stage.wave_started.connect(_on_wave_started)
		_stage.enemy_killed.connect(_on_enemy_killed)
		_stage.enemy_spawned.connect(_on_enemy_spawned)
		_stage.finished.connect(_on_finished)
		_stage.boss_started.connect(_on_boss_started)
		var upgrades_node := _stage.get_node_or_null("Upgrades") as Upgrades
		if upgrades_node:
			upgrades_node.bought.connect(_on_bought)
	_game = get_node_or_null("../GameState") as GameState
	if _game:
		_game.paused_changed.connect(_on_paused_changed)
	if _game and not _game.at_title:
		play_music(&"combat_music")
	else:
		play_music(&"title_music")


func _process(delta: float) -> void:
	_duck = move_toward(_duck, _duck_target, DUCK_SPEED * delta)
	if _music_player == null or not _music_player.playing:
		return
	if music_target == &"":
		_music_fade = maxf(0.0, _music_fade - delta / MUSIC_FADE_OUT)
		if _music_fade <= 0.0:
			_music_player.stop()
			current_music = &""
	else:
		_music_fade = minf(1.0, _music_fade + delta / MUSIC_FADE_IN)
	var level := _music_fade * _duck
	_music_player.volume_db = float(MUSIC_TRACK_DB.get(current_music, 0.0)) + linear_to_db(maxf(level, 0.0001))


## Plays the sound effect `id`. Returns false for an unknown id, a music id or
## when no stream is loaded.
func play(id: StringName) -> bool:
	if not SFX_IDS.has(id) or not streams.has(id) or _players.is_empty():
		return false
	var player := _players[_next % _players.size()]
	_next += 1
	player.stream = streams[id]
	player.volume_db = float(SFX_GAIN_DB.get(id, 0.0))
	player.play()
	counts[id] = int(counts.get(id, 0)) + 1
	played.emit(id)
	return true


## Starts music loop `id`, fading it up from silence. Returns false for an
## unknown id or a missing stream.
func play_music(id: StringName) -> bool:
	if not MUSIC_IDS.has(id) or not streams.has(id) or _music_player == null:
		return false
	if current_music == id and music_target == id and _music_player.playing:
		return true
	music_target = id
	current_music = id
	_music_fade = 0.0
	_music_player.stream = streams[id]
	_music_player.volume_db = float(MUSIC_TRACK_DB.get(id, 0.0)) - 80.0
	_music_player.play()
	return true


## Stops the music at once, with no fade.
func stop_music() -> void:
	if _music_player:
		_music_player.stop()
	current_music = &""
	music_target = &""
	_music_fade = 0.0


## Current linear music level, 0 to 1, after fade and pause ducking.
func music_level() -> float:
	if _music_player == null or not _music_player.playing:
		return 0.0
	return clampf(db_to_linear(_music_player.volume_db), 0.0, 1.0)


## Stream of `id`, or null when the id is unknown.
func stream_for(id: StringName) -> AudioStream:
	return streams.get(id) as AudioStream


## How many times `id` was played since the scene loaded.
func count_of(id: StringName) -> int:
	return int(counts.get(id, 0))


func _on_swung(_origin: Vector3, _toward: Vector3, heavy: bool) -> void:
	play(&"swing_heavy" if heavy else &"swing_light")


func _on_hit_landed(_target: Node, _damage: float, _at: Vector3) -> void:
	play(&"hit")


func _on_player_damaged(_amount: float, _source: Node, _knockback: Vector3) -> void:
	play(&"hurt")


func _on_player_down() -> void:
	play(&"down")


func _on_respawned() -> void:
	if _stage and _stage.state == Stage.RUNNING:
		play(&"respawn")


func _on_ground_contact(_at: Vector3, strength: float) -> void:
	if _stage and _stage.state != Stage.RUNNING:
		return
	play(&"land" if strength > 0.25 else &"step")


func _on_wave_started(_index: int, _total: int, _count: int) -> void:
	play(&"wave")


func _on_enemy_killed(_kills: int) -> void:
	play(&"kill")


func _on_enemy_spawned(enemy: Enemy) -> void:
	if enemy == null:
		return
	enemy.state_changed.connect(_on_enemy_state_changed.bind(enemy))
	enemy.attacked.connect(_on_enemy_attacked.bind(enemy))


func _on_enemy_state_changed(state: int, _previous: int, enemy: Enemy) -> void:
	if not is_instance_valid(enemy):
		return
	if state == Enemy.State.TELEGRAPH:
		play(&"enemy_windup")


func _on_enemy_attacked(_at: Vector3, enemy: Enemy) -> void:
	if not is_instance_valid(enemy):
		return
	if enemy.role == Enemy.Role.RANGED:
		play(&"bolt_fire")
	else:
		play(&"enemy_swing")


func _on_bought(_id: StringName, _level: int) -> void:
	play(&"upgrade")


func _on_boss_started(boss: Boss) -> void:
	play(&"wave")
	if boss == null:
		return
	boss.telegraph_started.connect(_on_boss_telegraph)
	boss.attacked.connect(_on_boss_attacked)


func _on_boss_telegraph(_attack: StringName) -> void:
	play(&"enemy_windup")


func _on_boss_attacked(attack: StringName) -> void:
	play(&"bolt_fire" if attack == &"fire-pools" else &"enemy_swing")


func _on_finished(won: bool) -> void:
	play(&"win" if won else &"loss")
	# Fade the run music out under the result sting. The reload or next run
	# picks the next loop.
	if _music_player and _music_player.playing:
		music_target = &""


func _on_paused_changed(paused: bool) -> void:
	if _game == null:
		return
	if _game.at_title:
		_duck_target = 1.0
		return
	if paused:
		_duck_target = PAUSED_MUSIC_GAIN
		return
	_duck_target = 1.0
	# Starting from the title pauses the tree, so the first unpause marks the
	# run start. Swap the title loop for the combat loop.
	if current_music == &"title_music" and _game.begun:
		play_music(&"combat_music")


func _build_streams() -> void:
	streams.clear()
	for id in SFX_IDS:
		var path: String = SFX_PATHS[id]
		var stream := load(path) as AudioStream
		if stream:
			streams[id] = stream
	for id in MUSIC_IDS:
		var path: String = MUSIC_PATHS[id]
		var loaded := load(path) as AudioStreamWAV
		if loaded == null:
			continue
		var looped := loaded.duplicate() as AudioStreamWAV
		looped.loop_mode = AudioStreamWAV.LOOP_FORWARD
		looped.loop_begin = 0
		looped.loop_end = int(round(looped.get_length() * float(looped.mix_rate)))
		streams[id] = looped


func _build_players() -> void:
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		player.name = "Voice%d" % (i + 1)
		player.bus = SFX_BUS
		add_child(player)
		_players.append(player)
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "Music"
	_music_player.bus = MUSIC_BUS
	add_child(_music_player)


func _ensure_buses() -> void:
	_ensure_bus(SFX_BUS, 0.0)
	_ensure_bus(MUSIC_BUS, MUSIC_BUS_DB)


func _ensure_bus(bus_name: StringName, volume_db: float) -> void:
	var index := AudioServer.get_bus_index(bus_name)
	if index == -1:
		AudioServer.add_bus()
		index = AudioServer.bus_count - 1
		AudioServer.set_bus_name(index, bus_name)
		AudioServer.set_bus_send(index, &"Master")
	AudioServer.set_bus_volume_db(index, volume_db)
