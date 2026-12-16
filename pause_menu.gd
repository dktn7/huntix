class_name PauseMenu
extends Control

## Legacy pause menu adapted to the solo Stage 01 build. It opens on
## `GameState.paused_changed` while a run is live and uses the legacy pause art
## and layout: the PAUSED panel with Resume, Run Stats, Controls, Settings,
## Abandon Run and Quit to Title on the left, and the run stats or controls
## sheet on the right. Run Stats and Controls open inside the right sheet; Esc
## or gamepad B closes that sheet first. Settings opens the shared settings
## card over the pause screen. Abandon Run and Quit to Title each ask for a
## Yes/No confirm and then reload the scene at the title screen; the solo build
## has no hub, so both return to the title with a fresh run. Hub context and
## co-op quick pause are left out until they exist.

## The player resumed the run from the menu.
signal resumed
## The player confirmed Abandon Run. Emitted before the scene reloads.
signal run_abandoned
## The player confirmed Quit to Title. Emitted before the scene reloads.
signal quit_to_title_requested

const BACKGROUND := preload("res://art/ui/bg-pause.jpeg")
const ITEMS := ["Resume", "Run Stats", "Controls", "Settings", "Abandon Run", "Quit to Title"]
const ABANDON_TITLE := "Abandon Run?"
const ABANDON_MESSAGE := "End this run and return to the title? Current zone progress will reset."
const CONFIRM_TITLE := "Quit to Title?"
const CONFIRM_MESSAGE := "Quit to title? Current run progress will be lost for this session."

const PANEL_BG := Color(0.047, 0.027, 0.102, 0.52)
const CARD_BG := Color(0.035, 0.035, 0.078, 0.42)
const BORDER := Color(0.91, 0.85, 1.0, 0.2)
const ROW_LINE := Color(0.91, 0.85, 1.0, 0.12)
const TITLE_TEXT := Color("f6e7ff")
const SUBTITLE_TEXT := Color(0.84, 0.77, 0.95, 0.82)
const MENU_IDLE := Color(0.627, 0.51, 0.784, 0.58)
const MENU_SELECTED := Color("e8d8ff")
const HEADER_TEXT := Color("f3e6ff")
const BODY_TEXT := Color("ffffff")
const MUTED := Color(0.91, 0.85, 1.0, 0.7)
const ACCENT := Color(0.753, 0.502, 1.0)
const CONFIRM_SELECTED := Color(1.0, 0.63, 0.63, 0.72)
const CONFIRM_SELECTED_BG := Color(0.47, 0.157, 0.157, 0.45)

## True while the menu is open and the run is paused.
var active := false
## Selected menu row. 0 is Resume.
var selected := 0
## Right sheet: "", "stats" or "controls".
var panel := ""
## True while a confirm is open (Abandon Run or Quit to Title).
var confirm := false
## Confirm choice: false is No, true is Yes.
var confirm_yes := false
## Which confirm is open: "abandon" or "quit". Empty when none is open.
var confirm_action := ""

var game: GameState
var stage: Stage
var settings: SettingsMenu
var audio: GameAudio

var _time := 0.0


func _ready() -> void:
	# Input must arrive while the tree is paused, so this node never inherits.
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	game = get_node_or_null("../../GameState") as GameState
	stage = get_node_or_null("../../Stage") as Stage
	settings = get_node_or_null("../SettingsMenu") as SettingsMenu
	audio = get_node_or_null("../../Audio") as GameAudio
	if game:
		game.paused_changed.connect(_on_paused_changed)
	_ensure_action("pause_confirm", [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_J], [JOY_BUTTON_A])
	_ensure_action("pause_up", [KEY_UP, KEY_W], [JOY_BUTTON_DPAD_UP])
	_ensure_action("pause_down", [KEY_DOWN, KEY_S], [JOY_BUTTON_DPAD_DOWN])
	_ensure_action("pause_left", [KEY_LEFT, KEY_A], [JOY_BUTTON_DPAD_LEFT])
	_ensure_action("pause_right", [KEY_RIGHT, KEY_D], [JOY_BUTTON_DPAD_RIGHT])
	_ensure_action("pause_back", [KEY_NONE], [JOY_BUTTON_B])


func is_open() -> bool:
	return active


func _on_paused_changed(value: bool) -> void:
	if value and game and not game.at_title:
		_open()
	elif not value:
		_close()


func _open() -> void:
	active = true
	visible = true
	selected = 0
	panel = ""
	confirm = false
	confirm_yes = false
	confirm_action = ""
	_time = 0.0
	queue_redraw()


func _close() -> void:
	if active:
		_ui_sound(&"menu_back")
	active = false
	visible = false
	panel = ""
	confirm = false
	confirm_action = ""
	queue_redraw()


func _process(delta: float) -> void:
	if not active:
		return
	_time += delta
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventKey and event.echo:
		return
	if event.is_action_pressed("pause_back"):
		if not handle_back() and game:
			game.set_paused(false)
		get_viewport().set_input_as_handled()
		return
	if confirm:
		if event.is_action_pressed("pause_left") or event.is_action_pressed("pause_right") or event.is_action_pressed("pause_up") or event.is_action_pressed("pause_down"):
			confirm_yes = not confirm_yes
			_ui_sound(&"menu_move")
			queue_redraw()
			get_viewport().set_input_as_handled()
		elif event.is_action_pressed("pause_confirm"):
			_resolve_confirm()
			get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause_up"):
		_move(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause_down"):
		_move(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause_confirm"):
		_activate()
		get_viewport().set_input_as_handled()


## Called by GameState when the pause key is pressed while the run is paused.
## Closes the confirm or the right sheet first. Returns true when it used the
## press; false means the press should resume the run.
func handle_back() -> bool:
	if not active:
		return false
	if confirm:
		confirm = false
		confirm_action = ""
		_ui_sound(&"menu_back")
		queue_redraw()
		return true
	if panel != "":
		panel = ""
		_ui_sound(&"menu_back")
		queue_redraw()
		return true
	return false


func _move(step: int) -> void:
	selected = (selected + step + ITEMS.size()) % ITEMS.size()
	_ui_sound(&"menu_move")
	queue_redraw()


func _activate() -> void:
	if selected != 0:
		_ui_sound(&"menu_confirm")
	match selected:
		0:
			if game:
				game.set_paused(false)
			resumed.emit()
		1:
			panel = "" if panel == "stats" else "stats"
			queue_redraw()
		2:
			panel = "" if panel == "controls" else "controls"
			queue_redraw()
		3:
			panel = ""
			if settings:
				settings.open()
			queue_redraw()
		4:
			confirm = true
			confirm_yes = false
			confirm_action = "abandon"
			queue_redraw()
		5:
			confirm = true
			confirm_yes = false
			confirm_action = "quit"
			queue_redraw()


## Heading of the open confirm. Empty when no confirm is open.
func confirm_title() -> String:
	if not confirm:
		return ""
	return ABANDON_TITLE if confirm_action == "abandon" else CONFIRM_TITLE


## Body text of the open confirm. Empty when no confirm is open.
func confirm_message() -> String:
	if not confirm:
		return ""
	return ABANDON_MESSAGE if confirm_action == "abandon" else CONFIRM_MESSAGE


func _resolve_confirm() -> void:
	if not confirm:
		return
	var action := confirm_action
	confirm = false
	confirm_action = ""
	_ui_sound(&"menu_confirm" if confirm_yes else &"menu_back")
	if confirm_yes:
		if action == "abandon":
			run_abandoned.emit()
		else:
			quit_to_title_requested.emit()
		if game:
			game.quit_to_title()
	queue_redraw()


func _ui_sound(id: StringName) -> void:
	if audio:
		audio.play(id)


func _stat_rows() -> Array:
	var wave := "-"
	var kills := 0
	var downs := 0
	var total_downs := 0
	var time := 0.0
	var dealt := 0
	var taken := 0
	var essence := 0
	var earned := 0
	if stage:
		if stage.state != Stage.IDLE:
			wave = "%d / %d" % [maxi(stage.wave, 1), Stage.WAVES.size()]
		kills = stage.kills
		downs = stage.deaths
		total_downs = stage.max_deaths
		time = stage.elapsed
		if stage.stats:
			dealt = roundi(stage.stats.damage_dealt)
			taken = roundi(stage.stats.damage_taken)
			earned = stage.stats.essence_earned
		if stage.essence:
			essence = stage.essence.amount
	return [
		["WAVE", wave],
		["KILLS", str(kills)],
		["DAMAGE DEALT", str(dealt)],
		["DAMAGE TAKEN", str(taken)],
		["ESSENCE HELD", str(essence)],
		["ESSENCE EARNED", str(earned)],
		["DOWNS", "%d / %d" % [downs, total_downs]],
		["TIME", _clock(time)],
	]


func _record_rows() -> Array:
	SaveData.ensure_loaded()
	return [
		["CLEARS", str(SaveData.clears)],
		["BEST TIME", "-" if SaveData.best_time <= 0.0 else _clock(SaveData.best_time)],
		["MOST KILLS", str(SaveData.best_kills) if SaveData.runs > 0 else "-"],
		["MOST ESSENCE", str(SaveData.best_essence) if SaveData.runs > 0 else "-"],
	]


func _clock(seconds: float) -> String:
	var whole := maxi(0, int(seconds))
	return "%d:%02d" % [whole / 60, whole % 60]


func _draw() -> void:
	if not active:
		return
	var w := size.x
	var h := size.y
	var k := clampf(h / 720.0, 0.6, 2.0)
	_draw_cover(BACKGROUND)
	_gradient(Rect2(0, 0, w, h), Color(0.024, 0.02, 0.05, 0.62), Color(0.08, 0.03, 0.1, 0.72))
	# Gate arch shadows, rift and floor glow from the legacy pause screen.
	var gate := Color(0.016, 0.008, 0.047, 0.84)
	_gradient(Rect2(w * 0.20, 0, w * 0.15, h), Color(gate, 0.0), Color(gate, 0.9))
	_gradient(Rect2(w * 0.35, 0, w * 0.07, h), Color(gate, 0.9), Color(gate, 0.0))
	_gradient(Rect2(w * 0.58, 0, w * 0.07, h), Color(gate, 0.0), Color(gate, 0.9))
	_gradient(Rect2(w * 0.65, 0, w * 0.15, h), Color(gate, 0.9), Color(gate, 0.0))
	var pulse := 0.5 + 0.5 * sin(_time * TAU / 4.0)
	var rift_x := w * 0.5
	var rift_alpha := 0.62 + 0.38 * pulse
	draw_line(Vector2(rift_x, 0), Vector2(rift_x, h * 0.55), Color(0.75, 0.5, 1.0, 0.14 * rift_alpha), 14.0 * k)
	draw_line(Vector2(rift_x, 0), Vector2(rift_x, h * 0.55), Color(0.75, 0.5, 1.0, 0.35 * rift_alpha), 5.0 * k)
	draw_line(Vector2(rift_x, 0), Vector2(rift_x, h * 0.55), Color(0.85, 0.6, 1.0, rift_alpha), maxf(1.0, 1.5 * k))
	var floor_y := h * 0.73
	var floor_w := w * (0.32 + 0.12 * pulse)
	var floor_a := 0.45 + 0.45 * pulse
	draw_line(Vector2(w * 0.5 - floor_w * 0.5, floor_y), Vector2(w * 0.5 + floor_w * 0.5, floor_y), Color(0.47, 0.13, 0.8, 0.16 * floor_a), 16.0 * k)
	draw_line(Vector2(w * 0.5 - floor_w * 0.5, floor_y), Vector2(w * 0.5 + floor_w * 0.5, floor_y), Color(0.6, 0.27, 0.95, 0.55 * floor_a), 3.0 * k)
	draw_line(Vector2(w * 0.5 - floor_w * 0.5, floor_y), Vector2(w * 0.5 + floor_w * 0.5, floor_y), Color(0.75, 0.42, 1.0, floor_a), maxf(1.0, 1.5 * k))

	var margin := 28.0 * k
	var gap := 16.0 * k
	var inner_w := w - margin * 2.0
	var inner_h := h - margin * 2.0
	var left_w := inner_w * 0.54
	var right_w := inner_w - left_w - gap
	var left := Rect2(margin, margin, left_w, inner_h)
	var right := Rect2(margin + left_w + gap, margin, right_w, inner_h)

	_draw_left(left, k)
	_draw_right(right, k)
	if confirm:
		_draw_confirm(w, h, k)


func _draw_left(rect: Rect2, k: float) -> void:
	var font := ThemeDB.fallback_font
	draw_rect(rect, PANEL_BG)
	draw_rect(rect, BORDER, false, 1.0)
	var x := rect.position.x + 30.0 * k
	var width := rect.size.x - 60.0 * k
	var title_y := rect.position.y + 72.0 * k
	draw_string(font, Vector2(x, title_y), "PAUSED", HORIZONTAL_ALIGNMENT_LEFT, -1, int(46.0 * k), Color(0.42, 0.2, 0.74, 0.45))
	draw_string(font, Vector2(x - 1.5 * k, title_y), "PAUSED", HORIZONTAL_ALIGNMENT_LEFT, -1, int(46.0 * k), TITLE_TEXT)
	draw_string(font, Vector2(x, title_y + 24.0 * k), "THE HUNT WAITS FOR YOUR COMMAND", HORIZONTAL_ALIGNMENT_LEFT, -1, int(12.0 * k), SUBTITLE_TEXT)
	var line_y := title_y + 42.0 * k
	draw_line(Vector2(x, line_y), Vector2(x + width, line_y), Color(0.753, 0.6, 1.0, 0.55), 1.0)
	draw_line(Vector2(x, line_y), Vector2(x + width, line_y), Color(0.753, 0.5, 1.0, 0.14), 8.0 * k)
	var menu_y := line_y + 38.0 * k
	var step := 50.0 * k
	for i in ITEMS.size():
		var chosen := i == selected
		var tint := MENU_SELECTED if chosen else MENU_IDLE
		var text: String = ITEMS[i].to_upper()
		var y := menu_y + i * step
		if chosen:
			draw_string(font, Vector2(x, y), ">", HORIZONTAL_ALIGNMENT_LEFT, -1, int(17.0 * k), tint)
			for offset in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
				draw_string(font, Vector2(x + 20.0 * k, y) + offset * k, text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(18.0 * k), Color(0.71, 0.39, 1.0, 0.4))
		draw_string(font, Vector2(x + 20.0 * k, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(18.0 * k), tint)
		var row_line := y + 16.0 * k
		draw_line(Vector2(x, row_line), Vector2(x + width, row_line), ROW_LINE, 1.0)
	draw_string(font, Vector2(x, rect.end.y - 22.0 * k), "UP / DOWN  SELECT     ENTER  CONFIRM     ESC  RESUME", HORIZONTAL_ALIGNMENT_LEFT, -1, int(11.0 * k), Color(0.627, 0.51, 0.784, 0.65))


func _draw_right(rect: Rect2, k: float) -> void:
	var font := ThemeDB.fallback_font
	draw_rect(rect, Color(0.063, 0.047, 0.114, 0.5))
	draw_rect(rect, BORDER, false, 1.0)
	var x := rect.position.x + 24.0 * k
	var y0 := rect.position.y + 24.0 * k
	var width := rect.size.x - 48.0 * k
	if panel == "stats":
		draw_string(font, Vector2(x, y0 + 18.0 * k), "RUN STATS", HORIZONTAL_ALIGNMENT_LEFT, -1, int(18.0 * k), HEADER_TEXT)
		var start_y := y0 + 38.0 * k
		var card_h := 62.0 * k
		var row_gap := 10.0 * k
		_draw_stat_cards(font, x, start_y, _stat_rows(), width, k)
		var records_y := start_y + 4.0 * (card_h + row_gap) + 22.0 * k
		draw_string(font, Vector2(x, records_y), "RECORDS", HORIZONTAL_ALIGNMENT_LEFT, -1, int(16.0 * k), HEADER_TEXT)
		_draw_stat_cards(font, x, records_y + 14.0 * k, _record_rows(), width, k)
	elif panel == "controls":
		draw_string(font, Vector2(x, y0 + 18.0 * k), "CONTROLS", HORIZONTAL_ALIGNMENT_LEFT, -1, int(18.0 * k), HEADER_TEXT)
		var rows := [
			["MOVE", "WASD", "L STICK"],
			["JUMP", "SPACE", "A"],
			["BLINK", "L SHIFT", "B"],
			["LIGHT ATTACK", "J", "X"],
			["HEAVY ATTACK", "K", "Y"],
			["PAUSE", "ESC", "START"],
			["RESTART", "R", "BACK"],
			["UPGRADES", "1 / 2", "-"],
			["CARDS", "A / D, ENTER", "D-PAD, A"],
		]
		var table_y := y0 + 48.0 * k
		var col_action := x
		var col_key := x + width * 0.44
		var col_pad := x + width * 0.74
		draw_string(font, Vector2(col_action, table_y), "ACTION", HORIZONTAL_ALIGNMENT_LEFT, -1, int(10.0 * k), MUTED)
		draw_string(font, Vector2(col_key, table_y), "KEYBOARD", HORIZONTAL_ALIGNMENT_LEFT, -1, int(10.0 * k), MUTED)
		draw_string(font, Vector2(col_pad, table_y), "GAMEPAD", HORIZONTAL_ALIGNMENT_LEFT, -1, int(10.0 * k), MUTED)
		var header_line := table_y + 10.0 * k
		draw_line(Vector2(x, header_line), Vector2(x + width, header_line), BORDER, 1.0)
		var row_step := 30.0 * k
		for i in rows.size():
			var y := header_line + 24.0 * k + i * row_step
			draw_string(font, Vector2(col_action, y), str(rows[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(12.0 * k), Color(0.84, 0.77, 0.95, 0.92))
			draw_string(font, Vector2(col_key, y), str(rows[i][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(13.0 * k), BODY_TEXT)
			draw_string(font, Vector2(col_pad, y), str(rows[i][2]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(13.0 * k), BODY_TEXT)
			draw_line(Vector2(x, y + 8.0 * k), Vector2(x + width, y + 8.0 * k), Color(0.91, 0.85, 1.0, 0.08), 1.0)


func _draw_stat_cards(font: Font, x: float, start_y: float, rows: Array, width: float, k: float) -> void:
	var col_gap := 12.0 * k
	var col_w := (width - col_gap) * 0.5
	var card_h := 62.0 * k
	var row_gap := 10.0 * k
	for i in rows.size():
		var col := i % 2
		var row := i / 2
		var card := Rect2(x + col * (col_w + col_gap), start_y + row * (card_h + row_gap), col_w, card_h)
		draw_rect(card, CARD_BG)
		draw_rect(card, Color(0.91, 0.85, 1.0, 0.14), false, 1.0)
		draw_string(font, Vector2(card.position.x + 10.0 * k, card.position.y + 22.0 * k), str(rows[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(10.0 * k), MUTED)
		draw_string(font, Vector2(card.position.x + 10.0 * k, card.position.y + 46.0 * k), str(rows[i][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, int(15.0 * k), BODY_TEXT)


func _draw_confirm(w: float, h: float, k: float) -> void:
	var font := ThemeDB.fallback_font
	draw_rect(Rect2(0, 0, w, h), Color(0.016, 0.016, 0.04, 0.72))
	var card_w := minf(520.0 * k, w - 40.0 * k)
	var card_h := 188.0 * k
	var card := Rect2((w - card_w) * 0.5, (h - card_h) * 0.5, card_w, card_h)
	draw_rect(card, Color(0.071, 0.047, 0.122, 0.96))
	draw_rect(card, Color(0.91, 0.85, 1.0, 0.32), false, 1.0)
	var pad := 28.0 * k
	draw_string(font, Vector2(card.position.x + pad, card.position.y + 46.0 * k), confirm_title().to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, int(20.0 * k), BODY_TEXT)
	draw_multiline_string(font, Vector2(card.position.x + pad, card.position.y + 76.0 * k), confirm_message(), HORIZONTAL_ALIGNMENT_LEFT, card_w - pad * 2.0, int(13.0 * k), 2, Color(0.91, 0.85, 1.0, 0.85))
	var btn_gap := 12.0 * k
	var btn_w := (card_w - pad * 2.0 - btn_gap) * 0.5
	var btn_h := 38.0 * k
	var btn_y := card.end.y - 26.0 * k - btn_h
	for i in 2:
		var chosen := (i == 0) == confirm_yes
		var btn := Rect2(card.position.x + pad + i * (btn_w + btn_gap), btn_y, btn_w, btn_h)
		draw_rect(btn, CONFIRM_SELECTED_BG if chosen else Color(0.035, 0.035, 0.078, 0.55))
		draw_rect(btn, CONFIRM_SELECTED if chosen else Color(0.91, 0.85, 1.0, 0.24), false, 1.0 if not chosen else 2.0)
		var label: String = "YES" if i == 0 else "NO"
		var lw := font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, int(13.0 * k)).x
		draw_string(font, Vector2(btn.position.x + (btn.size.x - lw) * 0.5, btn.position.y + btn.size.y * 0.62), label, HORIZONTAL_ALIGNMENT_LEFT, -1, int(13.0 * k), BODY_TEXT)


func _gradient(rect: Rect2, top: Color, bottom: Color) -> void:
	draw_polygon(
		PackedVector2Array([
			rect.position,
			Vector2(rect.end.x, rect.position.y),
			rect.end,
			Vector2(rect.position.x, rect.end.y),
		]),
		PackedColorArray([top, top, bottom, bottom])
	)


func _draw_cover(tex: Texture2D) -> void:
	var ts := tex.get_size()
	var s := maxf(size.x / ts.x, size.y / ts.y)
	var src := Rect2((ts.x - size.x / s) * 0.5, (ts.y - size.y / s) * 0.5, size.x / s, size.y / s)
	draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size), src, Color.WHITE)


func _ensure_action(action: StringName, keys: Array, buttons: Array) -> void:
	if InputMap.has_action(action):
		return
	InputMap.add_action(action, 0.2)
	for key in keys:
		if key == KEY_NONE:
			continue
		var event := InputEventKey.new()
		event.physical_keycode = key
		InputMap.action_add_event(action, event)
	for button in buttons:
		var pad := InputEventJoypadButton.new()
		pad.button_index = button
		InputMap.action_add_event(action, pad)
