class_name Health
extends Node

## Reusable health component for the player and for future enemies.
## It holds the numbers and emits the events only. Gameplay code decides what a
## hit does (knockback, input lock, respawn) and presentation connects to the
## signals later (animation, particles, audio).

## The current and maximum health changed. Emitted on damage, heal and reset.
signal health_changed(current: float, maximum: float)
## A hit landed. `knockback` is a direction whose length is the push speed.
signal damaged(amount: float, source: Node, knockback: Vector3)
## Health went up. `amount` is the health actually gained.
signal healed(amount: float)
## The temporary immunity after a hit started or ended.
signal invulnerability_changed(active: bool)
## Health reached zero. Emitted once per life.
signal died(source: Node)

## Maximum health in hit points.
@export var max_health: float = 100.0
## Seconds of immunity after a hit lands. Hits during the window are ignored.
@export var invulnerability_time: float = 0.55
## Start with full health. Turn this off when a save file restores the value.
@export var starts_full: bool = true

## Seconds of immunity left. Zero when a hit can land.
var invulnerability_left: float = 0.0
## The last source passed to `damage` or `kill`.
var last_source: Node = null

## Current health, clamped between zero and `max_health`.
var current_health: float:
	get:
		_ensure_initialized()
		return _current

## True when health is zero. A dead component ignores damage and healing.
var is_dead: bool:
	get:
		_ensure_initialized()
		return _current <= 0.0

## True while the immunity window after a hit is open.
var is_invulnerable: bool:
	get:
		return invulnerability_left > 0.0

var _current: float = 0.0
var _initialized: bool = false


func _ready() -> void:
	_ensure_initialized()


func _process(delta: float) -> void:
	tick(delta)


## Advances the immunity timer. Called by `_process`; tests call it directly.
func tick(delta: float) -> void:
	if invulnerability_left <= 0.0 or delta <= 0.0:
		return
	invulnerability_left = maxf(0.0, invulnerability_left - delta)
	if invulnerability_left == 0.0:
		invulnerability_changed.emit(false)


## Current health as a fraction from 0 to 1.
func ratio() -> float:
	_ensure_initialized()
	if max_health <= 0.0:
		return 0.0
	return clampf(_current / max_health, 0.0, 1.0)


## Applies damage. Returns true when the hit landed.
## Hits are dropped while the immunity window is open, so overlapping attacks
## in the same frame cannot stack.
func damage(amount: float, source: Node = null, knockback: Vector3 = Vector3.ZERO) -> bool:
	_ensure_initialized()
	if amount <= 0.0 or is_dead or is_invulnerable:
		return false
	var dealt := minf(amount, _current)
	_current = clampf(_current - dealt, 0.0, max_health)
	last_source = source
	health_changed.emit(_current, max_health)
	damaged.emit(dealt, source, knockback)
	if _current <= 0.0:
		died.emit(source)
	elif invulnerability_time > 0.0:
		invulnerability_left = invulnerability_time
		invulnerability_changed.emit(true)
	return true


## Applies knockback with no damage and no invulnerability frames: a shove that
## connects without hurting. Listeners see it as a hit of zero damage, so the
## body reacts the way it reacts to any hit — it is moved and it flinches — but
## nothing is taken off and the target gets no breathing room out of it.
func shove(impulse: Vector3, source: Node = null) -> void:
	_ensure_initialized()
	if is_dead:
		return
	last_source = source
	damaged.emit(0.0, source, impulse)


## Restores health without passing the maximum. Returns the health gained.
## A dead component cannot heal; use `reset` to restore it.
func heal(amount: float) -> float:
	_ensure_initialized()
	if amount <= 0.0 or is_dead:
		return 0.0
	var before := _current
	_current = clampf(_current + amount, 0.0, max_health)
	var gained := _current - before
	if gained <= 0.0:
		return 0.0
	health_changed.emit(_current, max_health)
	healed.emit(gained)
	return gained


## Sets health directly. Use for saves and tests, not for hits.
func set_health(value: float) -> void:
	_ensure_initialized()
	_current = clampf(value, 0.0, max_health)
	health_changed.emit(_current, max_health)


## Changes the maximum. Keeps the same fraction when `keep_ratio` is true.
func set_max_health(value: float, keep_ratio: bool = false) -> void:
	_ensure_initialized()
	var fraction := ratio()
	max_health = maxf(value, 0.0)
	_current = max_health * fraction if keep_ratio else minf(_current, max_health)
	health_changed.emit(_current, max_health)


## Empties health at once, ignoring immunity. Emits `died` once.
func kill(source: Node = null) -> void:
	_ensure_initialized()
	if is_dead:
		return
	_current = 0.0
	invulnerability_left = 0.0
	last_source = source
	health_changed.emit(_current, max_health)
	died.emit(source)


## Restores full health and clears immunity. Pass a value to set a different
## amount instead of the maximum.
func reset(value: float = -1.0) -> void:
	_ensure_initialized()
	_current = max_health if value < 0.0 else clampf(value, 0.0, max_health)
	invulnerability_left = 0.0
	last_source = null
	health_changed.emit(_current, max_health)


func _ensure_initialized() -> void:
	# Exports are not set yet inside `_init`, so the first read initialises.
	if _initialized:
		return
	_initialized = true
	_current = maxf(max_health, 0.0) if starts_full else 0.0
