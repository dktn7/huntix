class_name WaveBanner
extends Control

## Shows the legacy wave art (`art/ui/ui-wave-N.jpeg`) over the HUD when a wave
## starts, then holds and fades out like the legacy ZoneScreen flash. It only
## uses the first three images because Stage 01 has three waves.

## A wave banner was shown. `index` is the 1-based wave.
signal shown(index: int)

const ART: Array[Texture2D] = [
	preload("res://art/ui/ui-wave-1.jpeg"),
	preload("res://art/ui/ui-wave-2.jpeg"),
	preload("res://art/ui/ui-wave-3.jpeg"),
]
const POP_TIME := 0.4
const HOLD_UNTIL := 1.6
const FADE_TIME := 0.3

## True while a banner is on screen.
var active := false
## Wave shown by the current banner, 1-based. 0 when idle.
var wave := 0
var time := 0.0

var stage: Stage


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	stage = get_node_or_null("../../Stage") as Stage
	if stage:
		stage.wave_started.connect(_on_wave_started)


func _on_wave_started(index: int, _total: int, _count: int) -> void:
	if index < 1 or index > ART.size():
		return
	wave = index
	time = 0.0
	active = true
	visible = true
	queue_redraw()
	shown.emit(index)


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


func _draw() -> void:
	if not active or wave < 1 or wave > ART.size():
		return
	var tex: Texture2D = ART[wave - 1]
	var scale_factor := 1.0
	var alpha := 1.0
	if time < POP_TIME:
		var p := clampf(time / POP_TIME, 0.0, 1.0)
		scale_factor = 0.5 + 0.5 * _ease_out_back(p)
	elif time > HOLD_UNTIL:
		alpha = clampf(1.0 - (time - HOLD_UNTIL) / FADE_TIME, 0.0, 1.0)
	var tex_size := tex.get_size()
	var fit := minf(size.x * 0.8 / tex_size.x, size.y * 0.8 / tex_size.y) * scale_factor
	var dest_size := tex_size * fit
	var pos := (size - dest_size) * 0.5
	draw_texture_rect(tex, Rect2(pos, dest_size), false, Color(1, 1, 1, alpha))


func _ease_out_back(p: float) -> float:
	var c1 := 1.70158
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(p - 1.0, 3.0) + c1 * pow(p - 1.0, 2.0)
