class_name DabikAnim
extends RefCounted

## Presentation clips from the Dabik animation kit (`tools/dabik`, merged from
## `feat/dabik-animation-kit`). The root `dabik.gd` keeps all gameplay rules and
## plays these clips on its Sprite3D through the existing signals.
##
## Frame numbers are cell numbers on the sheet: the combat sheet (`base/legacy.png`)
## is 8 columns by 9 rows of 512 x 448; the skills sheet (`base/skills.png`) is
## 8 columns by 6 rows of 512 x 448. Times are seconds per cell, taken from the
## kit's SpriteFrames resources (`polished.tres`, `skills.tres`).

const SHEET_COMBAT := &"combat"
const SHEET_SKILLS := &"skills"

const CLIPS := {
	&"attack_light": {
		"sheet": &"combat",
		"loop": false,
		"frames": [0, 1, 2, 3, 4, 5, 6, 7],
		"times": [0.0667, 0.0667, 0.1, 0.0333, 0.1, 0.0667, 0.0667, 0.1],
	},
	&"attack_heavy": {
		"sheet": &"combat",
		"loop": false,
		"frames": [20, 63, 8, 9, 10, 11, 13, 15, 16, 17, 18, 19, 20, 21],
		"times": [0.0667, 0.0667, 0.1, 0.0667, 0.0667, 0.1, 0.0333, 0.0333, 0.0333, 0.1, 0.0667, 0.0667, 0.1, 0.1],
	},
	&"hurt": {
		"sheet": &"combat",
		"loop": false,
		"frames": [22, 23, 24, 25, 26, 27, 28, 29],
		"times": [0.05, 0.0214, 0.0357, 0.0286, 0.0357, 0.0357, 0.0357, 0.0429],
	},
	&"collapse": {
		"sheet": &"combat",
		"loop": false,
		"frames": [30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45],
		"times": [0.0385, 0.0385, 0.0385, 0.0385, 0.0385, 0.0385, 0.0385, 0.0385, 0.0385, 0.0385, 0.0385, 0.0385, 0.0385, 0.0385, 0.0385, 0.0385],
	},
	&"downed": {
		"sheet": &"combat",
		"loop": true,
		"frames": [47, 47, 48, 48, 49, 49, 49, 48, 48, 47, 47, 47],
		"times": [0.125, 0.125, 0.125, 0.125, 0.125, 0.125, 0.125, 0.125, 0.125, 0.125, 0.125, 0.125],
	},
	&"revive": {
		"sheet": &"combat",
		"loop": false,
		"frames": [47, 48, 49, 52, 50, 51, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 61, 60],
		"times": [0.0556, 0.0556, 0.0556, 0.0556, 0.0556, 0.0556, 0.0556, 0.0556, 0.0556, 0.0556, 0.0556, 0.0556, 0.0556, 0.0556, 0.0556, 0.0556, 0.0556, 0.0556],
	},
	&"step": {
		"sheet": &"skills",
		"loop": false,
		"frames": [8, 9, 10, 11, 12, 13, 14, 15],
		"times": [0.05, 0.05, 0.05, 0.05, 0.05, 0.05, 0.05, 0.0833],
	},
	&"clone": {
		"sheet": &"skills",
		"loop": false,
		"frames": [23, 21, 16, 17, 18, 19, 22, 23],
		"times": [0.0667, 0.0667, 0.0667, 0.0667, 0.0667, 0.0667, 0.0667, 0.0333],
	},
}


## True when `clip` is a known animation clip.
static func has_clip(clip: StringName) -> bool:
	return CLIPS.has(clip)


## Sheet key of `clip`: `SHEET_COMBAT` or `SHEET_SKILLS`.
static func sheet_of(clip: StringName) -> StringName:
	var data: Dictionary = CLIPS.get(clip, {})
	return data.get("sheet", SHEET_COMBAT)


## True when `clip` loops until another clip replaces it.
static func is_loop(clip: StringName) -> bool:
	var data: Dictionary = CLIPS.get(clip, {})
	return bool(data.get("loop", false))


## Length of one pass of `clip` in seconds.
static func duration(clip: StringName) -> float:
	var data: Dictionary = CLIPS.get(clip, {})
	var times: Array = data.get("times", [])
	var total := 0.0
	for value in times:
		total += float(value)
	return total


## Frame cell of `clip` at `time` seconds. A looping clip wraps its time.
static func frame_at(clip: StringName, time: float) -> int:
	var data: Dictionary = CLIPS.get(clip, {})
	var frames: Array = data.get("frames", [])
	var times: Array = data.get("times", [])
	if frames.is_empty():
		return 0
	var t := time
	if bool(data.get("loop", false)):
		var loop_time := duration(clip)
		if loop_time > 0.0:
			t = fposmod(t, loop_time)
	var at := 0.0
	for i in times.size():
		at += float(times[i])
		if t < at and i < frames.size():
			return int(frames[i])
	return int(frames[frames.size() - 1])
