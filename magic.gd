class_name Magic
extends Node

## Dabik's shadow magic: a mana pool and two spells, adapted from the legacy
## `HUNTER_CONFIGS.dabik` entry and `CombatController`.
##
## Mana starts at 120 and regenerates 8 per second while the stage runs. Every
## light dagger hit adds 5 mana, so aggressive play pays for casting.
##
## - Shadow Step (minor, 15 mana, 3.5 s cooldown): tap the spell key. Teleports
##   behind the nearest live enemy within 6 metres and strikes it for 30 damage.
## - Shadow Clone (advanced, 40 mana, 9 s cooldown): hold the spell key for
##   0.35 s and release. Unlocked at hunter level 3. Places a violet decoy that
##   taunts enemies for 3 seconds.
##
## The spell key is E on the keyboard and the right shoulder button (RB/R1) on a
## gamepad. The node expects the player as its parent with `Attack` and `Health`
## siblings, and `Stage` as the grandparent. Missing pieces just turn the matching
## spell off. `reset()` restores full mana, clears cooldowns and ends any clone.

## Mana changed: regeneration, a cast, a level-up refill or a reset.
signal mana_changed(current: float, maximum: float)
## A spell was cast. `id` is `&"step"` or `&"clone"`.
signal spell_cast(id: StringName)

## Spell ids.
const STEP := &"step"
const CLONE := &"clone"
## Mana at level 1.
const BASE_MAX_MANA := 120.0
## Extra maximum mana per hunter level above 1.
const LEVEL_MANA_BONUS := 20.0
## Mana restored per second while the stage runs.
const REGEN := 8.0
## Mana restored by a landed light attack with the starter weapon.
const LIGHT_HIT_MANA := 5.0
## Shadow Step numbers. `STEP_DAMAGE` is before the Umbral weapon buff.
const STEP_COST := 15.0
const STEP_COOLDOWN := 3.5
const STEP_DAMAGE := 30.0
const STEP_RANGE := 6.0
## Distance behind the target where Shadow Step lands.
const STEP_BEHIND := 1.25
## Shadow Clone numbers.
const CLONE_COST := 40.0
const CLONE_COOLDOWN := 9.0
const CLONE_DURATION := 3.0
const CLONE_LEVEL := 3
## Seconds the spell key must be held to cast Shadow Clone.
const HOLD_TIME := 0.35
## Push speed of the Shadow Step strike, low enough that grunts stagger.
const STEP_PUSH := 4.0
## Health restored by Shadow Step with the Soul Siphon card.
const SIPHON_HEAL := 8.0
## Extra seconds of taunt from the Lingering Shade card.
const CLONE_LONG_BONUS := 2.0
## Shadow Clone cooldown with the Veiled Shade card.
const CLONE_FAST_COOLDOWN := 5.0

## Current mana, between zero and `max_mana`.
var mana: float = BASE_MAX_MANA
## Maximum mana. Grows by 20 per level above 1.
var max_mana: float = BASE_MAX_MANA
## Seconds before Shadow Step is ready again.
var step_cooldown: float = 0.0
## Seconds before Shadow Clone is ready again.
var clone_cooldown: float = 0.0
## Seconds left on the live clone. Zero when no clone is out.
var clone_left: float = 0.0
## Live clone body, or null.
var decoy: Decoy
## True while Phantom Trail leaves a bleed zone on each Shadow Step.
var mod_trail := false
## True while Double Blink gives Shadow Step two charges.
var mod_double_blink := false
## True while Double Blink rank 2 gives Shadow Step three charges.
var mod_double_blink_rank2 := false
## True while Soul Siphon heals on each Shadow Step.
var mod_siphon := false
## True while Shadow Clone lasts longer (Lingering Shade).
var mod_clone_long := false
## True while Shadow Clone has a shorter cooldown (Veiled Shade).
var mod_clone_fast := false
## Phantom Trail numbers. Rank 2 raises both.
var trail_damage := 6.0
var trail_duration := 2.0
## Health restored by Shadow Step with Soul Siphon. Rank 2 doubles it.
var siphon_heal := SIPHON_HEAL
## Extra clone taunt seconds from Lingering Shade. Rank 2 doubles it.
var clone_long_bonus := CLONE_LONG_BONUS
## Clone cooldown with Veiled Shade. Rank 2 lowers it to 3 s.
var clone_fast_cooldown := CLONE_FAST_COOLDOWN
## Extra maximum mana from the Mana Shard card.
var bonus_mana := 0.0
## Shadow Step charges left before the cooldown starts.
var step_charges: int = 1
## Active weapon item. Starts as the unrolled Twin Curved Daggers.
var weapon: Dictionary = Weapons.starter_item()
## Mana restored by a landed light attack: weapon row mana plus Siphoning.
var light_hit_mana: float = LIGHT_HIT_MANA
## Shadow Step strike damage: 30 plus Umbral.
var step_damage: float = STEP_DAMAGE

var _step_bonus := 0.0

var actor: CharacterBody3D
var attack: Attack
var stage: Stage
var levels: Levels

var _taunted: Array = []
var _holding := false
var _hold := 0.0
var _light_swing := false


func _ready() -> void:
	actor = get_parent() as CharacterBody3D
	if actor:
		attack = actor.get_node_or_null("Attack") as Attack
	stage = get_node_or_null("../../Stage") as Stage
	levels = get_node_or_null("../../Stage/Levels") as Levels
	if attack:
		attack.swung.connect(_on_swung)
		attack.hit_landed.connect(_on_hit_landed)
	if levels:
		levels.leveled.connect(_on_leveled)
	_apply_weapon_stats()
	reset()


## Makes `item` the active weapon and updates light-hit mana, Shadow Step
## damage and clone cooldown buff from its stats, buffs and traits. Unknown
## items fall back to the starter weapon.
func set_weapon(item: Dictionary) -> void:
	if Weapons.effective(item).is_empty():
		weapon = Weapons.starter_item()
	else:
		weapon = Weapons.deserialize(Weapons.serialize(item))
	_apply_weapon_stats()


## Copy of the active weapon item.
func weapon_item() -> Dictionary:
	return weapon


func _apply_weapon_stats() -> void:
	var stats := Weapons.effective(weapon)
	if stats.is_empty():
		weapon = Weapons.starter_item()
		stats = Weapons.effective(weapon)
	light_hit_mana = float(stats["mana"])
	_step_bonus = float(stats["step_bonus"])
	step_damage = STEP_DAMAGE + _step_bonus


func _physics_process(delta: float) -> void:
	if stage and stage.state == Stage.IDLE:
		return
	_tick_timers(delta)
	# Mana only flows while the hunter is alive and the stage runs.
	if _running() and _actor_alive():
		_add_mana(REGEN * delta)
		_tick_input(delta)
	else:
		_holding = false
		_hold = 0.0


func _tick_timers(delta: float) -> void:
	if step_cooldown > 0.0:
		step_cooldown = maxf(0.0, step_cooldown - delta)
		if step_cooldown == 0.0:
			step_charges = max_step_charges()
			mana_changed.emit(mana, max_mana)
	if clone_cooldown > 0.0:
		clone_cooldown = maxf(0.0, clone_cooldown - delta)
	if decoy != null:
		clone_left = maxf(0.0, clone_left - delta)
		if clone_left <= 0.0:
			end_clone()


func _tick_input(delta: float) -> void:
	if Input.is_action_just_pressed("spell"):
		_holding = true
		_hold = 0.0
	if _holding and Input.is_action_pressed("spell"):
		_hold += delta
	if _holding and Input.is_action_just_released("spell"):
		_holding = false
		if _hold >= HOLD_TIME:
			cast(CLONE)
		else:
			cast(STEP)
		_hold = 0.0


## Restores full mana, clears both cooldowns and ends any live clone.
func reset() -> void:
	max_mana = BASE_MAX_MANA
	mana = max_mana
	step_cooldown = 0.0
	clone_cooldown = 0.0
	mod_trail = false
	mod_double_blink = false
	mod_double_blink_rank2 = false
	mod_siphon = false
	mod_clone_long = false
	mod_clone_fast = false
	trail_damage = 6.0
	trail_duration = 2.0
	siphon_heal = SIPHON_HEAL
	clone_long_bonus = CLONE_LONG_BONUS
	clone_fast_cooldown = CLONE_FAST_COOLDOWN
	bonus_mana = 0.0
	step_charges = 1
	step_damage = STEP_DAMAGE + _step_bonus
	_holding = false
	_hold = 0.0
	_light_swing = false
	end_clone()
	mana_changed.emit(mana, max_mana)


## Adds a flat maximum-mana bonus from a level-up card and restores the same
## amount of mana.
func add_max_mana_bonus(amount: float) -> void:
	if amount <= 0.0:
		return
	bonus_mana += amount
	var level := levels.level if levels else 1
	max_mana = BASE_MAX_MANA + LEVEL_MANA_BONUS * maxi(0, level - 1) + bonus_mana
	mana = minf(mana + amount, max_mana)
	mana_changed.emit(mana, max_mana)


## True when `id` is unlocked at the current hunter level.
func is_unlocked(id: StringName) -> bool:
	match id:
		STEP:
			return true
		CLONE:
			return _clone_unlocked()
	return false


func _clone_unlocked() -> bool:
	return levels != null and levels.level >= CLONE_LEVEL


## Mana cost of `id`, or -1 when the id is unknown.
func cost_of(id: StringName) -> float:
	match id:
		STEP:
			return STEP_COST
		CLONE:
			return CLONE_COST
	return -1.0


## Seconds left on the cooldown of `id`.
func cooldown_of(id: StringName) -> float:
	match id:
		STEP:
			return step_cooldown
		CLONE:
			return clone_cooldown
	return 0.0


## Shadow Step charges the current cards allow: 3 with Double Blink rank 2,
## 2 with Double Blink, else 1.
func max_step_charges() -> int:
	if mod_double_blink_rank2:
		return 3
	return 2 if mod_double_blink else 1


## Key hint shown in the HUD for `id`.
func hint_of(id: StringName) -> String:
	match id:
		STEP:
			return "E"
		CLONE:
			return "HOLD E"
	return ""


## Title shown in the HUD for `id`.
func title_of(id: StringName) -> String:
	match id:
		STEP:
			return "SHADOW STEP"
		CLONE:
			return "SHADOW CLONE"
	return String(id).to_upper()


## True when `id` is unlocked, off cooldown, affordable and the stage runs.
func can_cast(id: StringName) -> bool:
	if not _running() or not _actor_alive():
		return false
	if not is_unlocked(id):
		return false
	var cost := cost_of(id)
	if cost < 0.0 or mana < cost or cooldown_of(id) > 0.0:
		return false
	if id == STEP and step_charges <= 0:
		return false
	return true


## Casts `id`. Returns true when the spell fired. A tap-like call (no hold) is
## used by tests and by the input handler.
func cast(id: StringName) -> bool:
	if not can_cast(id):
		return false
	if id == STEP:
		return _cast_step()
	if id == CLONE:
		return _cast_clone()
	return false


## The taunt point while a clone is out, for the enemy formation. Null otherwise.
func taunt_position() -> Variant:
	if decoy != null and is_instance_valid(decoy) and decoy.alive:
		return decoy.global_position
	return null


## Ends the live clone and gives every taunted enemy its target back.
func end_clone() -> void:
	for enemy in _taunted:
		if is_instance_valid(enemy) and enemy.target == decoy:
			enemy.target = actor
	_taunted.clear()
	if decoy != null and is_instance_valid(decoy):
		decoy.dismiss()
	decoy = null
	clone_left = 0.0


func _cast_step() -> bool:
	var target = _nearest_enemy(STEP_RANGE)
	if target == null:
		return false
	mana -= STEP_COST
	step_charges = maxi(0, step_charges - 1)
	# Double Blink keeps the cooldown closed while a second charge remains.
	step_cooldown = 0.0 if step_charges > 0 else STEP_COOLDOWN
	# `away` points from the target back to where the hunter stood. Land on the
	# far side of the target, opposite that vector.
	var away: Vector3 = _flat(actor.global_position - target.global_position)
	if away.length() <= 0.01:
		var raw_facing = actor.get("direction")
		away = raw_facing if raw_facing is Vector3 and raw_facing.length() > 0.01 else Vector3.LEFT
	away = away.normalized()
	var landing: Vector3 = target.global_position - away * STEP_BEHIND
	landing.y = actor.global_position.y
	if actor.has_method("clamp_to_arena"):
		landing = actor.call("clamp_to_arena", landing)
	if actor.has_method("leave_echo"):
		actor.call("leave_echo")
	actor.global_position = landing
	actor.velocity = Vector3.ZERO
	if actor.has_method("face_point"):
		actor.call("face_point", target.global_position)
	if actor.has_method("leave_echo"):
		actor.call("leave_echo")
	var push: Vector3 = _flat(target.global_position - landing)
	if push.length() > 0.01:
		push = push.normalized() * STEP_PUSH
	else:
		push = Vector3.ZERO
	var landed: bool = target.health.damage(step_damage, actor, push)
	if landed and stage != null and target == stage.boss:
		stage.note_boss_move(&"step")
	if mod_siphon:
		var health := actor.get_node_or_null("Health") as Health
		if health:
			health.heal(siphon_heal)
	if mod_trail:
		_spawn_trail(landing)
	_cast_flash(landing, target.global_position)
	mana_changed.emit(mana, max_mana)
	spell_cast.emit(STEP)
	return true


## The two halves of a Shadow Step on screen: a shadow ring the hunter leaves
## where it lands and a burst on the body that took the blow. Presentation only —
## it reads no health and hands none out.
func _cast_flash(at: Vector3, hit_at: Vector3) -> void:
	var holder := actor.get_parent() if actor != null else null
	if holder == null or not holder.is_inside_tree():
		return
	Fx.ring(holder, Elements.SHADOW, Vector3(at.x, 0.06, at.z), {
		"radius": 0.4, "grow": 1.2, "life": 0.34, "alpha": 0.75,
	})
	Fx.burst(holder, Elements.SHADOW, Vector3(hit_at.x, 0.9, hit_at.z), {
		"count": 14, "life": 0.26, "size": 0.15, "shape": Fx.STAR,
		"speed": 2.4, "radius": 0.2,
	})


func _spawn_trail(point: Vector3) -> void:
	if actor == null or actor.get_parent() == null:
		return
	var zone := BleedZone.new()
	zone.setup(actor, stage, trail_damage, trail_duration)
	actor.get_parent().add_child(zone)
	zone.global_position = Vector3(point.x, 0.06, point.z)


func _cast_clone() -> bool:
	mana -= CLONE_COST
	var base_cooldown := clone_fast_cooldown if mod_clone_fast else CLONE_COOLDOWN
	clone_cooldown = Weapons.clone_cooldown(base_cooldown, weapon)
	end_clone()
	var raw_forward = actor.get("direction")
	var forward: Vector3 = raw_forward if raw_forward is Vector3 and raw_forward.length() > 0.01 else Vector3.RIGHT
	forward = Vector3(forward.x, 0.0, forward.z).normalized()
	var spawn: Vector3 = actor.global_position + forward * 1.2
	if actor.has_method("clamp_to_arena"):
		spawn = actor.call("clamp_to_arena", spawn)
	decoy = Decoy.new()
	decoy.setup(actor.get_node_or_null("Hunter") as Sprite3D)
	if actor.get_parent():
		actor.get_parent().add_child(decoy)
		decoy.global_position = spawn
		Fx.aura(decoy, Elements.SHADOW, {
			"count": 10, "radius": 0.55, "height": 0.9, "life": 0.8, "alpha": 0.8,
		})
	clone_left = CLONE_DURATION + (clone_long_bonus if mod_clone_long else 0.0)
	if stage:
		for enemy in stage.enemies:
			if not is_instance_valid(enemy) or enemy.target != actor:
				continue
			enemy.target = decoy
			_taunted.append(enemy)
	mana_changed.emit(mana, max_mana)
	spell_cast.emit(CLONE)
	return true


func _nearest_enemy(reach: float):
	if stage == null or actor == null:
		return null
	var candidates: Array = stage.live_targets() if stage.has_method("live_targets") else stage.enemies
	var best = null
	var best_gap := reach
	for enemy in candidates:
		if enemy == null or not is_instance_valid(enemy) or enemy.health == null or enemy.health.is_dead:
			continue
		var gap := _flat(enemy.global_position - actor.global_position).length()
		if gap <= best_gap:
			best_gap = gap
			best = enemy
	return best


func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


func _on_leveled(level: int) -> void:
	max_mana = BASE_MAX_MANA + LEVEL_MANA_BONUS * maxi(0, level - 1) + bonus_mana
	mana = max_mana
	mana_changed.emit(mana, max_mana)


func _on_swung(_origin: Vector3, _toward: Vector3, heavy: bool) -> void:
	_light_swing = not heavy


func _on_hit_landed(_target: Node, _damage: float, _at: Vector3) -> void:
	if _light_swing and _running() and _actor_alive():
		_add_mana(light_hit_mana)


func _add_mana(value: float) -> void:
	if value <= 0.0:
		return
	var before := mana
	mana = clampf(mana + value, 0.0, max_mana)
	if not is_equal_approx(before, mana):
		mana_changed.emit(mana, max_mana)


func _running() -> bool:
	return stage == null or stage.state == Stage.RUNNING


func _actor_alive() -> bool:
	if actor == null:
		return false
	var alive = actor.get("alive")
	return true if alive == null else bool(alive)
