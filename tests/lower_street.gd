extends SceneTree

func _initialize():
	change_scene_to_file("res://city_breach.tscn")

var checked := false

func _process(_dt):
	if not current_scene or checked: return false
	checked = true
	var failed := false
	for i in range(1,4):
		var street := current_scene.get_node_or_null("Crossings/LowerStreet%d" % i) as Node3D
		if not street or street.get_child_count() != 1:
			printerr("FAIL missing street batch ",i)
			failed = true
			continue
		var batch := street.get_child(0) as MultiMeshInstance3D
		var bounds := batch.multimesh.custom_aabb
		var edge := street.global_position.z + bounds.position.z
		if edge <= Stage.SOUTH[i] or bounds.position.y > -2 or bounds.end.y < 0 or bounds.size.x < Stage.BLOCK:
			printerr("FAIL street extent ",i," ",bounds)
			failed = true
		if not street.find_children("*","CollisionObject3D",true,false).is_empty():
			printerr("FAIL decorative collision ",i)
			failed = true
	if not failed: print("PASS three recessed streets outside the arena limits")
	preload("res://tests/finish_run.gd").finish(self,failed)
	return false
