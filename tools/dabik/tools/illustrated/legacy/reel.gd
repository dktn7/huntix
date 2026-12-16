extends SceneTree
var tick := 0
var seen := {}
var failed := false
func _initialize():
	change_scene_to_file("res://legacy/preview.tscn")

func _physics_process(_dt):
	if not current_scene:
		return false
	tick += 1
	var a = current_scene.get_node("Dabik")
	if a.clip:
		seen[a.clip] = true
		if a.sprite.offset.y != 196 or a.sprite.texture != a.sprite.material_override.get_shader_parameter("sheet"):
			failed = true
	elif a.sprite.offset.y != 182:
		failed = true
	match tick:
		1:
			for lib in [a.ORIGINAL,a.POLISHED]:
				for name in lib.get_animation_names():
					for i in lib.get_frame_count(name):
						var frame = lib.get_frame_texture(name,i)
						if not Rect2(Vector2.ZERO,frame.atlas.get_size()).encloses(frame.region):
							failed = true
		24: a.play("attack_light")
		69: a.play("attack_heavy")
		153: a.play("hurt")
		192: a.play("collapse")
		300: a.play("revive")
		384: a.play("dead")
		468:
			failed = failed or not a.paused or a.clip!="dead" or a.index!=23
			a.play("")
		481:
			failed = failed or seen.size()!=7 or a.sprite.offset.y!=182
			print("FAIL" if failed else "PASS"," Legacy states ",seen.keys())
			quit(1 if failed else 0)
	return false
