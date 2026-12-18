extends Control

## The door card between rooms in the rooms mock: two doors, one highlighted, and
## the name of the room that was just cleared. Mock only — it exists to answer one
## question, which is whether a run of closed rooms reads as a run or as a corridor.

signal picked(side: int)

const PANEL := Color("12100e")
const PANEL_EDGE := Color("3a2f26")
const DOOR := Color("1b1714")
const LIT := Color("ff7a3c")
const TEXT := Color("e8dccd")
const DIM := Color("8d7d6c")

var active := false
var left_name := "LEFT DOOR"
var right_name := "RIGHT DOOR"
var left_note := ""
var right_note := ""
var highlight := 0
var time := 0.0
var room_name := ""


func open(name: String, a: String, a_note: String, b: String, b_note: String) -> void:
	room_name = name
	left_name = a
	left_note = a_note
	right_name = b
	right_note = b_note
	highlight = 0
	time = 0.0
	active = true
	visible = true
	queue_redraw()


func close() -> void:
	active = false
	visible = false
	queue_redraw()


func pick(side: int) -> void:
	if not active:
		return
	active = false
	picked.emit(side)


func _process(delta: float) -> void:
	if not active:
		return
	time += delta
	queue_redraw()


func _draw() -> void:
	if not active:
		return
	var zoom := minf(size.x / 1280.0, size.y / 720.0)
	var origin := (size - Vector2(1280, 720) * zoom) * 0.5
	draw_set_transform_matrix(Transform2D(0, Vector2.ONE * zoom, 0, origin))
	# The room dims behind the card, so the choice is the only lit thing.
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.017, 0.015, 0.72))
	var font := ThemeDB.fallback_font
	draw_string(font, Vector2(0, 128), "ROOM CLEAR", HORIZONTAL_ALIGNMENT_CENTER, 1280, 22, DIM)
	draw_string(font, Vector2(0, 186), room_name, HORIZONTAL_ALIGNMENT_CENTER, 1280, 46, TEXT)
	_door(Rect2(212, 254, 372, 292), left_name, left_note, highlight == 0)
	_door(Rect2(696, 254, 372, 292), right_name, right_note, highlight == 1)
	draw_string(font, Vector2(0, 618), "CHOOSE A DOOR  —  LEFT / RIGHT, ENTER", HORIZONTAL_ALIGNMENT_CENTER, 1280, 18, DIM)
	draw_set_transform(Vector2.ZERO)


func _door(rect: Rect2, title: String, note: String, lit: bool) -> void:
	var font := ThemeDB.fallback_font
	draw_rect(rect, PANEL)
	draw_rect(Rect2(rect.position, Vector2(rect.size.x, 2)), PANEL_EDGE)
	draw_rect(Rect2(rect.position + Vector2(0, rect.size.y - 2), Vector2(rect.size.x, 2)), PANEL_EDGE)
	# The door itself: a dark panel with the light of the next room under it.
	var door := Rect2(rect.position + Vector2(46, 54), Vector2(rect.size.x - 92, rect.size.y - 108))
	draw_rect(door, DOOR)
	var glow := 1.0 if lit else 0.25
	for i in 3:
		draw_rect(Rect2(door.position + Vector2(door.size.x * 0.5 - 30 - i * 6, door.size.y - 4),
			Vector2(60 + i * 12, 2)), Color(LIT, 0.35 * glow))
	draw_string(font, Vector2(rect.position.x, rect.position.y + 40), title,
		HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 20, TEXT if lit else DIM)
	draw_string(font, Vector2(rect.position.x, rect.position.y + rect.size.y - 18), note,
		HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, 15, DIM)
	if lit:
		draw_rect(Rect2(rect.position, rect.size), Color(LIT, 0.10 + 0.06 * sin(time * 6.0)), false, 2.0)
