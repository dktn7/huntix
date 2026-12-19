extends Node3D

## Looping lightning field for a ground zone: redraws short jagged bolts across,
## along and above the field of `radius` metres every few frames, and keeps one
## long bright bolt alive across the whole field at all times. `Fx.zone` adds
## one under the `FxZone` node of a lightning zone; every bolt is a one-shot
## `Fx.bolt`, so the field costs no persistent meshes. It is presentation only
## and dies with the zone it belongs to.

## Element of the bolts, normally `Elements.LIGHTNING`.
var element: StringName = &"lightning"
## Radius of the field in metres.
var radius := 2.0
## Life of the long anchor bolt that crosses the field, in seconds.
var anchor_life := 0.65
## Seconds of overlap before the anchor fades: the next long bolt fires this
## long before the last one ends, so a long bolt is always alive.
var anchor_overlap := 0.16
## Shortest and longest pause between two short bolts, in seconds.
var interval_min := 0.07
var interval_max := 0.12

var _timer := 0.0
var _anchor_left := 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = int(round(maxf(0.1, radius) * 1000.0)) + 97
	_timer = 0.0
	_anchor_left = 0.0
	set_process(true)


func _process(delta: float) -> void:
	if not is_inside_tree():
		return
	_anchor_left -= delta
	if _anchor_left <= anchor_overlap:
		_anchor_left = maxf(0.05, anchor_life)
		_zap_long()
	_timer -= delta
	var guard := 0
	while _timer <= 0.0 and guard < 4:
		guard += 1
		_timer += _rng.randf_range(interval_min, interval_max)
		_zap()


## Fires the long bright bolt that crosses the whole field at a slight lift,
## with forks, so the storm field always shows one bold jagged bolt.
func _zap_long() -> void:
	var r := maxf(0.3, radius)
	var angle := _rng.randf_range(0.0, TAU)
	var bend := _rng.randf_range(-0.5, 0.5)
	var reach := r * 0.86
	var lift := _rng.randf_range(0.4, 0.65)
	var from := to_global(Vector3(cos(angle) * reach, lift, sin(angle) * reach))
	var to := to_global(Vector3(cos(angle + PI + bend) * reach, lift + _rng.randf_range(-0.1, 0.2), sin(angle + PI + bend) * reach))
	var width := _rng.randf_range(0.12, 0.14) * clampf(r / 2.0, 0.85, 1.15)
	var bolt := Fx.bolt(self, element, from, to, {
		"width": width, "jitter": _rng.randf_range(0.22, 0.32), "segments": _rng.randi_range(14, 18),
		"life": maxf(0.05, anchor_life), "alpha": 1.0, "branches": 1,
	})
	if bolt != null:
		bolt.set_meta(&"anchor", true)


## Fires one short bolt across or above the field.
func _zap() -> void:
	var r := maxf(0.3, radius)
	var start_angle := _rng.randf_range(0.0, TAU)
	var end_angle := start_angle + _rng.randf_range(0.7, 2.4)
	var start_reach := r * (_rng.randf_range(0.3, 0.96) if _rng.randf() < 0.45 else _rng.randf_range(0.82, 0.98))
	var end_reach := r * (_rng.randf_range(0.3, 0.96) if _rng.randf() < 0.45 else _rng.randf_range(0.82, 0.98))
	var from := to_global(Vector3(cos(start_angle) * start_reach, 0.08, sin(start_angle) * start_reach))
	var to := to_global(Vector3(cos(end_angle) * end_reach, 0.08, sin(end_angle) * end_reach))
	var width := _rng.randf_range(0.06, 0.085) * clampf(r / 2.0, 0.8, 1.2)
	if _rng.randf() < 0.25:
		# A short vertical zap out of a spot on the field.
		var foot_angle := _rng.randf_range(0.0, TAU)
		var foot_reach := r * _rng.randf_range(0.15, 0.85)
		from = to_global(Vector3(cos(foot_angle) * foot_reach, 0.08, sin(foot_angle) * foot_reach))
		to = from + Vector3(_rng.randf_range(-0.18, 0.18), _rng.randf_range(0.5, 0.9), _rng.randf_range(-0.18, 0.18))
		width *= 0.8
	Fx.bolt(self, element, from, to, {
		"width": width, "jitter": _rng.randf_range(0.15, 0.3), "segments": _rng.randi_range(5, 7),
		"life": _rng.randf_range(0.13, 0.2), "branches": 1 if _rng.randf() < 0.5 else 0,
	})
	if _rng.randf() < 0.25:
		# A second short arc at another angle, so the field snaps in clusters.
		var off := _rng.randf_range(0.8, 1.8)
		var r2 := r * _rng.randf_range(0.55, 0.95)
		var a2 := start_angle + off + PI
		var p2 := to_global(Vector3(cos(a2) * r2, 0.08, sin(a2) * r2))
		var q2 := to_global(Vector3(cos(a2 + 0.5) * r2, 0.08, sin(a2 + 0.5) * r2))
		Fx.bolt(self, element, p2, q2, {
			"width": width * 0.75, "jitter": _rng.randf_range(0.12, 0.28), "segments": 5,
			"life": _rng.randf_range(0.08, 0.13), "branches": 0,
		})
