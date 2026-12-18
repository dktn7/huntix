class_name Boss
extends CharacterBody3D

## VRAEL, the City Breach boss, adapted from the legacy `ZoneManager` config and
## `BossEncounter`. The stage spawns him after wave 3 clears. He has 600 HP and
## two phases, split at 60% HP.
##
## - Phase 1: Flame Charge (straight dash along the lane, 44 damage, 1.0 s
##   telegraph, 0.45 s recover) and Swipe (melee arc, 36 damage, 0.6 s
##   telegraph, 0.38 s recover), alternating.
## - Phase 2: Fire Pools (drops three pools around the player, 0.85 s
##   telegraph, 0.55 s recover) and Flame Charge+ (faster, 52 damage, 0.65 s
##   telegraph, 0.4 s recover), alternating.
##
## The boss does not use `EnemyDirector` tokens or slots: he walks straight at
## the player and keeps his own attack timer. He does not stagger. His body is
## the billboard sheet in `art/enemies/vrael-sheet.json`, one row per beat of the
## fight: idle and run while he closes, telegraph for the swipe, charge_windup
## for either dash, charge_active while he is moving through it, pool_spawn when
## he opens the fire pools, then recover and dead. He ignores Decoy taunts and
## always targets Dabik. A short freeze and a white flash mark the phase change.
##
## `Health` on the body takes the player's hits, `Phase` drives the HUD boss
## bar, and `Stage` listens to `health.died` for the zone clear.

## The boss moved to phase 2.
signal phase_changed(phase: int)
## A new attack started its wind-up. `attack` is the attack key.
signal telegraph_started(attack: StringName)
## An attack fired. `attack` is the attack key.
signal attacked(attack: StringName)
signal charge_ended(start: Vector3, end: Vector3)

## Behaviour state.
enum State { IDLE, TELEGRAPH, CHARGE, RECOVER, DEAD }

const DISPLAY_NAME := "VRAEL"
const DISPLAY_TITLE := "FIRE BRUISER"
## HP fraction where phase 2 starts.
const PHASE_TWO_AT := 0.6
## Playfield the boss stays inside, in x and z.
var bounds := Rect2(-14.2, -3.4, 28.4, 6.8)
## Swipe numbers (legacy `swipe`).
const SWIPE_TELEGRAPH := 0.6
const SWIPE_RECOVER := 0.38
const SWIPE_DAMAGE := 36.0
const SWIPE_RADIUS := 2.3
const SWIPE_PUSH := 2.5
## Flame Charge numbers (legacy `flame-charge`).
const CHARGE_TELEGRAPH := 1.0
const CHARGE_RECOVER := 0.45
const CHARGE_DAMAGE := 44.0
const CHARGE_SPEED := 15.0
const CHARGE_TIME := 0.55
const CHARGE_RADIUS := 1.3
const CHARGE_PUSH := 3.8
## Fire Pools numbers (legacy `fire-pools`).
const POOL_TELEGRAPH := 0.85
const POOL_RECOVER := 0.55
const POOL_OFFSET := 2.2
## Flame Charge+ numbers (legacy `flame-charge-plus`).
const CHARGE_PLUS_TELEGRAPH := 0.65
const CHARGE_PLUS_RECOVER := 0.4
const CHARGE_PLUS_DAMAGE := 52.0
const CHARGE_PLUS_SPEED := 18.0
const CHARGE_PLUS_TIME := 0.5
const CHARGE_PLUS_PUSH := 4.0
## Seconds the boss stands still when phase 2 begins.
const PHASE_FREEZE := 0.55
const PHASE_SPEED := 0.4
var _prior_speed := -1.0

## Walking speed in units per second.
@export var move_speed := 1.6
## Seconds of idle before an attack in phase 1.
@export var idle_phase_one := 0.9
## Seconds of idle before an attack in phase 2.
@export var idle_phase_two := 0.7
## Grid sheet the body is drawn from.
@export var sheet_texture: Texture2D
## The sheet's manifest, written by `tools/build_enemy_sheets.gd`.
@export var sheet_data := ""
## Damage multiplier from the zone curve. 1.0 at zone 1.
@export var damage_mult := 1.0
## Essence paid when the boss dies (legacy boss value).
@export var essence_reward := 200
## XP paid when the boss dies (legacy boss value).
@export var xp_reward := 500

## Team name. `Attack` skips bodies that share the owner's team.
var team := "enemy"
## True while the boss can act. `Attack` reads this.
var alive := true
## Archetype name for stage checks.
var kind := &"boss"
## Flat unit vector toward the target.
var direction := Vector3.LEFT
## Current phase, 1 or 2.
var phase := 1
## Current behaviour state.
var state: State = State.IDLE
## Seconds in the current state.
var state_time := 0.0
## Attack key of the current or last attack.
var attack_name: StringName = &""
## Node the boss walks to.
var target: Node3D
## Stage that owns the fight.
var stage: Stage

var _idle_left := 0.9
var _timer := 0.0
var _attack_index := 0
var _charge_start := Vector3.ZERO
var _charge_dir := Vector3.LEFT
var _charge_left := 0.0
var _charge_hit := false
var _charge_damage := CHARGE_DAMAGE
var _charge_push := CHARGE_PUSH
var _charge_recover := CHARGE_RECOVER
var _freeze_left := 0.0
var _pop := 0.0
var _flash := 0.0
var _base_scale := Vector3.ONE
## Height of the sprite's centre above the road, half a cell, so it stands on the
## road exactly as the enemy bodies do.
var _base_height := 0.0
## Row the sprite is showing, so a row is only restarted when it changes.
var _anim := ""

@onready var health: Health = $Health
@onready var body: AnimatedSprite3D = $Body
@onready var shape: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	_build_frames()
	_idle_left = idle_phase_one
	if body:
		_base_scale = body.scale
		_base_height = body.position.y
	if health:
		health.damaged.connect(_on_damaged)
	_glow_off()


func _physics_process(delta: float) -> void:
	if not alive or health == null or health.is_dead:
		return
	if stage != null and stage.state != Stage.RUNNING:
		return
	state_time += delta
	if body:
		_pop = maxf(0.0, _pop - delta * 1.6)
		_flash = maxf(0.0, _flash - delta)
	if _freeze_left > 0.0:
		# Phase change beat: stand still, aura white.
		_freeze_left = maxf(0.0, _freeze_left - delta / PHASE_SPEED)
		_apply_pop()
		if _freeze_left == 0.0:
			_restore_speed()
			_play("idle")
			_glow_off()
		return
	if phase == 1 and health.ratio() <= PHASE_TWO_AT:
		_enter_phase_two()
		return
	match state:
		State.IDLE:
			_tick_idle(delta)
		State.TELEGRAPH:
			_tick_telegraph(delta)
		State.CHARGE:
			_tick_charge(delta)
		State.RECOVER:
			_timer -= delta
			SpriteSheet.cue(body, _motion_key(), true, state_time / maxf(state_time + _timer, 0.01))
			_apply_pop()
			if _timer <= 0.0:
				_glow_off()
				_set_state(State.IDLE)
				_idle_left = idle_phase_one if phase == 1 else idle_phase_two
		_:
			pass


## Ends the boss: stops acting and hides the body.
func dismiss() -> void:
	_restore_speed()
	alive = false
	state = State.DEAD
	_glow_off()
	if body:
		body.visible = false
	if shape:
		shape.set_deferred("disabled", true)


func _tick_idle(delta: float) -> void:
	if not _target_alive():
		_apply_pop()
		return
	_face_target()
	# Walk to just outside swipe reach, then wait for the attack timer.
	var gap := _flat_gap(target.global_position)
	if gap > 2.0:
		var step := direction * move_speed * delta
		_move_flat(global_position + step)
	_play("run" if gap > 2.0 else "idle")
	_idle_left -= delta
	_apply_pop()
	if _idle_left <= 0.0:
		_begin_attack()


func _begin_attack() -> void:
	var options: Array[StringName] = []
	if phase == 1:
		options.append(&"flame-charge")
		options.append(&"swipe")
	else:
		options.append(&"fire-pools")
		options.append(&"flame-charge-plus")
	attack_name = options[_attack_index % options.size()]
	_attack_index += 1
	_face_target()
	_set_state(State.TELEGRAPH)
	match attack_name:
		&"swipe":
			_timer = SWIPE_TELEGRAPH
		&"flame-charge":
			_timer = CHARGE_TELEGRAPH
		&"fire-pools":
			_timer = POOL_TELEGRAPH
		&"flame-charge-plus":
			_timer = CHARGE_PLUS_TELEGRAPH
	_glow(Color(1.0, 0.5, 0.12), 0.8)
	_pop = 0.12
	telegraph_started.emit(attack_name)


func _tick_telegraph(delta: float) -> void:
	_timer -= delta
	_face_target()
	# Build the glow through the wind-up so the attack reads at a glance.
	var span := maxf(_telegraph_span(), 0.01)
	var p := clampf(1.0 - _timer / span, 0.0, 1.0)
	if body:
		SpriteSheet.cue(body, _motion_key(), false, p)
		# The wind-up brightens the body itself: the sheet has no emission, so the
		# sprite's modulate carries the glow from deep ember to white-hot.
		body.modulate = _glow_tint(p)
	_apply_pop()
	if _timer <= 0.0:
		_fire_attack()


func _telegraph_span() -> float:
	match attack_name:
		&"swipe":
			return SWIPE_TELEGRAPH
		&"flame-charge":
			return CHARGE_TELEGRAPH
		&"fire-pools":
			return POOL_TELEGRAPH
		&"flame-charge-plus":
			return CHARGE_PLUS_TELEGRAPH
	return 0.6


func _fire_attack() -> void:
	if _motion_key() != &"charge":
		SpriteSheet.cue(body, _motion_key(), true, 0.0)
	attacked.emit(attack_name)
	match attack_name:
		&"swipe":
			_glow_off()
			if _target_alive() and _flat_gap(target.global_position) <= SWIPE_RADIUS:
				_hit_player(SWIPE_DAMAGE, direction * SWIPE_PUSH)
			_pop = 0.14
			_set_state(State.RECOVER)
			_timer = SWIPE_RECOVER
		&"fire-pools":
			_glow(Color(1.0, 0.72, 0.3), 1.2)
			_drop_pools()
			_pop = 0.16
			_set_state(State.RECOVER)
			_timer = POOL_RECOVER
		&"flame-charge":
			_start_charge(CHARGE_SPEED, CHARGE_TIME, CHARGE_DAMAGE, CHARGE_PUSH, CHARGE_RECOVER)
		&"flame-charge-plus":
			_start_charge(CHARGE_PLUS_SPEED, CHARGE_PLUS_TIME, CHARGE_PLUS_DAMAGE, CHARGE_PLUS_PUSH, CHARGE_PLUS_RECOVER)


func _start_charge(speed: float, time: float, damage: float, push: float, recover: float) -> void:
	_charge_start = global_position
	_charge_dir = direction
	_charge_left = time
	_charge_damage = damage
	_charge_push = push
	_charge_recover = recover
	_charge_speed = speed
	_charge_hit = false
	_glow(Color(1.0, 0.35, 0.08), 1.6)
	_pop = 0.2
	_set_state(State.CHARGE)


var _charge_speed := CHARGE_SPEED


func _tick_charge(delta: float) -> void:
	_charge_left -= delta
	var before := global_position
	_move_flat(global_position + _charge_dir * _charge_speed * delta)
	# End the dash at the arena edge or when its time runs out.
	var stopped := _charge_left <= 0.0 or before.distance_to(global_position) < _charge_speed * delta * 0.5
	if not _charge_hit and _target_alive() and _flat_gap(target.global_position) <= CHARGE_RADIUS:
		_charge_hit = _hit_player(_charge_damage, _charge_dir * _charge_push) or _charge_hit
	_apply_pop()
	if stopped:
		charge_ended.emit(_charge_start,global_position)
		_glow_off()
		_set_state(State.RECOVER)
		_timer = _charge_recover


func _drop_pools() -> void:
	if stage == null:
		return
	var center := target.global_position if target != null else global_position
	var holder := stage.get_parent()
	if holder == null:
		return
	for offset in [-POOL_OFFSET, 0.0, POOL_OFFSET]:
		var pool := FirePool.new()
		pool.setup(self, stage)
		pool.damage_mult = damage_mult
		holder.add_child(pool)
		pool.global_position = Vector3(
			clampf(center.x + offset, bounds.position.x, bounds.end.x),
			0.05,
			clampf(center.z, bounds.position.y, bounds.end.y))


func _enter_phase_two() -> void:
	phase = 2
	_attack_index = 0
	_freeze_left = PHASE_FREEZE
	_flash = PHASE_FREEZE
	_pop = 0.0
	_prior_speed = Engine.time_scale
	Engine.time_scale = _prior_speed * PHASE_SPEED
	_set_state(State.IDLE)
	_idle_left = idle_phase_two
	if body:
		SpriteSheet.pose(body,"pool_spawn",2)
		body.modulate = Color(1.6,1.35,1.15)
	phase_changed.emit(2)


func transition_progress() -> float:
	return 1.0 - _freeze_left / PHASE_FREEZE


func _restore_speed() -> void:
	if _prior_speed >= 0.0:
		Engine.time_scale = _prior_speed
		_prior_speed = -1.0
	_freeze_left = 0.0


func _exit_tree():
	_restore_speed()


func _hit_player(damage: float, push: Vector3) -> bool:
	if target == null or not _target_alive():
		return false
	var health_node := target.get_node_or_null("Health") as Health
	if health_node == null or health_node.is_dead:
		return false
	return health_node.damage(damage * damage_mult, self, push)


func _target_alive() -> bool:
	if target == null or not is_instance_valid(target):
		return false
	var state_value = target.get("alive")
	return true if state_value == null else bool(state_value)


func _face_target() -> void:
	if target == null:
		return
	var to := target.global_position - global_position
	to.y = 0.0
	if to.length() > 0.01:
		direction = to.normalized()
		SpriteSheet.face(body, to.x)


func _move_flat(point: Vector3) -> void:
	global_position = Vector3(
		clampf(point.x, bounds.position.x, bounds.end.x),
		0.0,
		clampf(point.z, bounds.position.y, bounds.end.y))


func _flat_gap(point: Vector3) -> float:
	return Vector2(point.x - global_position.x, point.z - global_position.z).length()


func _set_state(next: State) -> void:
	state = next
	state_time = 0.0
	_play_for_state()


func _motion_key() -> StringName:
	return &"charge" if attack_name in [&"flame-charge", &"flame-charge-plus"] else attack_name


func _play_for_state() -> void:
	match state:
		State.TELEGRAPH, State.RECOVER:
			SpriteSheet.cue(body, _motion_key(), state == State.RECOVER, 0.0)
		State.CHARGE:
			_play("charge_active")
		State.DEAD:
			_play("dead")
		_:
			_play("idle")


## Plays a row, restarting it only when the row changes: a wind-up that replayed
## every frame would never leave its first frame.
func _play(anim: String) -> void:
	if body == null or body.sprite_frames == null:
		return
	if not body.sprite_frames.has_animation(anim):
		anim = "idle"
		if not body.sprite_frames.has_animation(anim):
			return
	if anim == _anim and body.is_playing():
		return
	_anim = anim
	body.play(anim)


func _apply_pop() -> void:
	if body == null:
		return
	var extra := 0.06 if state == State.TELEGRAPH else 0.0
	var grow := 1.0 + extra + _pop
	body.scale = _base_scale * grow
	# The sprite is centred on its cell, so a pop would push its boots under the
	# road; lift it by the same growth to keep the feet planted.
	body.position.y = _base_height * grow


## Builds the sheet's rows onto the sprite, from the same manifest the enemies
## read, so a row the build tool marked unusable is skipped here too.
func _build_frames() -> void:
	if body == null:
		return
	var frames := SpriteSheet.build(sheet_texture, sheet_data)
	if frames == null:
		return
	body.sprite_frames = frames
	body.play("idle")
	_anim = "idle"


func _glow(colour: Color, energy: float) -> void:
	if body == null:
		return
	body.modulate = _glow_tint(clampf(energy / 2.2, 0.0, 1.0), colour)


func _glow_off() -> void:
	if body == null:
		return
	body.modulate = Color.WHITE


## The colour a glow pushes the sprite toward. `amount` runs 0 to 1; the tint
## stays under white so the drawing's own colours still read through it.
func _glow_tint(amount: float, colour := Color(1.0, 0.5, 0.12)) -> Color:
	return Color.WHITE.lerp(colour, clampf(amount, 0.0, 1.0) * 0.55)


func _on_damaged(_amount: float, _source: Node, _knockback: Vector3) -> void:
	if not alive:
		return
	_flash = 0.1
	_pop = maxf(_pop, 0.07)


func _on_died(_source: Node) -> void:
	_restore_speed()
	alive = false
	state = State.DEAD
	# The body keeps its death row; the stage clears it from the scene.
	_glow_off()
	_play("dead")
	if shape:
		shape.set_deferred("disabled", true)
