extends SceneTree

# Checks the local save and the settings card in the real scene, using an
# isolated save file. It covers the default values and the Master bus level,
# opening Settings from the title, changing volume and fullscreen, saving and
# reloading the values, opening Settings from the pause menu, closing it with P
# without resuming, and recording finished runs through the stage.

const TEST_PATH := "user://save_test_settings.cfg"

var tick := 0
var phase := 0
var wait := 0
var missed := 0
var game: GameState
var stage: Stage
var title: TitleScreen
var menu: PauseMenu
var settings: SettingsMenu
var audio: GameAudio


func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	remove_file()
	SaveData.path = TEST_PATH
	SaveData.loaded = false
	SaveData.load_save()
	change_scene_to_file("res://city_breach.tscn")


func remove_file():
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))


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
	title = current_scene.get_node("HUD/Title") as TitleScreen
	menu = current_scene.get_node("HUD/PauseMenu") as PauseMenu
	settings = current_scene.get_node("HUD/SettingsMenu") as SettingsMenu
	audio = current_scene.get_node("Audio") as GameAudio


func file_value(section: String, key: String):
	var file := ConfigFile.new()
	if file.load(TEST_PATH) != OK:
		return null
	return file.get_value(section, key, null)


func bus_db() -> float:
	var bus := AudioServer.get_bus_index("Master")
	return AudioServer.get_bus_volume_db(bus)


func bus_muted() -> bool:
	var bus := AudioServer.get_bus_index("Master")
	return AudioServer.is_bus_mute(bus)


func _physics_process(_delta):
	if not current_scene:
		return false
	tick += 1
	match phase:
		0:
			match tick:
				1:
					grab()
					verify(settings is SettingsMenu and not settings.active and not settings.visible, "the scene has a closed SettingsMenu node")
					verify(SaveData.master_volume == SaveData.DEFAULT_VOLUME and not SaveData.fullscreen, "the save starts with the default volume and windowed mode")
					verify(SaveData.runs == 0 and SaveData.clears == 0 and SaveData.best_kills == 0, "the save starts with empty records")
					verify(absf(bus_db() - linear_to_db(SaveData.DEFAULT_VOLUME)) < 0.05 and not bus_muted(), "the default volume is applied to the Master bus")
					verify(InputMap.has_action("settings_up") and InputMap.has_action("settings_down") and InputMap.has_action("settings_left") and InputMap.has_action("settings_right") and InputMap.has_action("settings_confirm") and InputMap.has_action("settings_back"), "the settings actions exist")
					verify(title.selected == 0 and TitleScreen.MENU_ITEMS.size() == 3 and TitleScreen.MENU_ITEMS[1] == "Settings", "the title menu has Enter the Hunt, Settings and Quit")
				3:
					tap_key(KEY_DOWN)
				5:
					verify(title.selected == 1 and game.at_title and stage.state == Stage.IDLE, "Down moves the title menu to Settings")
					tap_key(KEY_ENTER)
				7:
					verify(settings.active and settings.visible and settings.selected == 0, "Enter opens Settings on the Volume row")
					verify(game.at_title and paused and title.active and stage.state == Stage.IDLE, "Settings keeps the title and the stage on hold")
				9:
					tap_key(KEY_LEFT)
				11:
					verify(absf(SaveData.master_volume - 0.7) < 0.001, "Left lowers the volume by 10%")
					verify(absf(bus_db() - linear_to_db(0.7)) < 0.05 and not bus_muted(), "the new volume is applied to the Master bus")
					verify(FileAccess.file_exists(TEST_PATH) and absf(float(file_value("settings", "volume")) - 0.7) < 0.001, "the volume is written to the save file")
					tap_key(KEY_RIGHT)
				13:
					verify(absf(SaveData.master_volume - 0.8) < 0.001, "Right raises the volume by 10%")
					tap_key(KEY_DOWN)
				15:
					verify(settings.selected == 1 and game.at_title and paused, "Down moves to Fullscreen in Settings")
					tap_key(KEY_ENTER)
				17:
					verify(SaveData.fullscreen and file_value("settings", "fullscreen") == true, "Enter turns Fullscreen on and saves it")
					tap_key(KEY_LEFT)
				19:
					verify(not SaveData.fullscreen and file_value("settings", "fullscreen") == false, "Left toggles Fullscreen off")
					tap_key(KEY_UP)
				21:
					verify(settings.selected == 0 and game.at_title, "Up returns to Volume")
					tap_key(KEY_LEFT)
				23:
					tap_key(KEY_LEFT)
				25:
					verify(absf(SaveData.master_volume - 0.6) < 0.001, "two more Left presses reach 60%")
					tap_key(KEY_DOWN)
				27:
					tap_key(KEY_ENTER)
				29:
					verify(SaveData.fullscreen and absf(float(file_value("settings", "volume")) - 0.6) < 0.001, "volume 60% and Fullscreen on are saved")
					tap_pad(JOY_BUTTON_B)
				31:
					verify(not settings.active and not settings.visible, "pad B closes the Settings card")
					verify(title.active and game.at_title and paused and stage.state == Stage.IDLE, "closing Settings returns to the title screen, not Quit")
					SaveData.loaded = false
					SaveData.reset_values()
					SaveData.load_save()
					verify(absf(SaveData.master_volume - 0.6) < 0.001 and SaveData.fullscreen, "a fresh load reads the saved volume and Fullscreen from the file")
					tap_key(KEY_UP)
				33:
					verify(title.selected == 0, "Up moves back to Enter the Hunt")
					tap_key(KEY_ENTER)
				35:
					verify(not game.at_title and not paused and stage.state == Stage.RUNNING, "Enter the Hunt still starts the run after Settings")
					stage.stop()
				37:
					verify(stage.state == Stage.IDLE, "the stage stops for the pause settings checks")
					tap_key(KEY_ESCAPE)
				39:
					verify(game.paused and paused and menu.active and menu.selected == 0, "Esc opens the pause menu")
					tap_key(KEY_DOWN)
				41:
					tap_key(KEY_DOWN)
				43:
					tap_key(KEY_DOWN)
				45:
					verify(menu.selected == 3, "Down reaches Settings in the pause menu")
					tap_key(KEY_ENTER)
				47:
					verify(settings.active and settings.visible and settings.selected == 0, "Enter opens Settings from the pause menu")
					verify(game.paused and paused and menu.active and menu.panel == "", "Settings keeps the run paused and the pause menu behind it")
					tap_key(KEY_LEFT)
				49:
					verify(absf(SaveData.master_volume - 0.5) < 0.001 and absf(float(file_value("settings", "volume")) - 0.5) < 0.001, "the pause Settings card changes the volume and saves it")
					tap_key(KEY_P)
				51:
					verify(not settings.active and game.paused and paused and menu.active and menu.selected == 3, "P closes Settings without resuming the run")
					tap_key(KEY_ESCAPE)
				53:
					verify(not game.paused and not paused and not menu.active, "Esc at the pause root resumes after Settings closed")
					# Finish a run through the stage so GameState records it.
					stage.start()
					stage.kills = 7
					stage.elapsed = 33.4
					stage.stats.essence_earned = 70
					stage._finish(true)
				55:
					verify(SaveData.runs == 1 and SaveData.clears == 1, "a cleared run adds one run and one clear")
					verify(absf(SaveData.best_time - 33.4) < 0.001 and SaveData.best_kills == 7 and SaveData.best_essence == 70, "the clear records the time, kills and essence")
					verify(int(file_value("records", "runs")) == 1 and int(file_value("records", "clears")) == 1, "the run records are written to the file")
					var rows: Array = menu._record_rows()
					verify(rows.size() == 4 and rows[0][1] == "1" and rows[1][1] == "0:33" and rows[2][1] == "7" and rows[3][1] == "70", "Run Stats reads the saved records")
					SaveData.record_run(true, 5, 50.0, 40)
					SaveData.record_run(false, 11, 20.0, 110)
					SaveData.record_run(true, 9, 25.0, 90)
					verify(SaveData.runs == 4 and SaveData.clears == 3, "every finished run counts and only clears add a clear")
					verify(absf(SaveData.best_time - 25.0) < 0.001, "the fastest clear time is kept, and a loss or slower clear does not replace it")
					verify(SaveData.best_kills == 11 and SaveData.best_essence == 110, "the best kills and essence are kept across wins and losses")
					SaveData.loaded = false
					SaveData.reset_values()
					SaveData.load_save()
					verify(SaveData.runs == 4 and SaveData.clears == 3 and absf(SaveData.best_time - 25.0) < 0.001 and SaveData.best_kills == 11 and SaveData.best_essence == 110, "a fresh load reads the saved records from the file")
					verify(absf(SaveData.master_volume - 0.5) < 0.001 and SaveData.fullscreen, "a fresh load reads the saved settings from the file")
					SaveData.set_volume(0.0)
					verify(bus_muted() and SaveData.master_volume == 0.0, "volume 0 mutes the Master bus")
					SaveData.set_volume(1.0)
					verify(not bus_muted() and absf(bus_db()) < 0.05, "volume 100% restores the Master bus to 0 dB")
					remove_file()
					verify(not FileAccess.file_exists(TEST_PATH), "the test save file is removed")
					quit(1 if missed else 0)
	return false
