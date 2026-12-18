extends SceneTree

# Run with a display after import. Frames go to the local import directory.
var tick := 0

func _initialize():
	change_scene_to_file("res://city_breach.tscn")

func _physics_process(_dt):
	if not current_scene: return false
	var stage: Stage = current_scene.get_node("Stage")
	tick += 1
	if tick == 1:
		current_scene.get_node("HUD/Title").begin()
		stage.set_physics_process(false)
		current_scene.get_node("HUD/WaveBanner").hide()
	if tick%5 == 1:
		var index := 1+floori(tick/10.0)
		stage._set_block(index)
		current_scene.hunter.position = Vector3(index*Stage.BLOCK,0,Stage.SOUTH[index] if tick%10 < 5 else -2)
		current_scene.follow_hunter(1.0)
	if tick%5 == 0:
		var frame: Image = current_scene.get_viewport().get_texture().get_image()
		if frame.save_png("res://.godot/street-%02d.png" % tick) != OK:
			quit(1)
	if tick == 30:
		preload("res://tests/finish_run.gd").finish(self,false)
	return false
