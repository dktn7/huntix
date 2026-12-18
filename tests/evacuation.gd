extends SceneTree

var frame := 0
var failed := false

func check(ok: bool, message: String):
	print("PASS " if ok else "FAIL ",message)
	failed = failed or not ok

# Lowest possible foot line on the playable side of the parapet.
func roof_clear(bus: Node3D, camera: Camera3D) -> bool:
	var limit := camera.unproject_position(Vector3(-8,0,18.1)).y
	for panel in bus.get_children():
		if not panel is MeshInstance3D: continue
		for i in 8:
			var at: Vector3 = panel.to_global(panel.get_aabb().get_endpoint(i))
			if camera.unproject_position(at).y <= limit: return false
	return true

func _initialize():
	change_scene_to_file("res://city_breach.tscn")

func _physics_process(_dt):
	if not current_scene: return false
	frame += 1
	var district = current_scene.get_node("District")
	var scene = district.arcades.get_node("Evacuation")
	match frame:
		1:
			district.stage.spawn_gap = 100
			current_scene.get_node("HUD/Title").begin()
			district.actor.position = Vector3(-8,0,18)
			current_scene.follow_hunter(1)
		118:
			check(roof_clear(scene.get_node("Shuttle04"),current_scene.camera),"shuttle clears boots at south limit")
		120,132,144:
			if DisplayServer.get_name() != "headless":
				root.get_texture().get_image().save_png("res://.godot/lane%d.png" % frame)
			if frame < 144: district.actor.position.x += 8
			current_scene.follow_hunter(1)
		145:
			district.stage.enemies[0].position = Vector3(-10,0,0)
			check(scene.signals.visible,"warning lights powered")
			district.activate(1)
		147:
			check(scene.signals.visible and not district.used.has(1),"empty pulse preserves roadside lights")
			district.stage.enemies[0].position = Vector3(10,0,12)
			district.activate(1)
		152:
			check(not scene.signals.visible,"successful pulse cuts warning lights")
			district.stage.stop()
			district.stage.start()
		160:
			check(scene.signals.visible,"restart restores lights")
			preload("res://tests/finish_run.gd").finish(self,failed)
	return false
