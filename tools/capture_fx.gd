extends SceneTree

# Photographs the ground zones and the Fx forms in the real game window, so the
# look can be judged against the street rather than described. Run with a display
# and a fixed step so the timings match the shots:
#   godot --fixed-fps 60 --path . --audio-driver Dummy --resolution 1280x720 --script tools/capture_fx.gd
# Writes fx-zones.png, fx-forms.png and fx-fire.png under $HX_SHOT_DIR, or
# docs/stage-01 when that is unset. HX_SHOT_ONLY=zones,fire,forms picks shots.
#
# The stages of the shot are scheduled on physics ticks so the timing is the
# same every run: the four zones open in a row, a fire pool sits close to the
# camera, then every form of Fx plays at once. Lightning bolts have no fixed
# seed, so their shapes still vary from run to run. Run one shot at a time with
# HX_SHOT_ONLY=zones, HX_SHOT_ONLY=forms or HX_SHOT_ONLY=fire so a shot carries
# only the effects it is meant to show.

const ROW := [
	[Elements.FLAME, -5.2],
	[Elements.SHADOW, -2.2],
	[Elements.VOID, 2.2],
	[Elements.LIGHTNING, 5.2],
]

var tick := 0
var actor
var stage: Stage
var shot_dir := ""
var shot_names: PackedStringArray = []
var projectile_start := Vector3.ZERO


func _initialize():
	var dir := OS.get_environment("HX_SHOT_DIR")
	shot_dir = dir if dir != "" else ProjectSettings.globalize_path("res://docs/stage-01")
	var only := OS.get_environment("HX_SHOT_ONLY")
	shot_names = PackedStringArray(only.split(",")) if only != "" else PackedStringArray(["zones", "forms", "fire"])
	change_scene_to_file("res://city_breach.tscn")


func wants(name: String) -> bool:
	return shot_names.has(name)


func shot(name: String):
	var image := current_scene.get_viewport().get_texture().get_image()
	var path := "%s/%s.png" % [shot_dir, name]
	image.save_png(path)
	print("SAVED ", path)


func _physics_process(_delta):
	if not current_scene:
		return false
	actor = current_scene.get_node("Dabik")
	stage = current_scene.get_node("Stage")
	tick += 1
	if tick == 1:
		current_scene.get_node("HUD/Title").begin()
	elif tick == 2:
		var enter := InputEventKey.new()
		enter.keycode = KEY_ENTER
		enter.physical_keycode = KEY_ENTER
		enter.pressed = true
		Input.parse_input_event(enter)
		var release := InputEventKey.new()
		release.keycode = KEY_ENTER
		release.physical_keycode = KEY_ENTER
		Input.parse_input_event(release)
		Input.flush_buffered_events()
	elif tick == 5:
		var here: Vector3 = actor.global_position
		if wants("zones") or wants("fire"):
			for entry in ROW:
				stage.open_zone(entry[0], Vector3(here.x + entry[1], 0.0, here.z + 3.2), actor)
		if wants("fire"):
			stage.open_zone(Elements.FLAME, Vector3(here.x + 0.0, 0.0, here.z - 2.2), actor)
		if wants("forms"):
			# Every form at once, in the clear strip of road in front of Dabik.
			for i in 5:
				var offset := -2.9 + 1.45 * float(i)
				var element: StringName = [Elements.FLAME, Elements.LIGHTNING, Elements.SHADOW, Elements.VOID, Elements.THUNDER][i]
				var shape: StringName = [Fx.FLAME, Fx.STAR, Fx.WISP, Fx.SHARD, Fx.STAR][i]
				Fx.burst(current_scene, element, Vector3(here.x + offset, 0.9, here.z - 0.2), {"count": 28, "life": 0.6, "size": 0.22, "shape": shape, "additive": i % 2 == 1})
			Fx.ring(current_scene, Elements.FLAME, Vector3(here.x + 2.2, 0.0, here.z + 1.0), {"radius": 0.4, "grow": 1.8, "life": 0.7})
			Fx.ring(current_scene, Elements.LIGHTNING, Vector3(here.x + 4.2, 0.0, here.z + 1.0), {"radius": 0.4, "grow": 1.8, "life": 0.7})
			Fx.aura(actor, Elements.SHADOW, {"count": 18, "radius": 0.7})
			projectile_start = Vector3(here.x - 4.6, 1.25, here.z - 0.9)
			Fx.projectile(current_scene, Elements.FLAME, projectile_start, {"direction": Vector3.RIGHT, "speed": 7.0, "range": 6.0, "size": 0.34, "impact_life": 0.5})
			Fx.projectile(current_scene, Elements.THUNDER, projectile_start + Vector3(0.0, 0.0, -0.85), {"direction": Vector3.RIGHT, "speed": 7.0, "range": 6.0, "size": 0.34, "shape": Fx.STAR})
			Fx.bolt(current_scene, Elements.LIGHTNING, Vector3(here.x - 3.4, 0.55, here.z - 2.0), Vector3(here.x - 0.4, 0.55, here.z - 2.2), {"width": 0.16, "jitter": 0.4, "segments": 8, "life": 0.5, "branches": 2, "seed": 11})
	elif tick == 11:
		if wants("forms"):
			shot("fx-forms")
		if wants("bare"):
			shot("fx-bare")
	elif tick == 24:
		if wants("fire"):
			shot("fx-fire")
	elif tick == 50:
		if wants("zones"):
			shot("fx-zones")
	elif tick == 52:
		quit(0)
	return false
