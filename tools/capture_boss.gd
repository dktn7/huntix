extends SceneTree

# Captures the City Breach boss in the real stage next to Dabik and a bruiser,
# for a scale and grounding check. Run with a display:
#   godot --path . --audio-driver Dummy --resolution 1280x720 --script tools/capture_boss.gd

var tick := 0
var actor
var boss: Enemy

func _initialize():
	change_scene_to_file("res://city_breach.tscn")

func shot(name: String):
	var image := current_scene.get_viewport().get_texture().get_image()
	image.save_png("res://docs/stage-01/%s.png" % name)
	print("SAVED ", name, " ", image.get_size())

func place(path: String, offset: Vector3) -> Enemy:
	var enemy := (load(path) as PackedScene).instantiate() as Enemy
	current_scene.add_child(enemy)
	enemy.global_position = actor.global_position + offset
	enemy.target = actor
	enemy.activate(true)
	return enemy

func _physics_process(_delta):
	if not current_scene:
		return false
	tick += 1
	actor = current_scene.get_node("Dabik")
	match tick:
		1:
			current_scene.get_node("HUD/Title").begin()
		2:
			# Keep the wave spawner and the wave banner out of the shot.
			current_scene.get_node("Stage").stop()
			current_scene.get_node("HUD/WaveBanner").visible = false
		4:
			# A bruiser on the left for the size comparison, the boss on the right
			# at the distance he fights from.
			place("res://bruiser.tscn", Vector3(-3.2, 0, -0.2))
			boss = place("res://vrael.tscn", Vector3(3.6, 0, -0.4))
		8:
			shot("boss-roster")
		30:
			shot("boss-telegraph")
		32:
			# Hold him in reach so the armour half of the wind-up is in frame.
			boss.global_position = actor.global_position + Vector3(2.4, 0, -0.2)
		52:
			shot("boss-swing")
		58:
			quit(0)
	return false
