extends SceneTree

# Checks the flow around the gameplay: the pause keys, the pause state on the
# tree, the frozen player, the downed overlay and the restart.

const RESPAWN_DELAY := 0.5

var tick := 0
var actor
var hud
var game
var missed := 0
var first_scene := 0
var pause_position := Vector3.ZERO
var started := false

func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	change_scene_to_file("res://city_breach.tscn")

func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1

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

func aim(x: float):
	var event := InputEventJoypadMotion.new()
	event.axis = 0
	event.axis_value = x
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _physics_process(_delta):
	if not current_scene:
		return false
	actor = current_scene.get_node("Dabik")
	hud = current_scene.get_node("HUD/Overlay")
	game = current_scene.get_node("GameState")
	tick += 1
	if not started:
		started = true
		current_scene.get_node("HUD/Title").begin()
		current_scene.get_node("Stage").stop()
		first_scene = current_scene.get_instance_id()
		actor.get_node("Respawn").respawn_delay = RESPAWN_DELAY
	match tick:
		4:
			verify(InputMap.has_action("pause"), "pause action exists")
			verify(InputMap.has_action("restart"), "restart action exists")
			verify(game.process_mode == Node.PROCESS_MODE_ALWAYS, "flow node keeps processing while paused")
			verify(not game.paused and not paused, "the game starts running")
		8:
			aim(1.0)
		20:
			verify(actor.position.x > 0.5, "player runs before the pause")
			pause_position = actor.global_position
			key(KEY_ESCAPE)
		22:
			verify(game.paused, "escape pauses the game")
			verify(paused, "the tree is paused")
			verify(hud.paused, "hud shows the pause panel")
		50:
			verify(actor.global_position.distance_to(pause_position) < 0.02, "paused player does not move")
		52:
			key(KEY_ESCAPE)
		54:
			verify(not game.paused and not paused, "escape resumes the game")
			verify(not hud.paused, "pause panel clears")
		75:
			verify(actor.position.x > pause_position.x + 0.05, "player moves again after the pause")
		76:
			aim(0.0)
			actor.health.kill()
		78:
			verify(actor.health.is_dead and not actor.alive, "player is downed")
			verify(hud.downed, "hud shows the downed overlay")
			verify(hud.downed_left > 0.0 and hud.downed_left <= RESPAWN_DELAY, "overlay starts the countdown")
		90:
			verify(hud.downed, "overlay stays during the delay")
		116:
			verify(not hud.downed, "overlay clears after the respawn")
			verify(actor.alive and actor.health.current_health == 100.0, "player is back")
		118:
			key(KEY_R)
		126:
			current_scene.get_node("Stage").stop()
			verify(current_scene.get_instance_id() != first_scene, "restart loads the stage again")
			verify(actor.alive and actor.health.current_health == 100.0, "restart starts at full health")
			verify(not game.paused and not paused, "restart clears the pause")
		150:
			quit(1 if missed else 0)
	return false
