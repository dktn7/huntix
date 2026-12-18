extends SceneTree

# Checks the legacy title screen in the real scene: it holds the run while the
# tree is paused, ignores other keys, moves the menu with Up and Down, and
# begins Stage 01 with Enter, pad A and pad Start. It also checks that the wave
# banner appears with wave 1. The suite checks the flow and the action
# bindings, not the rendered look.

var tick := 0
var phase := 0
var t := 0
var missed := 0
var scene_id := 0
var title: TitleScreen
var game: GameState
var stage: Stage
var audio: GameAudio
var hud
var banner: WaveBanner

func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	change_scene_to_file("res://city_breach.tscn")

func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1

func key(code: Key, down: bool):
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)

func pad(button: int, down: bool):
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = down
	Input.parse_input_event(event)

func flush():
	Input.flush_buffered_events()

func grab():
	title = current_scene.get_node("HUD/Title") as TitleScreen
	game = current_scene.get_node("GameState") as GameState
	stage = current_scene.get_node("Stage") as Stage
	audio = current_scene.get_node("Audio") as GameAudio
	hud = current_scene.get_node("HUD/Overlay")
	banner = current_scene.get_node("HUD/WaveBanner") as WaveBanner

func has_action_event(action: StringName, code: Key) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey and event.physical_keycode == code:
			return true
	return false

func has_action_button(action: StringName, button: int) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventJoypadButton and event.button_index == button:
			return true
	return false

func _physics_process(_delta):
	if not current_scene:
		return false
	tick += 1
	match phase:
		0:
			if tick == 1:
				grab()
				scene_id = current_scene.get_instance_id()
				verify(title is TitleScreen, "the scene has the Title node")
				verify(banner is WaveBanner and not banner.visible, "the wave banner waits hidden at the title")
				verify(title.selected == 0 and TitleScreen.MENU_ITEMS.size() == 3, "the title starts on Enter the Hunt with Settings and Quit")
				verify(game.at_title and paused, "the title screen holds the tree paused")
				verify(stage.state == Stage.IDLE, "the stage waits at the title screen")
				verify(audio.count_of(&"wave") == 0, "no wave sound plays at the title screen")
				verify(InputMap.has_action("title_begin") and InputMap.has_action("title_quit"), "the title actions exist")
				verify(has_action_event("title_begin", KEY_ENTER) and has_action_event("title_begin", KEY_SPACE), "Enter and Space begin the stage")
				verify(has_action_event("title_begin", KEY_KP_ENTER), "keypad Enter begins the stage")
				verify(has_action_button("title_begin", JOY_BUTTON_A) and has_action_button("title_begin", JOY_BUTTON_START), "pad A and Start begin the stage")
				verify(has_action_event("title_quit", KEY_ESCAPE) and has_action_button("title_quit", JOY_BUTTON_B), "Esc and pad B quit the game")
			elif tick == 3:
				key(KEY_J, true)
				flush()
				key(KEY_J, false)
				flush()
			elif tick == 6:
				verify(current_scene.get_instance_id() == scene_id and game.at_title, "another key keeps the title screen")
				verify(stage.state == Stage.IDLE and paused, "another key does not start the run")
				key(KEY_DOWN, true)
				flush()
				key(KEY_DOWN, false)
				flush()
			elif tick == 8:
				verify(title.selected == 1 and game.at_title and stage.state == Stage.IDLE, "Down moves to Settings without starting the run")
				key(KEY_UP, true)
				flush()
				key(KEY_UP, false)
				flush()
			elif tick == 10:
				verify(title.selected == 0 and game.at_title, "Up returns to Enter the Hunt")
				key(KEY_ENTER, true)
				flush()
				key(KEY_ENTER, false)
				flush()
			elif tick == 13:
				verify(current_scene.get_instance_id() == scene_id, "Enter stays in the same scene")
				verify(title is TitleScreen and not title.active and not title.visible, "Enter hides the title screen")
				verify(not game.at_title and not paused, "Enter unpauses the game")
				verify(stage.state == Stage.RUNNING and stage.wave == 1, "Enter starts wave 1")
				verify(audio.count_of(&"wave") == 1, "the run start plays the wave sound")
				verify(not hud.paused, "the pause panel stays off after the title")
				verify(banner.active and banner.wave == 1, "wave 1 shows the wave banner")
				GameState.begun = false
				change_scene_to_file("res://city_breach.tscn")
				phase = 1
				t = 0
		1:
			t += 1
			if t == 1:
				if current_scene.get_instance_id() == scene_id:
					t = 0
					return false
				grab()
				scene_id = current_scene.get_instance_id()
				verify(game.at_title and paused and stage.state == Stage.IDLE, "a fresh title screen loads paused again")
				verify(audio.count_of(&"wave") == 0, "the fresh title screen is silent")
				pad(JOY_BUTTON_A, true)
				flush()
				pad(JOY_BUTTON_A, false)
				flush()
			elif t == 4:
				verify(title is TitleScreen and not title.active and not title.visible, "pad A hides the title screen")
				verify(not game.at_title and not paused, "pad A unpauses the game")
				verify(stage.state == Stage.RUNNING and stage.wave == 1, "pad A starts wave 1")
				GameState.begun = false
				change_scene_to_file("res://city_breach.tscn")
				phase = 2
				t = 0
		2:
			t += 1
			if t == 1:
				if current_scene.get_instance_id() == scene_id:
					t = 0
					return false
				grab()
				scene_id = current_scene.get_instance_id()
				verify(game.at_title and paused, "a third title screen loads paused")
				pad(JOY_BUTTON_START, true)
				flush()
				pad(JOY_BUTTON_START, false)
				flush()
			elif t == 4:
				verify(title is TitleScreen and not title.active, "pad Start hides the title screen")
				verify(not game.at_title and not paused and stage.state == Stage.RUNNING, "pad Start begins the stage")
				preload("res://tests/finish_run.gd").finish(self, bool(missed))
	return false
