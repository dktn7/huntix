class_name WaveBanner
extends Control

## Shows the start of a wave as a HUD-style plate in the middle of the screen,
## so it matches the overpass scene and the HUD. It pops in, holds, then fades
## out like the legacy ZoneScreen flash.

## A wave banner was shown. `index` is the 1-based wave.
signal shown(index: int)

const POP_TIME := 0.35
const HOLD_UNTIL := 1.55
const FADE_TIME := 0.35
const INK := Color("0b0d1ae8")
const GOLD := Color("ffc277")
const VIOLET := Color("c3a0ff")
const MUTED := Color("c9c2d6")

## True while a banner is on screen.
var active := false
## Wave shown by the current banner, 1-based. 0 when idle or boss banner.
var wave := 0
## True while the banner announces the zone boss instead of a wave.
var boss_mode := false
## Boss name and title for the boss banner.
var boss_name := ""
var boss_title := ""
## Total number of waves in the stage.
var total := 3
var time := 0.0

var stage: Stage


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	stage = get_node_or_null("../../Stage") as Stage
	if stage:
		stage.wave_started.connect(_on_wave_started)
		stage.boss_started.connect(_on_boss_started)


func _on_wave_started(index: int, total_waves: int, _count: int) -> void:
	if index < 1:
		return
	boss_mode = false
	wave = index
	total = maxi(total_waves, index)
	time = 0.0
	active = true
	visible = true
	queue_redraw()
	shown.emit(index)


func _on_boss_started(started: Boss) -> void:
	boss_mode = true
	boss_name = Boss.DISPLAY_NAME
	boss_title = Boss.DISPLAY_TITLE
	wave = 0
	time = 0.0
	active = true
	visible = true
	queue_redraw()


func _process(delta: float) -> void:
	if not active:
		return
	time += delta
	if time >= HOLD_UNTIL + FADE_TIME:
		active = false
		visible = false
		queue_redraw()
		return
	queue_redraw()


func _fade(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, color.a * alpha)


func _draw() -> void:
	if not active or (wave < 1 and not boss_mode):
		return
	var alpha := 1.0
	var rise := 0.0
	if time < POP_TIME:
		var p := clampf(time / POP_TIME, 0.0, 1.0)
		alpha = p
		rise = (1.0 - (1.0 - pow(1.0 - p, 3.0))) * 12.0
	elif time > HOLD_UNTIL:
		alpha = clampf(1.0 - (time - HOLD_UNTIL) / FADE_TIME, 0.0, 1.0)
	if alpha <= 0.0:
		return
	var w := minf(440.0, size.x - 80.0)
	var h := 128.0
	var rect := Rect2((size.x - w) * 0.5, size.y * 0.29 - h * 0.5 + rise, w, h)
	draw_rect(rect, _fade(INK, alpha))
	draw_rect(rect, Color(1, 1, 1, 0.16 * alpha), false, 1.0)
	draw_rect(Rect2(rect.position, Vector2(4, rect.size.y)), _fade(VIOLET, alpha))
	if boss_mode:
		_centered("BOSS  /  CITY BREACH", rect.position.x, rect.position.y + 30, w, 11, _fade(VIOLET, alpha))
		_centered(boss_name, rect.position.x, rect.position.y + 82, w, 46, _fade(GOLD, alpha))
		_centered(boss_title, rect.position.x, rect.end.y - 14, w, 11, _fade(MUTED, alpha))
	else:
		_centered("STAGE 01  /  CITY BREACH", rect.position.x, rect.position.y + 30, w, 11, _fade(VIOLET, alpha))
		_centered("WAVE %d" % wave, rect.position.x, rect.position.y + 82, w, 46, _fade(GOLD, alpha))
		_centered("OF %d WAVES" % total, rect.position.x, rect.end.y - 14, w, 11, _fade(MUTED, alpha))


func _centered(text: String, x: float, y: float, width: float, height: int, tint: Color) -> void:
	var font := ThemeDB.fallback_font
	var text_width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x
	draw_string(font, Vector2(x + (width - text_width) * 0.5, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, height, tint)
