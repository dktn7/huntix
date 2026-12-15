extends SceneTree

# Checks the legacy pause menu in the real scene: Esc opens it on Resume and
# pauses the tree, Up/Down moves the menu, Run Stats and Controls open the right
# sheet without resuming, Esc and pad B close the sheet first, Esc at the root
# resumes, and Quit to Title asks for a confirm and returns to the title screen.
# The suite checks the flow, the state and the bindings, not the rendered look.

var tick := 0
var phase := 0
var missed := 0
var wait := 0
var scene_id := 0
var game: GameState
var stage: Stage
var hud
var menu: PauseMenu
var title: TitleScreen


func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	change_scene_to_file("res://city_breach.tscn")


func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1


func tap_key(code: Key):
	var down := InputEventKey.new()
	down.physical_keycode = code
	down.keycode = code
	down.pressed = true
	Input.parse_input_event(down)
	Input.flush_buffered_events()
	var up := InputEventKey.new()
	up.physical_keycode = code
	up.keycode = code
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()


func tap_pad(button: int):
	var down := InputEventJoypadButton.new()
	down.button_index = button
	down.pressed = true
	Input.parse_input_event(down)
	Input.flush_buffered_events()
	var up := InputEventJoypadButton.new()
	up.button_index = button
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()


func grab():
	game = current_scene.get_node("GameState") as GameState
	stage = current_scene.get_node("Stage") as Stage
	hud = current_scene.get_node("HUD/Overlay")
	menu = current_scene.get_node("HUD/PauseMenu") as PauseMenu
	title = current_scene.get_node("HUD/Title") as TitleScreen


func _physics_process(_delta):
	if not current_scene:
		return false
	tick += 1
	if phase == 0:
		match tick:
			1:
				grab()
				scene_id = current_scene.get_instance_id()
				title.begin()
				stage.stop()
				verify(menu is PauseMenu, "the scene has the PauseMenu node")
				verify(not menu.active and not menu.visible, "the pause menu stays closed during the run")
				verify(InputMap.has_action("pause_confirm") and InputMap.has_action("pause_up") and InputMap.has_action("pause_down"), "the pause menu actions exist")
			3:
				tap_key(KEY_ESCAPE)
			5:
				verify(game.paused and paused and hud.paused, "Esc pauses the game and the HUD")
				verify(menu.active and menu.visible and menu.selected == 0 and menu.panel == "", "Esc opens the legacy pause menu on Resume")
			6:
				tap_key(KEY_DOWN)
			8:
				verify(menu.selected == 1, "Down moves to Run Stats")
				tap_key(KEY_ENTER)
			10:
				verify(menu.panel == "stats" and menu.active and game.paused and paused, "Run Stats opens the side sheet and keeps the game paused")
				tap_pad(JOY_BUTTON_B)
			12:
				verify(menu.panel == "" and menu.active and game.paused and paused, "pad B closes the Run Stats sheet first")
				tap_key(KEY_DOWN)
			14:
				verify(menu.selected == 2, "Down moves to Controls")
				tap_key(KEY_ENTER)
			16:
				verify(menu.panel == "controls" and game.paused and paused, "Controls opens the controls sheet")
				tap_key(KEY_ESCAPE)
			18:
				verify(menu.panel == "" and game.paused and paused, "Esc closes the controls sheet before resuming")
				tap_key(KEY_ESCAPE)
			20:
				verify(not game.paused and not paused and not menu.active and not hud.paused, "Esc at the menu root resumes the run")
			21:
				tap_key(KEY_ESCAPE)
			23:
				verify(menu.active and menu.selected == 0, "Esc opens the pause menu again on Resume")
			24:
				tap_key(KEY_DOWN)
			26:
				tap_key(KEY_DOWN)
			28:
				tap_key(KEY_DOWN)
			30:
				tap_key(KEY_DOWN)
			32:
				verify(menu.selected == 4, "Down moves to Settings then Quit to Title")
				tap_key(KEY_ENTER)
			34:
				verify(menu.confirm and not menu.confirm_yes and game.paused and paused, "Quit to Title asks for a confirm with No selected")
			36:
				tap_key(KEY_LEFT)
			38:
				verify(menu.confirm and menu.confirm_yes, "Left moves the confirm to Yes")
				tap_key(KEY_ENTER)
				phase = 1
				wait = 0
	elif phase == 1:
		wait += 1
		if current_scene.get_instance_id() == scene_id:
			if wait > 30:
				verify(false, "Quit to Title reloads the scene")
				quit(1)
			return false
		if current_scene.get_node_or_null("HUD/PauseMenu") == null:
			return false
		grab()
		verify(title is TitleScreen and title.active and title.visible, "Quit to Title shows the title screen again")
		verify(game.at_title and not game.begun, "Quit to Title clears the run and holds the title")
		verify(not menu.active and not menu.visible, "the pause menu is closed at the title screen")
		verify(stage.state == Stage.IDLE, "the stage is idle at the title screen")
		quit(1 if missed else 0)
	return false
