class_name SettingsMenu
extends Control

## Modal settings card shared by the title screen and the pause menu. It opens
## over the paused tree and shows two rows: VOLUME (step 10% from 0 to 100) and
## FULLSCREEN (On / Off). Left and Right adjust the selected row; Enter toggles
## fullscreen; Up and Down move; Esc, P or pad B closes it. Every change goes to
## `SaveData`, which applies it and writes the save file at once.

## The settings card closed.
signal closed

const ITEMS := ["VOLUME", "FULLSCREEN"]
const CARD_BG := Color(0.071, 0.047, 0.122, 0.97)
const BORDER := Color(0.91, 0.85, 1.0, 0.32)
const ACCENT := Color(0.753, 0.502, 1.0)
const GOLD := Color("ffc277")
const HEADER := Color("f3e6ff")
const LABEL_SELECTED := Color("e8d8ff")
const MUTED := Color(0.91, 0.85, 1.0, 0.7)
const BODY := Color("ffffff")
const ROW_BG := Color(0.753, 0.502, 1.0, 0.13)
const TRACK := Color(0.91, 0.85, 1.0, 0.16)

## True while the card is open.
var active := false
## Selected row: 0 is VOLUME, 1 is FULLSCREEN.
var selected := 0
var audio: GameAudio
var _time := 0.0


func _ready() -> void:
	# Input must arrive while the tree is paused, so this node never inherits.
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	SaveData.ensure_loaded()
	audio = get_node_or_null("../../Audio") as GameAudio
	_ensure_action("settings_up", [KEY_UP, KEY_W], [JOY_BUTTON_DPAD_UP])
	_ensure_action("settings_down", [KEY_DOWN, KEY_S], [JOY_BUTTON_DPAD_DOWN])
	_ensure_action("settings_left", [KEY_LEFT, KEY_A], [JOY_BUTTON_DPAD_LEFT])
	_ensure_action("settings_right", [KEY_RIGHT, KEY_D], [JOY_BUTTON_DPAD_RIGHT])
	_ensure_action("settings_confirm", [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_J], [JOY_BUTTON_A])
	_ensure_action("settings_back", [KEY_ESCAPE, KEY_P], [JOY_BUTTON_B])


func open() -> void:
	SaveData.ensure_loaded()
	active = true
	visible = true
	selected = 0
	_time = 0.0
	queue_redraw()


func close() -> void:
	if not active:
		return
	_ui_sound(&"menu_back")
	active = false
	visible = false
	queue_redraw()
	closed.emit()


func _process(delta: float) -> void:
	if not active:
		return
	_time += delta
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not active:
		return
	if not (event is InputEventKey or event is InputEventJoypadButton):
		return
	# Catch every key and pad button while the card is open, so the title or
	# pause handlers behind it never see the same press.
	get_viewport().set_input_as_handled()
	if event is InputEventKey and event.echo:
		return
	if event.is_action_pressed("settings_back"):
		close()
	elif event.is_action_pressed("settings_up"):
		_move(-1)
	elif event.is_action_pressed("settings_down"):
		_move(1)
	elif event.is_action_pressed("settings_left"):
		_adjust(-1)
	elif event.is_action_pressed("settings_right"):
		_adjust(1)
	elif event.is_action_pressed("settings_confirm"):
		_confirm()


func _move(step: int) -> void:
	selected = (selected + step + ITEMS.size()) % ITEMS.size()
	_ui_sound(&"menu_move")
	queue_redraw()


func _adjust(step: int) -> void:
	if selected == 0:
		SaveData.set_volume(SaveData.master_volume + float(step) * SaveData.VOLUME_STEP)
		_ui_sound(&"menu_move")
	elif selected == 1:
		SaveData.set_fullscreen(not SaveData.fullscreen)
		_ui_sound(&"menu_confirm")
	queue_redraw()


func _confirm() -> void:
	if selected == 1:
		SaveData.set_fullscreen(not SaveData.fullscreen)
		_ui_sound(&"menu_confirm")
		queue_redraw()


func _ui_sound(id: StringName) -> void:
	if audio:
		audio.play(id)


func _right(font: Font, text: String, right_x: float, y: float, height: int, tint: Color) -> void:
	var text_width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x
	draw_string(font, Vector2(right_x - text_width, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, height, tint)


func _draw() -> void:
	if not active:
		return
	var font := ThemeDB.fallback_font
	var w := size.x
	var h := size.y
	var k := clampf(h / 720.0, 0.6, 2.0)
	draw_rect(Rect2(0, 0, w, h), Color(0.016, 0.016, 0.04, 0.74))
	var card_w := minf(520.0 * k, w - 40.0 * k)
	var card_h := 336.0 * k
	var card := Rect2((w - card_w) * 0.5, (h - card_h) * 0.5, card_w, card_h)
	draw_rect(card, CARD_BG)
	draw_rect(card, BORDER, false, 1.0)
	draw_rect(Rect2(card.position, Vector2(4.0 * k, card.size.y)), ACCENT)
	var x := card.position.x + 34.0 * k
	var inner_w := card.size.x - 68.0 * k
	draw_string(font, Vector2(x, card.position.y + 48.0 * k), "SETTINGS", HORIZONTAL_ALIGNMENT_LEFT, -1, int(26.0 * k), HEADER)
	draw_string(font, Vector2(x, card.position.y + 70.0 * k), "AUDIO AND DISPLAY", HORIZONTAL_ALIGNMENT_LEFT, -1, int(11.0 * k), MUTED)
	var line_y := card.position.y + 86.0 * k
	draw_line(Vector2(x, line_y), Vector2(x + inner_w, line_y), Color(0.753, 0.6, 1.0, 0.55), 1.0)
	var row0_top := card.position.y + 102.0 * k
	_draw_row(font, x, row0_top, inner_w, 72.0 * k, 0, "VOLUME", "%d%%" % roundi(SaveData.master_volume * 100.0), k)
	var row1_top := row0_top + 80.0 * k
	_draw_row(font, x, row1_top, inner_w, 56.0 * k, 1, "FULLSCREEN", "ON" if SaveData.fullscreen else "OFF", k)
	draw_string(font, Vector2(x, card.position.y + 264.0 * k), "CHANGES SAVE AUTOMATICALLY", HORIZONTAL_ALIGNMENT_LEFT, -1, int(10.0 * k), Color(0.91, 0.85, 1.0, 0.5))
	var hint := "UP / DOWN  SELECT     LEFT / RIGHT  ADJUST     ESC  CLOSE"
	var hint_w := font.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, int(11.0 * k)).x
	draw_string(font, Vector2((w - hint_w) * 0.5, card.end.y - 22.0 * k), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, int(11.0 * k), Color(0.627, 0.51, 0.784, 0.65))


func _draw_row(font: Font, x: float, top: float, width: float, height: float, index: int, label: String, value: String, k: float) -> void:
	var chosen := index == selected
	if chosen:
		draw_rect(Rect2(x, top, width, height), ROW_BG)
		draw_rect(Rect2(x, top, 3.0 * k, height), ACCENT)
	var label_tint := LABEL_SELECTED if chosen else Color(0.91, 0.85, 1.0, 0.72)
	var value_tint := GOLD if chosen else BODY
	var label_y := top + 24.0 * k
	draw_string(font, Vector2(x + 16.0 * k, label_y), label, HORIZONTAL_ALIGNMENT_LEFT, -1, int(16.0 * k), label_tint)
	_right(font, value, x + width - 16.0 * k, label_y, int(16.0 * k), value_tint)
	if index == 0:
		var track_x := x + 16.0 * k
		var track_w := width - 32.0 * k
		var track_y := top + 47.0 * k
		draw_rect(Rect2(track_x, track_y, track_w, 5.0 * k), TRACK)
		var fill := track_w * clampf(SaveData.master_volume, 0.0, 1.0)
		if fill > 0.0:
			draw_rect(Rect2(track_x, track_y, fill, 5.0 * k), ACCENT)
		draw_circle(Vector2(track_x + fill, track_y + 2.5 * k), 6.0 * k, Color("f6e7ff") if chosen else Color("d9c9ff"))


func _ensure_action(action: StringName, keys: Array, buttons: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, 0.2)
	for key in keys:
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)
	for button in buttons:
		var pad := InputEventJoypadButton.new()
		pad.button_index = button
		InputMap.action_add_event(action, pad)
