class_name GameAudio
extends Node

## Plays a short sound for gameplay events: swings, hits, kills, hurt, downs,
## wave starts, upgrades, win and loss. It only listens to the signals the
## gameplay components already emit, so gameplay never waits on audio.
##
## No sound file exists yet, so each tone is generated once at ready as an
## in-memory `AudioStreamWAV`. A real sound file can replace a stream later
## without touching the connections. It expects the player at `../Dabik`
## (`Attack`, `Health`, `Respawn`), the `../Stage` node and its `Upgrades`
## child; each missing piece just turns off the sounds that need it.

## A sound was played. `id` is one of `IDS`.
signal played(id: StringName)

## Every sound this node can play.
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
]
## Sample rate of the generated tones.
const RATE := 22050
## Players used in turn, so two sounds in the same frame both play.
const VOICES := 8
## Recipe of each placeholder tone: start hertz, end hertz, seconds, wave shape,
## gain. The gain stays under 0.4 so the tones are quiet next to any real mix.
const TONES := {
	&"swing_light": [760.0, 420.0, 0.09, "sine", 0.30],
	&"swing_heavy": [420.0, 150.0, 0.20, "saw", 0.32],
	&"hit": [220.0, 80.0, 0.13, "square", 0.30],
	&"kill": [520.0, 1040.0, 0.18, "triangle", 0.32],
	&"hurt": [260.0, 110.0, 0.22, "saw", 0.34],
	&"down": [180.0, 50.0, 0.50, "saw", 0.36],
	&"upgrade": [520.0, 1040.0, 0.28, "triangle", 0.34],
	&"wave": [392.0, 392.0, 0.24, "square", 0.26],
	&"win": [523.0, 1046.0, 0.55, "triangle", 0.34],
	&"loss": [392.0, 131.0, 0.65, "saw", 0.34],
}

## Stream of each sound id, built once at ready.
var streams := {}
## How many times each sound was played since the scene loaded.
var counts := {}

var _players: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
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
	var stage_node := get_node_or_null("../Stage") as Stage
	if stage_node:
		stage_node.wave_started.connect(_on_wave_started)
		stage_node.enemy_killed.connect(_on_enemy_killed)
		stage_node.finished.connect(_on_finished)
		var upgrades_node := stage_node.get_node_or_null("Upgrades") as Upgrades
		if upgrades_node:
			upgrades_node.bought.connect(_on_bought)


## Plays the sound `id`. Returns false when the id has no stream.
func play(id: StringName) -> bool:
	if not streams.has(id) or _players.is_empty():
		return false
	var player := _players[_next % _players.size()]
	_next += 1
	player.stream = streams[id]
	player.play()
	counts[id] = int(counts.get(id, 0)) + 1
	played.emit(id)
	return true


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


func _on_wave_started(_index: int, _total: int, _count: int) -> void:
	play(&"wave")


func _on_enemy_killed(_kills: int) -> void:
	play(&"kill")


func _on_bought(_id: StringName, _level: int) -> void:
	play(&"upgrade")


func _on_finished(won: bool) -> void:
	play(&"win" if won else &"loss")


func _build_streams() -> void:
	streams.clear()
	for id in IDS:
		var recipe: Array = TONES[id]
		streams[id] = _tone(recipe[0], recipe[1], recipe[2], recipe[3], recipe[4])


func _build_players() -> void:
	for i in VOICES:
		var player := AudioStreamPlayer.new()
		player.name = "Voice%d" % (i + 1)
		add_child(player)
		_players.append(player)


func _tone(from: float, to: float, seconds: float, shape: String, gain: float) -> AudioStreamWAV:
	var count := maxi(1, int(seconds * RATE))
	var data := PackedByteArray()
	data.resize(count * 2)
	var phase := 0.0
	var attack := 0.004
	for i in count:
		var t := float(i) / RATE
		var k := float(i) / float(count - 1) if count > 1 else 0.0
		# Sweep the frequency from `from` to `to` over the length of the tone.
		phase += TAU * lerpf(from, to, k) / RATE
		var wave := _wave(phase, shape)
		# A short attack stops the click and a fall to zero ends the tone softly.
		var env := minf(t / attack, 1.0) * pow(1.0 - k, 1.6)
		var value := int(clampf(wave * gain * env, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, value)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = data
	return stream


func _wave(phase: float, shape: String) -> float:
	match shape:
		"square":
			return 1.0 if sin(phase) >= 0.0 else -1.0
		"saw":
			return fposmod(phase / TAU, 1.0) * 2.0 - 1.0
		"triangle":
			return 1.0 - 4.0 * absf(fposmod(phase / TAU + 0.25, 1.0) - 0.5)
		_:
			return sin(phase)
