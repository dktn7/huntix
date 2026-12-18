extends SceneTree

# Photographs the same four bodies wearing each zone's sheet, so the palette can
# be judged against the real street instead of against a sheet on its own:
#   godot --path . --audio-driver Dummy --resolution 1280x720 --script tools/capture_zones.gd
# Writes docs/stage-01/zone-<n>-roster.png.

const BODIES := ["grunt.tscn", "ranged.tscn", "bruiser.tscn", "husk.tscn"]
const ZONES := [1, 2, 3, 4]
## The first shot waits for the title card to clear; the rest only need a couple
## of frames on the new bodies.
const FIRST_HOLD := 60
const HOLD := 8

var tick := 0
var actor
var zone_index := 0
var placed_at := 0
var bodies := []

func _initialize():
	change_scene_to_file("res://city_breach.tscn")

func shot(name: String):
	var image := current_scene.get_viewport().get_texture().get_image()
	image.save_png("res://docs/stage-01/%s.png" % name)
	print("SAVED ", name)

func _physics_process(_delta):
	if not current_scene:
		return false
	tick += 1
	actor = current_scene.get_node("Dabik")
	match tick:
		1:
			current_scene.get_node("HUD/Title").begin()
		2:
			current_scene.get_node("Stage").stop()
			current_scene.get_node("HUD/WaveBanner").visible = false
			placed_at = tick
			_place()
		_:
			var hold := FIRST_HOLD if zone_index == 0 else HOLD
			if not bodies.is_empty() and tick - placed_at == hold and zone_index < ZONES.size():
				shot("zone-%d-roster" % ZONES[zone_index])
				zone_index += 1
				if zone_index >= ZONES.size():
					quit(0)
					return false
				for body in bodies:
					body.queue_free()
				bodies.clear()
				_place()
				placed_at = tick
	return false


func _place() -> void:
	if zone_index >= ZONES.size():
		return
	var zone: int = ZONES[zone_index]
	var offset := -3.6
	for path in BODIES:
		var enemy := (load("res://" + path) as PackedScene).instantiate() as Enemy
		current_scene.add_child(enemy)
		enemy.global_position = actor.global_position + Vector3(offset, 0, 0.4)
		enemy.set_zone_look(zone)
		# A body is only drawn once the stage switches it on, so the capture
		# switches it on and then holds its timers still.
		enemy.activate(true)
		enemy.set_physics_process(false)
		var body := enemy.get_node_or_null("Body") as AnimatedSprite3D
		if body != null and body.sprite_frames != null and body.sprite_frames.has_animation("idle"):
			body.play("idle")
		bodies.append(enemy)
		offset += 2.4
