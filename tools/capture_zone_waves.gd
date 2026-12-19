extends SceneTree

# Photographs the same street running two different zones, so the waves a zone
# brings can be seen rather than described: zone 1's authored set of four, and
# the Ruin Den's opening wave of five bodies plus its husk.
#   godot --path . --fixed-fps 60 --audio-driver Dummy --resolution 1280x720 --script tools/capture_zone_waves.gd
# Writes docs/stage-01/zone-<n>-waves.png. Run with --fixed-fps 60 or the spawn
# timers never get the frames they need between one body and the next.

const ZONES := [1, 2]
## Frames between the restart and the shot: long enough for the whole first wave.
const HOLD := 460

var tick := 0
var stage: Stage
var index := 0
var started := -1


func _initialize():
	change_scene_to_file("res://city_breach.tscn")


func _physics_process(_delta):
	if not current_scene or index >= ZONES.size():
		return false
	stage = current_scene.get_node("Stage")
	tick += 1
	if tick == 1:
		current_scene.get_node("HUD/Title").begin()
		var enter := InputEventKey.new()
		enter.keycode = KEY_ENTER
		enter.physical_keycode = KEY_ENTER
		enter.pressed = true
		Input.parse_input_event(enter)
		Input.flush_buffered_events()
		return false
	if tick == 2:
		# The stage autostarts and queues its first wave in `_ready`, before this
		# runs, so the run has to be rebuilt for the zone's own waves to arrive.
		stage.zone = ZONES[index]
		stage.stop()
		stage.start()
		started = tick
		return false
	if tick - started == HOLD:
		var image := current_scene.get_viewport().get_texture().get_image()
		var name := "zone-%d-waves" % ZONES[index]
		image.save_png("res://docs/stage-01/%s.png" % name)
		print("SAVED ", name, " with ", stage.enemies.size(), " bodies of ", stage.waves()[0].size() + int(Stage.HUSKS_BY_ZONE.get(ZONES[index], 0)))
		index += 1
		if index >= ZONES.size():
			quit(0)
			return false
		started = -1
		tick = 0
		change_scene_to_file("res://city_breach.tscn")
	return false
