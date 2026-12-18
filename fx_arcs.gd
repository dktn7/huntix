extends Node3D

## Looping lightning field for a ground zone: redraws short jagged bolts across,
## along and above the field of `radius` metres every few frames. `Fx.zone`
## adds one under the `FxZone` node of a lightning zone; every bolt is a
## one-shot `Fx.bolt`, so the field costs no persistent meshes. It is
## presentation only and dies with the zone it belongs to.

## Element of the bolts, normally `Elements.LIGHTNING`.
var element: StringName = &"lightning"
## Radius of the field in metres.
var radius := 2.0
## Shortest and longest pause between two bolts, in seconds.
var interval_min := 0.035
var interval_max := 0.06

var _timer := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = int(round(maxf(0.1, radius) * 1000.0)) + 97
	_timer = 0.0
	set_process(true)


func _process(delta: float) -> void:
	if not is_inside_tree():
		return
	_timer -= delta
	var guard := 0
	while _timer <= 0.0 and guard < 4:
		guard += 1
		_timer += _rng.randf_range(interval_min, interval_max)
		_zap()


## Fires one bolt across or above the field.
func _zap() -> void:
	var r := maxf(0.3, radius)
	var start_angle := _rng.randf_range(0.0, TAU)
	var end_angle := start_angle + _rng.randf_range(0.7, 2.4)
	var start_reach := r * (_rng.randf_range(0.3, 0.96) if _rng.randf() < 0.45 else _rng.randf_range(0.82, 0.98))
	var end_reach := r * (_rng.randf_range(0.3, 0.96) if _rng.randf() < 0.45 else _rng.randf_range(0.82, 0.98))
	var from := to_global(Vector3(cos(start_angle) * start_reach, 0.08, sin(start_angle) * start_reach))
	var to := to_global(Vector3(cos(end_angle) * end_reach, 0.08, sin(end_angle) * end_reach))
	var width := _rng.randf_range(0.14, 0.2) * clampf(r / 2.0, 0.8, 1.2)
	if _rng.randf() < 0.22:
		# A short vertical zap out of a spot on the field.
		var foot_angle := _rng.randf_range(0.0, TAU)
		var foot_reach := r * _rng.randf_range(0.15, 0.85)
		from = to_global(Vector3(cos(foot_angle) * foot_reach, 0.08, sin(foot_angle) * foot_reach))
		to = from + Vector3(_rng.randf_range(-0.18, 0.18), _rng.randf_range(0.6, 1.05), _rng.randf_range(-0.18, 0.18))
		width *= 0.8
	Fx.bolt(self, element, from, to, {
		"width": width, "jitter": _rng.randf_range(0.18, 0.38), "segments": _rng.randi_range(5, 8),
		"life": _rng.randf_range(0.16, 0.26), "branches": 1 if _rng.randf() < 0.65 else 0,
	})
	if _rng.randf() < 0.35:
		# A second short arc at another angle, so the field snaps in clusters.
		var off := _rng.randf_range(0.8, 1.8)
		var r2 := r * _rng.randf_range(0.55, 0.95)
		var a2 := start_angle + off + PI
		var p2 := to_global(Vector3(cos(a2) * r2, 0.08, sin(a2) * r2))
		var q2 := to_global(Vector3(cos(a2 + 0.5) * r2, 0.08, sin(a2 + 0.5) * r2))
		Fx.bolt(self, element, p2, q2, {
			"width": width * 0.75, "jitter": _rng.randf_range(0.12, 0.28), "segments": 5,
			"life": _rng.randf_range(0.09, 0.15), "branches": 0,
		})
