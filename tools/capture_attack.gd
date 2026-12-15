extends SceneTree

# Captures a landed hit and the key prompt for a visual check.
# Run with a display: DISPLAY=:0 godot --path . --script tools/capture_attack.gd
# The target body is invisible; only the hit burst shows.
var tick := 0
var target: StaticBody3D

func _initialize():
	change_scene_to_file("res://city_breach.tscn")

func shot(name: String):
	var image := current_scene.get_viewport().get_texture().get_image()
	image.save_png("res://docs/stage-01/%s.png" % name)
	print("SAVED ", name, " ", image.get_size())

func _physics_process(_delta):
	if not current_scene:
		return false
	tick += 1
	var actor = current_scene.get_node("Dabik")
	match tick:
		1:
			current_scene.get_node("HUD/Title").begin()
		6:
			target = StaticBody3D.new()
			var shape := CollisionShape3D.new()
			var sphere := SphereShape3D.new()
			sphere.radius = 0.6
			shape.shape = sphere
			shape.position = Vector3(0, 1.0, 0)
			target.add_child(shape)
			var health := Health.new()
			health.name = "Health"
			target.add_child(health)
			current_scene.add_child(target)
			target.global_position = actor.global_position + Vector3(1.3, 0, 0)
		20:
			# The query needs the physics step, so swing here and not in _process.
			print("swing ", actor.attack.light())
		22:
			print("target health ", target.get_node("Health").current_health)
		26: shot("attack-hit")
		30: quit(0)
	return false
