class_name GameState
extends Node

## Owns the flow around the gameplay: pause and restart.
## Gameplay code reads `paused` and the HUD draws from `paused_changed`.
## The node keeps processing while the tree is paused, so Esc and R work.

## Pause state changed. `paused` is the new value.
signal paused_changed(paused: bool)
## A restart was asked for. Emitted before the scene loads again.
signal restart_requested

## True while the tree is paused and the gameplay is stopped.
var paused := false

var _restart_pending := false


func _ready() -> void:
	# Input must arrive while the tree is paused, so this node never inherits.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_action("pause", [KEY_ESCAPE, KEY_P], JOY_BUTTON_START)
	_ensure_action("restart", [KEY_R, KEY_NONE], JOY_BUTTON_BACK)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		toggle_pause()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("restart"):
		restart()
		get_viewport().set_input_as_handled()


## Flips the pause state. Bound to Esc, P and Start.
func toggle_pause() -> void:
	set_paused(not paused)


## Pauses or resumes the tree. Emits `paused_changed` only on a change.
func set_paused(value: bool) -> void:
	if value == paused or _restart_pending:
		return
	paused = value
	get_tree().paused = value
	paused_changed.emit(value)


## Loads the stage again and clears the pause. One restart per press.
func restart() -> void:
	if _restart_pending:
		return
	_restart_pending = true
	restart_requested.emit()
	set_paused(false)
	# Reload outside the input callback, so the old scene is not freed in the
	# middle of the event.
	_reload.call_deferred()


func _reload() -> void:
	_restart_pending = false
	get_tree().reload_current_scene()


func _ensure_action(action: StringName, keys: Array, button: int) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, 0.2)
	for key in keys:
		if key == KEY_NONE:
			continue
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)
	var pad := InputEventJoypadButton.new()
	pad.button_index = button
	InputMap.action_add_event(action, pad)
