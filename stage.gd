class_name Stage
extends Node

## Runs the stage as a short match: waves of enemies, a kill count, a clock and
## a win or a loss. Enemies are instanced from `brute_scene` and placed on the
## Marker3D children of this node. The player wins by clearing the last wave and
## loses when the down count reaches `max_deaths`.
##
## The stage starts by itself when the scene loads. A suite that needs an empty
## stage calls `stop()`. When a `Stats` child (`RunStats`) is present, the stage
## keeps a record of kills, downs, damage dealt, damage taken and time in it.
## When `Essence` and `Upgrades` children are present, each kill pays the
## reward of the enemy into the wallet and the upgrades spend it on the player.

## A wave began. `index` starts at 1.
signal wave_started(index: int, total: int, count: int)
## An enemy joined the fight.
signal enemy_spawned(enemy: Enemy)
## The kill count changed.
signal enemy_killed(kills: int)
## A value the HUD shows changed: wave, kills, time or downs.
signal changed
## The run ended. `won` is true for a cleared stage.
signal finished(won: bool)

const IDLE := "idle"
const RUNNING := "running"
const WON := "won"
const LOST := "lost"
## Enemies per wave, in order.
const WAVES := [2, 3, 4]
## Sum of WAVES.
const TOTAL := 9
## Spawn points used when this node has no Marker3D children.
const FALLBACK_POINTS := [
	Vector3(-11, 0.2, 1.6),
	Vector3(11, 0.2, 0.6),
	Vector3(-13, 0.2, -2.4),
	Vector3(13, 0.2, -1.8),
]

## Enemy scene to instantiate. One Brute per spawn.
@export var brute_scene: PackedScene
## Start the first wave when the scene loads.
@export var autostart := true
## Downs that end the run in a loss.
@export var max_deaths := 3
## Seconds between two spawns in the same wave.
@export var spawn_gap := 0.6
## Seconds between clearing a wave and the next one.
@export var wave_gap := 1.2

## IDLE, RUNNING, WON or LOST.
var state := IDLE
## Current wave, 1-based. 0 before the start.
var wave := 0
## Enemies killed in this run.
var kills := 0
## Times the player went down in this run.
var deaths := 0
## Run time in seconds. Stops when the run ends.
var elapsed := 0.0
## Live enemies.
var enemies: Array[Enemy] = []
## Player node the enemies walk to.
var player: Node3D
## Run record fed by this stage. Null when the scene has no `Stats` child.
var stats: RunStats
## Spendable essence of this run. Null when the scene has no `Essence` child.
var essence: Essence
## Upgrades bought with essence. Null when the scene has no `Upgrades` child.
var upgrades: Upgrades

var _queue: Array[Vector3] = []
var _spawn_timer := 0.0
var _gap_timer := 0.0
var _waiting_for_wave := false
var _shown_second := -1


func _ready() -> void:
	player = get_node_or_null("../Dabik") as Node3D
	stats = get_node_or_null("Stats") as RunStats
	essence = get_node_or_null("Essence") as Essence
	upgrades = get_node_or_null("Upgrades") as Upgrades
	var respawn := get_node_or_null("../Dabik/Respawn") as Respawn
	if respawn:
		respawn.death_started.connect(_on_player_down)
	var health := get_node_or_null("../Dabik/Health") as Health
	if health:
		health.damaged.connect(_on_player_damaged)
	if autostart:
		start()


## Begins the first wave. Does nothing when the run already started.
func start() -> void:
	if state != IDLE:
		return
	state = RUNNING
	wave = 0
	kills = 0
	deaths = 0
	elapsed = 0.0
	_shown_second = -1
	if upgrades:
		upgrades.reset()
	if essence:
		essence.reset()
	if stats:
		stats.reset()
	changed.emit()
	_next_wave()


## Stops the stage and removes its enemies, with no result. For tests.
func stop() -> void:
	if state == WON or state == LOST:
		return
	state = IDLE
	_waiting_for_wave = false
	_queue.clear()
	_clear_enemies()
	if upgrades:
		upgrades.reset()
	if essence:
		essence.reset()
	if stats:
		stats.reset()
	set_physics_process(false)
	changed.emit()


func _physics_process(dt: float) -> void:
	if state != RUNNING:
		return
	elapsed += dt
	if stats:
		stats.elapsed = elapsed
	if int(elapsed) != _shown_second:
		_shown_second = int(elapsed)
		changed.emit()
	if _waiting_for_wave:
		_gap_timer -= dt
		if _gap_timer <= 0.0:
			_waiting_for_wave = false
			_next_wave()
		return
	if not _queue.is_empty():
		_spawn_timer -= dt
		if _spawn_timer <= 0.0:
			_spawn(_queue.pop_front())
			_spawn_timer = spawn_gap


func _next_wave() -> void:
	wave += 1
	if wave > WAVES.size():
		_finish(true)
		return
	var points := _points()
	var count: int = WAVES[wave - 1]
	_queue.clear()
	for i in count:
		_queue.append(points[i % points.size()])
	_spawn_timer = 0.0
	wave_started.emit(wave, WAVES.size(), count)
	changed.emit()


func _spawn(point: Vector3) -> void:
	if brute_scene == null:
		return
	var enemy := brute_scene.instantiate() as Enemy
	if enemy == null:
		return
	# The enemy lives next to the player, so its default target path works.
	get_parent().add_child(enemy)
	enemy.global_position = point
	enemy.target = player
	enemy.activate(true)
	enemy.health.died.connect(_on_enemy_died.bind(enemy))
	# Only the player can hurt an enemy, so every enemy hit is damage dealt.
	enemy.health.damaged.connect(_on_enemy_damaged)
	enemies.append(enemy)
	enemy_spawned.emit(enemy)


func _on_enemy_died(_source: Node, enemy: Enemy) -> void:
	if not enemies.has(enemy):
		return
	enemies.erase(enemy)
	kills += 1
	if stats:
		stats.add_kill()
	var reward := enemy.essence_reward
	if reward > 0:
		if essence:
			essence.add(reward)
		if stats:
			stats.add_essence(reward)
	enemy_killed.emit(kills)
	# The placeholder body has no death pose. Hide it and free it at once.
	enemy.activate(false)
	enemy.queue_free()
	changed.emit()
	if enemies.is_empty() and _queue.is_empty() and state == RUNNING:
		if wave >= WAVES.size():
			_finish(true)
		else:
			_waiting_for_wave = true
			_gap_timer = wave_gap


func _on_player_down() -> void:
	if state != RUNNING:
		return
	deaths += 1
	if stats:
		stats.add_down()
	changed.emit()
	if deaths >= max_deaths:
		_finish(false)


func _on_enemy_damaged(amount: float, _source: Node, _knockback: Vector3) -> void:
	if stats and state == RUNNING:
		stats.add_damage_dealt(amount)


func _on_player_damaged(amount: float, _source: Node, _knockback: Vector3) -> void:
	if stats and state == RUNNING:
		stats.add_damage_taken(amount)


func _finish(won: bool) -> void:
	if state != RUNNING:
		return
	state = WON if won else LOST
	_waiting_for_wave = false
	_queue.clear()
	_clear_enemies()
	changed.emit()
	finished.emit(won)


func _clear_enemies() -> void:
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.activate(false)
			enemy.queue_free()
	enemies.clear()


func _points() -> Array:
	var found := []
	for child in get_children():
		if child is Marker3D:
			found.append((child as Marker3D).global_position)
	return found if not found.is_empty() else FALLBACK_POINTS
