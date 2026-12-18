class_name CardScreen
extends Control

## Level-up card screen over Stage 01, adapted from the legacy card screen and
## drawn in the HUD style. When `Cards` opens a pick, the tree pauses, the
## screen dims and three cards slide up in a row with a read-only build panel
## below. Left/Right or A/D (D-pad on a pad) moves the pick, Enter or gamepad A
## confirms, and keys 1, 2, 3 pick that card at once. Input is ignored during
## the 0.12 s entrance, so an attack or jump key pressed as the pick opens
## cannot choose a card by accident. Esc does not close the screen: the player
## must pick a card. The tree resumes on the pick, or when the run resets
## (`Stage.stop()`, a new run or a reload).

signal card_picked(id: StringName)

const INK := Color("0b0d1ae8")
const GOLD := Color("ffc277")
const VIOLET := Color("c3a0ff")
const MUTED := Color("c9c2d6")
const LOCKED := Color("6d6680")
const CARD_BG := Color(0.043, 0.05, 0.102, 0.96)
const CARD_BORDER := Color(0.91, 0.85, 1.0, 0.22)
const CARD_SELECTED := Color(0.753, 0.6, 1.0, 1.0)
const DIM := Color(0.016, 0.016, 0.04, 0.8)
const ACCENTS := {
	"POWER": GOLD,
	"MOBILITY": Color("8bd4ff"),
	"SURVIVAL": Color("ff8f9c"),
	"ARCANE": Color("8bd4ff"),
	"SPELL MOD": VIOLET,
}

## True while a pick is on screen.
var active := false
## Selected card index, 0 to 2.
var selected := 0
## Cards of the open pick, from `Cards`.
var choices: Array[StringName] = []
## Level of the open pick.
var level := 0
## Seconds after opening during which input is ignored (entrance animation).
const INPUT_GUARD := 0.12

var cards: Cards
var stage: Stage
var actor: CharacterBody3D
var audio: GameAudio

var _time := 0.0
var _paused := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	stage = get_node_or_null("../../Stage") as Stage
	actor = get_node_or_null("../../Dabik") as CharacterBody3D
	audio = get_node_or_null("../../Audio") as GameAudio
	cards = stage.get_node_or_null("Cards") as Cards if stage else null
	if cards:
		cards.offered.connect(_on_offered)
		cards.picked.connect(_on_picked)
		cards.changed.connect(_on_cards_changed)
	_ensure_action("card_left", [KEY_LEFT, KEY_A], [JOY_BUTTON_DPAD_LEFT])
	_ensure_action("card_right", [KEY_RIGHT, KEY_D], [JOY_BUTTON_DPAD_RIGHT])
	# Only Enter confirms: attack (J) and jump (Space) must not pick a card by
	# accident when a level-up opens in the middle of a fight.
	_ensure_action("card_confirm", [KEY_ENTER, KEY_KP_ENTER], [JOY_BUTTON_A])


func is_open() -> bool:
	return active


func _on_offered(offer: Array, offer_level: int) -> void:
	choices.clear()
	for id in offer:
		choices.append(id)
	if choices.is_empty():
		return
	level = offer_level
	selected = 0
	active = true
	visible = true
	_time = 0.0
	# The game fully pauses while the cards are on screen.
	if not get_tree().paused:
		get_tree().paused = true
		_paused = true
	queue_redraw()


func _on_picked(_id: StringName, _offer_level: int) -> void:
	if active:
		_close()


func _on_cards_changed() -> void:
	if active and (cards == null or not cards.is_open()):
		_close()


func _close() -> void:
	active = false
	visible = false
	choices.clear()
	if _paused:
		_paused = false
		get_tree().paused = false
	queue_redraw()


func _process(delta: float) -> void:
	if not active:
		return
	_time += delta
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if not active or _time < INPUT_GUARD:
		return
	if event is InputEventKey and event.echo:
		return
	if event.is_action_pressed("card_left"):
		_move(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("card_right"):
		_move(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("card_confirm"):
		_confirm()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed:
		var key := event as InputEventKey
		var code := key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		var number := -1
		match code:
			KEY_1, KEY_KP_1:
				number = 0
			KEY_2, KEY_KP_2:
				number = 1
			KEY_3, KEY_KP_3:
				number = 2
		if number >= 0 and number < choices.size():
			selected = number
			_confirm()
			get_viewport().set_input_as_handled()


func _move(step: int) -> void:
	if choices.is_empty():
		return
	selected = (selected + step + choices.size()) % choices.size()
	_ui_sound(&"menu_move")
	queue_redraw()


func _confirm() -> void:
	if cards == null or not cards.is_open():
		return
	var id: StringName = choices[selected] if selected < choices.size() else &""
	_ui_sound(&"menu_confirm")
	if cards.pick(selected):
		card_picked.emit(id)
		# `_on_picked` closes the screen and resumes the tree.


func _ui_sound(id: StringName) -> void:
	if audio:
		audio.play(id)


func _draw() -> void:
	if not active or choices.is_empty():
		return
	var font := ThemeDB.fallback_font
	var w := size.x
	var h := size.y
	var k := clampf(h / 720.0, 0.6, 2.0)
	var appear := clampf(_time / 0.2, 0.0, 1.0)
	draw_rect(Rect2(0, 0, w, h), _fade(Color(0.016, 0.016, 0.04, 0.8), appear))
	# Header: overline, level and instruction.
	_centered(font, "LEVEL UP", 0.0, w, 56.0 * k, int(12.0 * k), _fade(VIOLET, appear))
	_centered(font, "LEVEL %d" % level, 0.0, w, 96.0 * k, int(40.0 * k), _fade(GOLD, appear))
	_centered(font, "CHOOSE ONE CARD", 0.0, w, 120.0 * k, int(11.0 * k), _fade(MUTED, appear))
	# Three cards with a small staggered rise.
	var gap := 24.0 * k
	var card_w := minf(300.0 * k, (w - 80.0 * k - gap * 2.0) / 3.0)
	var card_h := 300.0 * k
	var total := card_w * 3.0 + gap * 2.0
	var start_x := (w - total) * 0.5
	var top := h * 0.5 - card_h * 0.5 + 26.0 * k
	for i in choices.size():
		var delay := i * 0.07
		var p := clampf((_time - delay) / 0.2, 0.0, 1.0)
		var rise := (1.0 - p) * 24.0 * k
		var lift := -8.0 * k if i == selected else 0.0
		var rect := Rect2(start_x + i * (card_w + gap), top + rise + lift, card_w, card_h)
		_draw_card(font, rect, choices[i], i, i == selected, p, k)
	# Read-only build panel under the cards.
	_draw_build(font, w, h, k, appear, top + card_h + 20.0 * k)
	# Footer controls.
	_centered(font, "A / D   SELECT      ENTER   PICK     1 / 2 / 3   QUICK PICK", 0.0, w, h - 18.0 * k, int(11.0 * k), _fade(Color(0.627, 0.51, 0.784, 0.7), appear))


func _draw_card(font: Font, rect: Rect2, id: StringName, index: int, chosen: bool, alpha: float, k: float) -> void:
	var kind := cards.kind_of(id) if cards else ""
	var rank := cards.choice_rank(index) if cards else 1
	var accent: Color = ACCENTS.get(kind, VIOLET)
	var pad := 18.0 * k
	# Soft glow under the chosen card, then the plate.
	if chosen:
		draw_rect(rect.grow(5.0 * k), _fade(Color(0.6, 0.42, 1.0, 0.2), alpha))
	draw_rect(rect, _fade(CARD_BG, alpha))
	draw_rect(rect, _fade(CARD_SELECTED if chosen else CARD_BORDER, alpha), false, 2.0 if chosen else 1.0)
	draw_rect(Rect2(rect.position, Vector2(4.0 * k, rect.size.y)), _fade(accent, alpha))
	var x := rect.position.x + pad
	var inner_w := rect.size.x - pad * 2.0
	# Kind label and the pick number.
	var label := kind + ("   RANK II" if rank >= 2 else "")
	draw_string(font, Vector2(x, rect.position.y + 28.0 * k), label, HORIZONTAL_ALIGNMENT_LEFT, -1, int(11.0 * k), _fade(accent, alpha))
	var num := str(index + 1)
	var num_w := font.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, int(11.0 * k)).x
	draw_string(font, Vector2(rect.end.x - pad - num_w, rect.position.y + 28.0 * k), num, HORIZONTAL_ALIGNMENT_LEFT, -1, int(11.0 * k), _fade(LOCKED, alpha))
	# Name, rule and description.
	var title := cards.title_of(id) if cards else String(id)
	if rank >= 2:
		title += " II"
	draw_string(font, Vector2(x, rect.position.y + 62.0 * k), title, HORIZONTAL_ALIGNMENT_LEFT, inner_w, int(20.0 * k), _fade(Color.WHITE if chosen else Color("e8d8ff"), alpha))
	draw_line(Vector2(x, rect.position.y + 76.0 * k), Vector2(x + inner_w, rect.position.y + 76.0 * k), _fade(accent, 0.7 * alpha), 1.0)
	draw_multiline_string(font, Vector2(x, rect.position.y + 102.0 * k), cards.description_of(id, rank) if cards else "", HORIZONTAL_ALIGNMENT_LEFT, inner_w, int(13.0 * k), 6, _fade(MUTED, alpha))
	# Selected marker at the foot of the card.
	if chosen:
		draw_string(font, Vector2(x, rect.end.y - 16.0 * k), "> SELECTED", HORIZONTAL_ALIGNMENT_LEFT, -1, int(11.0 * k), _fade(GOLD, alpha))


func _draw_build(font: Font, w: float, h: float, k: float, alpha: float, top: float) -> void:
	var panel_w := minf(760.0 * k, w - 60.0 * k)
	var panel_h := 86.0 * k
	var rect := Rect2((w - panel_w) * 0.5, top, panel_w, panel_h)
	draw_rect(rect, _fade(INK, alpha))
	draw_rect(rect, _fade(CARD_BORDER, alpha), false, 1.0)
	draw_rect(Rect2(rect.position, Vector2(4.0 * k, rect.size.y)), _fade(VIOLET, alpha))
	var x := rect.position.x + 22.0 * k
	draw_string(font, Vector2(x, rect.position.y + 22.0 * k), "YOUR BUILD", HORIZONTAL_ALIGNMENT_LEFT, -1, int(11.0 * k), _fade(GOLD, alpha))
	var names: Array[String] = []
	if cards:
		for id in cards.owned:
			var owned_name := cards.title_of(id)
			if cards.rank_of(id) >= 2:
				owned_name += " II"
			names.append(owned_name)
	var picked_line := "CARDS  " + (", ".join(names) if not names.is_empty() else "NONE")
	draw_string(font, Vector2(x, rect.position.y + 44.0 * k), picked_line, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 44.0 * k, int(12.0 * k), _fade(MUTED, alpha))
	var hp := 0.0
	var hp_max := 0.0
	var mana := 0.0
	var mana_max := 0.0
	var damage_mult := 1.0
	var speed_mult := 1.0
	if actor:
		var health := actor.get_node_or_null("Health") as Health
		if health:
			hp = health.current_health
			hp_max = health.max_health
		var magic := actor.get_node_or_null("Magic") as Magic
		if magic:
			mana = magic.mana
			mana_max = magic.max_mana
		var attack := actor.get_node_or_null("Attack") as Attack
		if attack:
			damage_mult = attack.damage_mult
		var raw_speed = actor.get("speed_mult")
		if raw_speed != null:
			speed_mult = float(raw_speed)
	var stats_line := "LEVEL %d    HP %d / %d    MANA %d / %d    DAMAGE x%.2f    SPEED x%.2f" % [
		level, roundi(hp), roundi(hp_max), roundi(mana), roundi(mana_max), damage_mult, speed_mult,
	]
	draw_string(font, Vector2(x, rect.position.y + 68.0 * k), stats_line, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 44.0 * k, int(12.0 * k), _fade(Color.WHITE, alpha))


func _fade(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, color.a * alpha)


func _centered(font: Font, text: String, _x: float, width: float, y: float, height: int, tint: Color) -> void:
	var text_w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x
	draw_string(font, Vector2((width - text_w) * 0.5, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, height, tint)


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
