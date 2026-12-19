extends Control

## The Ruin Den's boss reveal. `boss_entrance.gd` is VRAEL's: he runs in from the
## lane past a facility and the shot cuts to a portrait. ZARTH does not arrive —
## he was always the far wall of the last chamber — so this shot does the opposite:
## the camera stops moving, the wall grinds and settles out of line, the seams in
## it flare, and then the wall stands up. `ruin_crossings.gd::open_wall()` drives
## the stone and the stage spawns ZARTH while the camera is still on it, so his
## own rise (his first second) happens in frame.
##
## Same contract as the other entrance: `begin()`, `finished`, `cancel()`,
## `restore()`, Enter or Y skips. The world keeps running during this shot, because
## the shot is made of the world; only the hunter is frozen.

signal finished

const OPEN_AT := 2.2
const HOLD := 4.2
const FADE := 0.4
const ASH := Color("080706")
const SEAM := Color("ff7a3c")
const DUST := Color("b39b84")

var active := false
var elapsed := 0.0
var camera_start: Vector3
var camera_size: float
var overlay_visible := true
var banner_visible := true
var wall_open := false
var done := false
var world: Node
var hunter: Node3D
var stage: Stage
var crossings: Node3D
var focus_x := 0.0


func _ready() -> void:
	world = get_parent().get_parent()
	hide()


func begin() -> void:
	if active:
		return
	camera_start = world.camera.position
	camera_size = world.camera.size
	overlay_visible = $"../Overlay".visible
	banner_visible = $"../WaveBanner".visible
	$"../Overlay".hide()
	$"../WaveBanner".hide()
	stage = world.get_node("Stage") as Stage
	crossings = world.get_node_or_null("RuinedCrossings")
	hunter = world.hunter
	focus_x = stage.block_x + 13.4
	# The camera stops following the hunter, and the hunter stops being played.
	world.hold_camera = true
	if hunter:
		hunter.set_physics_process(false)
	active = true
	done = false
	elapsed = 0.0
	show()
	queue_redraw()


func cancel() -> void:
	if not active:
		return
	if not wall_open and crossings and crossings.has_method("close_wall"):
		crossings.close_wall()
	restore()


func restore() -> void:
	if not active:
		return
	$"../Overlay".visible = overlay_visible
	$"../WaveBanner".visible = banner_visible
	world.camera.position = camera_start
	world.camera.size = camera_size
	world.hold_camera = false
	if hunter:
		hunter.set_physics_process(true)
	active = false
	hide()


func complete() -> void:
	if not active:
		return
	if not wall_open:
		_open()
	restore()


## The wall grinds open and the stage is told the shot is over, so ZARTH spawns
## and stands up while the camera is still on the wall.
func _open() -> void:
	if wall_open:
		return
	wall_open = true
	if crossings and crossings.has_method("open_wall"):
		crossings.open_wall()
	finished.emit()


func _input(event: InputEvent) -> void:
	if not active or not event.is_pressed() or event.is_echo():
		return
	if (event is InputEventKey and event.keycode in [KEY_ENTER, KEY_KP_ENTER]) or (
			event is InputEventJoypadButton and event.button_index == JOY_BUTTON_Y):
		get_viewport().set_input_as_handled()
		complete()


## This zone frames in perspective, where `size` is not a zoom. The shot's zoom is
## expressed as a distance behind the same aim instead, so the reveal still pushes
## in on the wall.
func _lens() -> void:
	var cam: Camera3D = world.camera
	if cam == null or cam.projection != Camera3D.PROJECTION_PERSPECTIVE:
		return
	var fwd := -cam.global_transform.basis.z
	if absf(fwd.y) < 0.001:
		return
	var t := (2.1 - cam.global_position.y) / fwd.y
	if t <= 0.0:
		return
	var focus := cam.global_position + fwd * t
	var distance := maxf(cam.size, 1.0) / (2.0 * tan(deg_to_rad(cam.fov) * 0.5))
	cam.global_position = focus - fwd * distance


func _physics_process(dt: float) -> void:
	if not active:
		return
	elapsed += dt
	# The camera eases onto the wall over the first beat and stays there.
	var k := smoothstep(0.0, 1.1, elapsed)
	world.camera.position = camera_start.lerp(Vector3(focus_x, camera_start.y, camera_start.z), k)
	world.camera.size = lerpf(camera_size, world.normal_lens * 1.55, k)
	_lens()
	if elapsed >= OPEN_AT:
		_open()
	if elapsed >= HOLD and not done:
		done = true
		complete()
	else:
		queue_redraw()


func _draw() -> void:
	if not active:
		return
	var zoom := minf(size.x / 1280.0, size.y / 720.0)
	var origin := (size - Vector2(1280, 720) * zoom) * 0.5
	var canvas := Transform2D(0, Vector2.ONE * zoom, 0, origin)
	draw_set_transform_matrix(canvas)
	# Letterbox bars come in with the shot and leave with it.
	var bars := 62.0 * smoothstep(0.0, 0.5, elapsed) * (1.0 - smoothstep(HOLD - 0.7, HOLD, elapsed))
	draw_rect(Rect2(0, 0, 1280, bars), ASH)
	draw_rect(Rect2(0, 720 - bars, 1280, bars), ASH)
	# The dust in the air thickens as the wall starts to move.
	var heat := smoothstep(0.6, OPEN_AT, elapsed) * (1.0 - smoothstep(OPEN_AT + 1.1, HOLD, elapsed))
	draw_rect(Rect2(0, 0, 1280, 720), Color(SEAM, 0.05 * heat))
	for i in 46:
		var x := fmod(i * 271.3 + elapsed * (9.0 + i % 7 * 4.0), 1300.0) - 10.0
		var y := 120.0 + fmod(i * 137.7 + elapsed * (5.0 + i % 5 * 3.0), 480.0)
		var alpha := 0.10 + 0.16 * heat + 0.05 * sin(elapsed * 3.0 + i)
		draw_circle(Vector2(x, y), 1.4 + (i % 3) * 0.7, Color(DUST, alpha))
	if bars > 40.0:
		draw_string(ThemeDB.fallback_font, Vector2(1034, 696), "ENTER   /   Y     SKIP",
			HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("f2dcc6"))
	draw_set_transform(Vector2.ZERO)
