class_name TitleScreen
extends Control

## Title screen over Stage 01. It holds the tree paused and the stage idle until
## the player begins. Enter, Space or the gamepad A/Start begins the stage; Esc
## or the gamepad B quits. The screen is drawn in code with the existing HUNTIX
## wordmark from `art/huntix-logo-hd.png`; no new art is used.

## The player began the stage from the title screen.
signal started
## The player asked to quit from the title screen.
signal quit_requested

const INK := Color("101522")
const GOLD := Color("ffc277")
const VIOLET := Color("c3a0ff")
const MUTED := Color("c9c2d6")
const DIM := Color("9d94ad")
const LOGO := preload("res://art/huntix-logo-hd.png")
## The wordmark inside the square logo sheet.
const LOGO_REGION := Rect2(80, 348, 880, 284)

## True while the title screen still holds the game. False after begin().
var active := true

var _leaving := false


func _ready() -> void:
	# Input must arrive while the tree is paused, so this node never inherits.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_action("title_begin", [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE], [JOY_BUTTON_A, JOY_BUTTON_START])
	_ensure_action("title_quit", [KEY_ESCAPE], [JOY_BUTTON_B])
	# A restart reloads the scene after the first start: skip the title then.
	if GameState.begun:
		active = false
		visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if event.is_action_pressed("title_begin"):
		begin()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("title_quit"):
		quit_game()
		get_viewport().set_input_as_handled()


## Begins the stage once: hides the title, unpauses the tree and starts wave 1.
func begin() -> void:
	if not active or _leaving:
		return
	_leaving = true
	active = false
	visible = false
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
func quit_game() -> void:
	if _leaving:
		return
	_leaving = true
	active = false
	quit_requested.emit()
	get_tree().quit()


func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(Vector2.ZERO, size), INK)
	var block_h := 540.0
	var top := maxf(12.0, (h - block_h) * 0.5)
	var logo_w := 560.0
	var logo_h := logo_w * LOGO_REGION.size.y / LOGO_REGION.size.x
	draw_texture_rect_region(LOGO, Rect2((w - logo_w) * 0.5, top + 8, logo_w, logo_h), LOGO_REGION)
	centered("HUNT. ENTER. SURVIVE.", top + 232, 22, GOLD)
	var line_w := 140.0
	draw_line(Vector2((w - line_w) * 0.5, top + 254), Vector2((w + line_w) * 0.5, top + 254), VIOLET, 2)
	centered("STAGE 01", top + 288, 15, VIOLET)
	centered("CITY BREACH", top + 336, 40, Color.WHITE)
	centered("ENTER  /  SPACE  /  A  /  START   —   BEGIN", top + 410, 18, GOLD)
	centered("ESC  /  B   —   QUIT", top + 436, 14, DIM)
	centered("WASD  MOVE      SPACE  JUMP      SHIFT  BLINK      J  LIGHT      K  HEAVY", top + 500, 12, MUTED)


func centered(text: String, y: float, height: int, tint: Color) -> void:
	var font := ThemeDB.fallback_font
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x
	draw_string(font, Vector2((size.x - width) * 0.5, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, height, tint)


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
