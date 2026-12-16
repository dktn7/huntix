class_name GameState
extends Node

## Owns the flow around the gameplay: title, pause and restart.
## Gameplay code reads `paused` and the HUD draws from `paused_changed`.
## The node keeps processing while the tree is paused, so Esc and R work.
## When a `Title` node sits under `../HUD`, the game waits at the title screen
## until `begin_run()` starts the stage. `begun` stays true across reloads, so
## a restart goes straight back into the stage. On ready it loads the local save
## and applies the settings, and a finished run is added to the saved records.

## Pause state changed. `paused` is the new value.
signal paused_changed(paused: bool)
## A restart was asked for. Emitted before the scene loads again.
signal restart_requested

## True while the tree is paused and the gameplay is stopped.
var paused := false
## True while the title screen still holds the game before the first start.
var at_title := false

## True after the first start of the process. A restarted scene skips the title.
static var begun := false

var _restart_pending := false


func _ready() -> void:
	# Input must arrive while the tree is paused, so this node never inherits.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_action("pause", [KEY_ESCAPE, KEY_P], JOY_BUTTON_START)
	_ensure_action("restart", [KEY_R, KEY_NONE], JOY_BUTTON_BACK)
	SaveData.ensure_loaded()
	SaveData.apply_settings()
	var stage := get_node_or_null("../Stage") as Stage
	if stage:
		stage.finished.connect(_on_stage_finished)
	var title := get_node_or_null("../HUD/Title")
	if title and not begun:
		at_title = true
		if stage:
			stage.autostart = false
		paused = true
		get_tree().paused = true
		paused_changed.emit(true)


func _unhandled_input(event: InputEvent) -> void:
	if at_title:
		return
	# A level-up card pick owns the input: pause and restart wait until it ends.
	var card_screen := get_node_or_null("../HUD/CardScreen") as CardScreen
	if card_screen and card_screen.is_open():
		return
	if event.is_action_pressed("pause"):
		var menu := get_node_or_null("../HUD/PauseMenu") as PauseMenu
		if paused and menu and menu.is_open() and menu.handle_back():
			get_viewport().set_input_as_handled()
			return
		toggle_pause()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("restart"):
		restart()
		get_viewport().set_input_as_handled()


## Flips the pause state. Bound to Esc, P and Start.
func toggle_pause() -> void:
	set_paused(not paused)


## Starts the stage from the title screen: clears the hold, unpauses the tree
## and begins wave 1. Does nothing outside the title.
func begin_run() -> void:
	if not at_title:
		return
	at_title = false
	begun = true
	set_paused(false)
	var stage := get_node_or_null("../Stage") as Stage
	if stage:
		stage.start()


## Pauses or resumes the tree. Emits `paused_changed` only on a change.
func set_paused(value: bool) -> void:
	if at_title or value == paused or _restart_pending:
		return
	paused = value
	get_tree().paused = value
	paused_changed.emit(value)


## Reloads the scene at the title screen and clears the pause. Used by the
## pause menu's Quit to Title row. One quit per press.
func quit_to_title() -> void:
	if at_title or _restart_pending:
		return
	begun = false
	_restart_pending = true
	paused = false
	get_tree().paused = false
	paused_changed.emit(false)
	_reload.call_deferred()


## Loads the stage again and clears the pause. One restart per press.
func restart() -> void:
	if at_title or _restart_pending:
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


func _on_stage_finished(won: bool) -> void:
	var stage := get_node_or_null("../Stage") as Stage
	if stage == null:
		return
	var earned := 0
	if stage.stats:
		earned = stage.stats.essence_earned
	SaveData.record_run(won, stage.kills, stage.elapsed, earned)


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
