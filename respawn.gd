class_name Respawn
extends Node

## Watches a sibling `Health` component and returns the actor to its starting
## location after a delay. The actor only needs a `reset_state` method.
## Connect `death_started` and `respawned` to death and spawn animations later.

## The actor died and the delay started. Emit death animation here.
signal death_started
## The delay finished and the actor is back at the respawn point.
signal respawned

## Seconds to wait before the actor returns. Zero or less respawns next frame.
@export var respawn_delay: float = 2.0
## Capture the actor position on ready and use it as the respawn location.
@export var use_start_position: bool = true
## Location used when `use_start_position` is false.
@export var respawn_point: Vector3 = Vector3.ZERO

## Actor that owns this component. Defaults to the parent node.
var actor: Node3D
## Health component to watch and reset.
var health: Health
## True while waiting to respawn.
var waiting: bool = false
## Seconds left on the respawn delay.
var time_left: float = 0.0


func _ready() -> void:
	actor = get_parent() as Node3D
	health = get_node_or_null("../Health") as Health
	if health:
		health.died.connect(_on_died)
	if use_start_position and actor:
		respawn_point = actor.global_position
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	if not waiting:
		return
	time_left = maxf(0.0, time_left - delta)
	if time_left <= 0.0:
		_finish_respawn()


## Starts the delay by hand, for example from a debug key.
func begin() -> void:
	if waiting:
		return
	waiting = true
	time_left = maxf(0.0, respawn_delay)
	set_physics_process(true)
	death_started.emit()


## Ends the delay at once and returns the actor to the respawn point.
func respawn_now() -> void:
	if not waiting:
		begin()
	time_left = 0.0
	_finish_respawn()


func _on_died(_source: Node) -> void:
	begin()


func _finish_respawn() -> void:
	waiting = false
	time_left = 0.0
	set_physics_process(false)
	if is_instance_valid(actor):
		actor.global_position = respawn_point
		# Gameplay state lives on the actor, so let it clear its own flags.
		if actor.has_method("reset_state"):
			actor.reset_state()
	if health:
		health.reset()
	respawned.emit()
