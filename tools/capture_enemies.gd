extends SceneTree

# Captures the three enemy archetypes and a telegraphed wind-up in the real
# stage for a visual check. Run with a display:
#   godot --path . --audio-driver Dummy --resolution 1280x720 --script tools/capture_enemies.gd

var tick := 0
var actor
var bruiser: Enemy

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
			place("res://grunt.tscn", Vector3(2.2, 0, 0.6))
			place("res://ranged.tscn", Vector3(6.0, 0, -0.8))
			bruiser = place("res://bruiser.tscn", Vector3(-3.4, 0, -0.2))
		10:
			shot("enemy-roster")
		40:
			shot("enemy-telegraph")
		42:
			# The bruiser walks in slower than the grunt; put it in reach so the
			# armoured half of its long wind-up is in the frame.
			bruiser.global_position = actor.global_position + Vector3(-1.9, 0, -0.2)
		56:
			shot("enemy-armour-glow")
		60:
			quit(0)
	return false
