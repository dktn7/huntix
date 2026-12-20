extends SceneTree

func _initialize():
	change_scene_to_file("res://city_breach.tscn")

var checked := false

func _process(_dt):
	if checked or not current_scene: return false
	checked = true
	var camera: Camera3D = current_scene.camera
	var sky: Sprite3D = current_scene.skyline
	var failed := false
	for lens in [7.9,11.2,13.45,24.0]:
		camera.size = lens
		var half_width := camera.size * root.get_visible_rect().size.aspect() * .5
		for crossing in range(1,4):
			var start := Stage.BLOCK * crossing
			camera.position.x = start - .01
			current_scene._sync_skyline()
			var delta := sky.position.x - camera.position.x
			camera.position.x = start + .01
			current_scene._sync_skyline()
			var offset := sky.position - camera.position
			var extent := sky.texture.get_size() * sky.pixel_size * .5
			var continuous := absf(offset.x - delta) < .01
			var covered := extent.x >= half_width + absf(offset.x) and offset.dot(camera.basis.y) + extent.y >= camera.size * .5
			if not continuous or not covered:
				printerr("FAIL skyline at ",start," lens ",lens)
				failed = true
	if not failed: print("PASS panorama covers and crosses three boundaries at four zooms")
	preload("res://tests/finish_run.gd").finish(self,failed)
	return false
