class_name TitleScreen
extends Control

## Title screen over Stage 01, ported from the legacy HUNTIX title screen.
## It uses the legacy screen art from `art/ui/`: `title-bg.jpeg` as the
## background and the futuristic wordmark. The rift, floor glow, embers and
## fade-ins are drawn in code to match the legacy layout. The tree stays
## paused and the stage idle until the player picks "Enter the Hunt".
## Enter, Space, Z or gamepad A/Start confirms; Up/Down (W/S, pad D-pad)
## moves the menu; Esc or gamepad B quits. The Settings row opens the shared
## settings card over the title.

## The player began the stage from the title screen.
signal started
## The player asked to quit from the title screen.
signal quit_requested

const BACKGROUND := preload("res://art/ui/title-bg.jpeg")
const LOGO := preload("res://art/ui/huntix-logo-futuristic.png")

const VOID := Color("06050d")
const MID := Color("0c0618")
const LOW := Color("14061a")
const LORE := Color("ffffff")
const SUBTITLE := Color("d1c1ff")
const MENU_IDLE := Color(0.627, 0.51, 0.784, 0.55)
const MENU_SELECTED := Color("e8d8ff")
const BADGE := Color(0.588, 0.47, 0.784, 0.35)
const HINT := Color(0.588, 0.47, 0.784, 0.3)

## Menu rows that fit the current build: no co-op or credits yet.
const MENU_ITEMS := ["Enter the Hunt", "Settings", "Quit"]

## True while the title screen still holds the game. False after begin().
var active := true
## Selected menu row, 0 is "Enter the Hunt".
var selected := 0

var settings: SettingsMenu
var audio: GameAudio
var _leaving := false
var _time := 0.0
var _spawn_timer := 0.0
var _embers: Array[Dictionary] = []


func _ready() -> void:
	# Input must arrive while the tree is paused, so this node never inherits.
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ensure_action("title_begin", [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_Z], [JOY_BUTTON_A, JOY_BUTTON_START])
	_ensure_action("title_quit", [KEY_ESCAPE], [JOY_BUTTON_B])
	_ensure_action("title_up", [KEY_UP, KEY_W], [JOY_BUTTON_DPAD_UP])
	_ensure_action("title_down", [KEY_DOWN, KEY_S], [JOY_BUTTON_DPAD_DOWN])
	_ensure_action("title_back", [KEY_ESCAPE], [JOY_BUTTON_B])
	settings = get_node_or_null("../SettingsMenu") as SettingsMenu
	audio = get_node_or_null("../../Audio") as GameAudio
	# A restart reloads the scene after the first start: skip the title then.
	if GameState.begun:
		active = false
		visible = false
		set_process(false)


func _process(delta: float) -> void:
	if not active:
		return
	_time += delta
	_spawn_embers(delta)
	var floor_y := size.y * 0.645
	var alive: Array[Dictionary] = []
	for ember in _embers:
		ember.age = float(ember.age) + delta
		if float(ember.age) < float(ember.life):
			alive.append(ember)
	_embers = alive
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventKey and event.echo:
		return
	if event.is_action_pressed("title_begin"):
		_confirm()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("title_up"):
		_move(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("title_down"):
		_move(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("title_quit"):
		_ui_sound(&"menu_back")
		quit_game()
		get_viewport().set_input_as_handled()


func _move(step: int) -> void:
	selected = (selected + step + MENU_ITEMS.size()) % MENU_ITEMS.size()
	_ui_sound(&"menu_move")
	queue_redraw()


func _confirm() -> void:
	if selected == 0:
		_ui_sound(&"menu_confirm")
		begin()
	elif selected == 1:
		_ui_sound(&"menu_confirm")
		if settings:
			settings.open()
	else:
		_ui_sound(&"menu_confirm")
		quit_game()


## Begins the stage once: hides the title, unpauses the tree and starts wave 1.
func begin() -> void:
	if not active or _leaving:
		return
	_leaving = true
	active = false
	visible = false
	set_process(false)
	queue_redraw()
	var game := get_node_or_null("../../GameState") as GameState
	if game:
		game.begin_run()
	else:
		var stage := get_node_or_null("../../Stage") as Stage
		if stage:
			stage.start()
	started.emit()


## Ends the game from the title screen.
func _ui_sound(id: StringName) -> void:
	if audio:
		audio.play(id)


func quit_game() -> void:
	if _leaving:
		return
	_leaving = true
	active = false
	set_process(false)
	quit_requested.emit()
	get_tree().quit()


func _spawn_embers(delta: float) -> void:
	_spawn_timer -= delta
	var spawned := 0
	while _spawn_timer <= 0.0 and spawned < 4:
		_add_ember()
		_spawn_timer += 0.6 if _time > 1.6 else 0.2
		spawned += 1


func _add_ember() -> void:
	var hue := 260.0 + randf() * 60.0
	_embers.append({
		"x": size.x * (0.30 + randf() * 0.40),
		"drift": (randf() - 0.5) * 80.0 * _scale(),
		"size": (2.0 + randf() * 3.0) * _scale(),
		"hue": hue,
		"age": 0.0,
		"life": 4.0 + randf() * 5.0,
	})


func _scale() -> float:
	return clampf(size.y / 720.0, 0.6, 2.0)


func _draw() -> void:
	var w := size.x
	var h := size.y
	var k := _scale()
	_draw_cover(BACKGROUND)
	# Dark gradient and bottom energy wash from the legacy overlay.
	_gradient(Rect2(0, 0, w, h * 0.4), Color(VOID, 0.65), Color(MID, 0.65))
	_gradient(Rect2(0, h * 0.4, w, h * 0.6), Color(MID, 0.65), Color(LOW, 0.65))
	_gradient(Rect2(w * 0.1, h * 0.55, w * 0.8, h * 0.45), Color(0.35, 0.1, 0.55, 0.0), Color(0.3, 0.08, 0.5, 0.25))
	# Gate arch shadows on the left and right.
	var gate := Color(0.016, 0.008, 0.047, 0.9)
	_gradient(Rect2(w * 0.20, 0, w * 0.15, h), Color(gate, 0.0), Color(gate, 0.92))
	_gradient(Rect2(w * 0.35, 0, w * 0.07, h), Color(gate, 0.92), Color(gate, 0.0))
	_gradient(Rect2(w * 0.58, 0, w * 0.07, h), Color(gate, 0.0), Color(gate, 0.92))
	_gradient(Rect2(w * 0.65, 0, w * 0.15, h), Color(gate, 0.92), Color(gate, 0.0))
	# Central rift, breathing with a 4 s pulse.
	var pulse := 0.5 + 0.5 * sin(_time * TAU / 4.0)
	var rift_x := w * 0.5
	var rift_top := 0.0
	var rift_bottom := h * 0.55
	var rift_alpha := 0.6 + 0.4 * pulse
	draw_line(Vector2(rift_x, rift_top), Vector2(rift_x, rift_bottom), Color(0.6, 0.2, 1.0, 0.12 * rift_alpha), 14.0 * k)
	draw_line(Vector2(rift_x, rift_top), Vector2(rift_x, rift_bottom), Color(0.6, 0.2, 1.0, 0.35 * rift_alpha), 5.0 * k)
	draw_line(Vector2(rift_x, rift_top), Vector2(rift_x, rift_bottom), Color(0.85, 0.55, 1.0, rift_alpha), maxf(1.0, 1.5 * k))
	var crack_y := h * 0.30
	var crack := 40.0 * k
	draw_line(Vector2(rift_x, crack_y), Vector2(rift_x + crack * cos(-0.436), crack_y + crack * sin(-0.436)), Color(0.6, 0.2, 1.0, 0.7 * rift_alpha), maxf(1.0, k))
	draw_line(Vector2(rift_x, crack_y), Vector2(rift_x - crack * cos(-0.436), crack_y + crack * sin(-0.436)), Color(0.6, 0.2, 1.0, 0.7 * rift_alpha), maxf(1.0, k))
	# Floor glow under the logo, 4 s pulse from 30vw to 42vw.
	var floor_y := h * 0.645
	var floor_w := w * (0.30 + 0.12 * pulse)
	var floor_a := 0.5 + 0.4 * pulse
	var f_left := w * 0.5 - floor_w * 0.5
	var f_right := w * 0.5 + floor_w * 0.5
	draw_line(Vector2(f_left, floor_y), Vector2(f_right, floor_y), Color(0.47, 0.13, 0.8, 0.16 * floor_a), 16.0 * k)
	draw_line(Vector2(f_left, floor_y), Vector2(f_right, floor_y), Color(0.55, 0.2, 0.9, 0.55 * floor_a), 3.0 * k)
	draw_line(Vector2(f_left, floor_y), Vector2(f_right, floor_y), Color(0.67, 0.27, 1.0, floor_a), maxf(1.0, 1.5 * k))
	_draw_embers(floor_y, h * 0.6)
	_draw_text(w, h, k)


func _draw_embers(floor_y: float, rise: float) -> void:
	for ember in _embers:
		var age: float = ember.age
		var life: float = ember.life
		var p := clampf(age / life, 0.0, 1.0)
		var alpha := 0.0
		if p < 0.1:
			alpha = p / 0.1 * 0.9
		elif p < 0.8:
			alpha = 0.9 - (p - 0.1) / 0.7 * 0.3
		else:
			alpha = 0.6 * (1.0 - (p - 0.8) / 0.2)
		var pos := Vector2(float(ember.x) + float(ember.drift) * p, floor_y - rise * p)
		var radius := float(ember.size) * (1.0 - 0.7 * p) * 0.5
		var tint := Color.from_hsv(float(ember.hue) / 360.0, 0.8, 0.72, alpha)
		draw_circle(pos, radius * 2.4, Color(tint, alpha * 0.25))
		draw_circle(pos, maxf(0.6, radius), tint)


func _draw_text(w: float, h: float, k: float) -> void:
	var font := ThemeDB.fallback_font
	# Version badge, top-left.
	draw_string(font, Vector2(18.0 * k, 24.0 * k), "Huntix v0.1", HORIZONTAL_ALIGNMENT_LEFT, -1, int(11.0 * k), BADGE)
	# Logo reveal: fade up from 0.3 s to 1.5 s.
	var logo_a := clampf((_time - 0.3) / 1.2, 0.0, 1.0)
	var logo_ease := 1.0 - pow(1.0 - logo_a, 3.0)
	var logo_w := clampf(w * 0.40, 280.0, 600.0)
	var logo_top := -0.07 * h
	var logo_scale := 0.94 + 0.06 * logo_ease
	var logo_size := logo_w * logo_scale
	var logo_y := logo_top + (logo_w - logo_size) * 0.5 - 30.0 * k * (1.0 - logo_ease)
	draw_texture_rect(LOGO, Rect2((w - logo_size) * 0.5, logo_y, logo_size, logo_size), false, Color(1, 1, 1, logo_ease))
	# Lore tagline and subtitle.
	var lore_a := clampf((_time - 0.8) / 1.0, 0.0, 1.0)
	var lore_y := 0.555 * h + 10.0 * k * (1.0 - lore_a)
	_centered(font, "The Gate is open. The Hunt has no end.", lore_y, int(14.0 * k), Color(LORE, lore_a))
	var sub_a := clampf((_time - 1.0) / 1.0, 0.0, 1.0)
	var sub_y := 0.585 * h + 10.0 * k * (1.0 - sub_a)
	_centered(font, "Four hunters. Infinite rifts. One order — Huntrix.", sub_y, int(12.0 * k), Color(SUBTITLE, sub_a))
	# Menu.
	var menu_a := clampf((_time - 1.1) / 1.0, 0.0, 1.0)
	var menu_y := 0.675 * h + 10.0 * k * (1.0 - menu_a)
	var step := 36.0 * k
	var menu_size := int(16.0 * k)
	for i in MENU_ITEMS.size():
		var chosen := i == selected
		var tint := Color(MENU_SELECTED, menu_a) if chosen else Color(MENU_IDLE, MENU_IDLE.a * menu_a)
		var text: String = MENU_ITEMS[i].to_upper()
		var text_w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, menu_size).x
		var x := (w - text_w) * 0.5
		var y := menu_y + i * step
		if chosen:
			var chev := ">"
			draw_string(font, Vector2(x - 20.0 * k, y), chev, HORIZONTAL_ALIGNMENT_LEFT, -1, menu_size, tint)
			# Soft violet glow behind the selected row.
			for offset in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
				draw_string(font, Vector2(x, y) + offset, text, HORIZONTAL_ALIGNMENT_LEFT, -1, menu_size, Color(0.71, 0.39, 1.0, 0.35 * menu_a))
		draw_string(font, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, menu_size, tint)
	# Controls hint, bottom.
	_centered(font, "↑↓  NAVIGATE      ENTER / Z  CONFIRM      ESC  QUIT", h - 14.0 * k, int(10.0 * k), HINT)


func _centered(font: Font, text: String, y: float, height: int, tint: Color) -> void:
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x
	draw_string(font, Vector2((size.x - width) * 0.5, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, height, tint)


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
	var scale := maxf(size.x / ts.x, size.y / ts.y)
	var src := Rect2((ts.x - size.x / scale) * 0.5, (ts.y - size.y / scale) * 0.5, size.x / scale, size.y / scale)
	draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size), src, Color.WHITE)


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
