extends SceneTree

# Photographs the bar over a body at four different amounts of health, so the
# sizes and colours can be judged against the street rather than described:
#   godot --path . --audio-driver Dummy --resolution 1280x720 --script tools/capture_pips.gd
# Writes docs/stage-01/enemy-health-pips.png.

const BODIES := ["grunt.tscn", "bruiser.tscn", "husk.tscn"]
const KEEP := [0.5, 0.33, 0.12]

var tick := 0
var actor

func _initialize():
	change_scene_to_file("res://city_breach.tscn")

func shot(name: String):
	var image := current_scene.get_viewport().get_texture().get_image()
	image.save_png("res://docs/stage-01/%s.png" % name)
	print("SAVED ", name)

func _physics_process(_delta):
	if not current_scene:
		return false
	actor = current_scene.get_node("Dabik")
	tick += 1
	match tick:
		1:
			current_scene.get_node("HUD/Title").begin()
		2:
			current_scene.get_node("Stage").stop()
			current_scene.get_node("HUD/WaveBanner").visible = false
		4:
			var offset := -2.6
			for index in BODIES.size():
				var enemy := (load("res://" + BODIES[index]) as PackedScene).instantiate() as Enemy
				current_scene.add_child(enemy)
				enemy.global_position = actor.global_position + Vector3(offset, 0, 0.4)
				enemy.target = null
				enemy.activate(true)
				enemy.set_physics_process(false)
				var body := enemy.get_node_or_null("Body") as AnimatedSprite3D
				if body != null and body.sprite_frames != null and body.sprite_frames.has_animation("idle"):
					body.play("idle")
				var keep: float = KEEP[index]
				if keep < 1.0:
					enemy.health.damage(enemy.health.current_health * (1.0 - keep), enemy)
				offset += 2.6
		60:
			shot("enemy-health-pips")
			quit(0)
	return false
