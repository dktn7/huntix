extends SceneTree
var tick := 0
var seen := {}
func _initialize():
	var library := load("res://base/unarmed.tres") as SpriteFrames
	if not library or library.get_animation_names().size()!=17:
		printerr("FAIL unarmed animation set")
		quit(1)
		return
	for name in library.get_animation_names():
		for i in library.get_frame_count(name):
			var frame := library.get_frame_texture(name,i) as AtlasTexture
			if not frame or frame.get_size()!=Vector2(512,448) or not Rect2(Vector2.ZERO,frame.atlas.get_size()).encloses(frame.region):
				printerr("FAIL atlas region ",name," ",i)
				quit(1)
				return
	print("PASS 17 unarmed clips, padded frame sizes and atlas bounds")
	change_scene_to_file("res://unarmed.tscn")
func _physics_process(_dt):
	if not current_scene: return false
	tick += 1
	var a = current_scene.get_node("Dabik")
	var sheet = a.sprite.texture.resource_path
	if not sheet.begins_with("res://base/") or a.sprite.material_override.get_shader_parameter("sheet")!=a.sprite.texture:
		printerr("FAIL ",tick," ",sheet)
		quit(1)
		return false
	seen[sheet] = true
	match tick:
		5: a.defending = true
		26: Input.action_press("right")
		46: Input.action_release("right"); Input.action_press("jump")
		50: Input.action_release("jump")
		100: Input.action_press("up")
		115: Input.action_press("blink")
		119: Input.action_release("blink")
		131: Input.action_release("up"); Input.action_press("down")
		159: Input.action_release("down")
		180:
			print(seen.keys())
			quit(0 if seen.size()==6 else 1)
	return false
