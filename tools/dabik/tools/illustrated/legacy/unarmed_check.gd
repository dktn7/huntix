extends SceneTree
var tick := 0
var seen := {}
var planted_at := Vector3.ZERO
var combat_frames := {}
func _initialize():
	var library := load("res://base/unarmed.tres") as SpriteFrames
	if not library or library.get_animation_names().size()!=22:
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
	print("PASS 22 unarmed clips, padded frame sizes and atlas bounds")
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
	if sheet.ends_with("combat.png"):
		combat_frames[a.sprite.frame] = true
	if tick > 205 and tick < 260 and not a.position.is_equal_approx(planted_at):
		printerr("FAIL foot slide ",tick)
		quit(1)
		return false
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
		180: Input.action_press("left")
		188: Input.action_release("left")
		196,204,220,280,340: press(a,KEY_J)
		205:
			planted_at = a.position
			Input.action_press("right")
		251: Input.action_release("right")
		267: Input.action_press("jump")
		270: Input.action_release("jump")
		343: Input.action_press("blink")
		348: Input.action_release("blink")
		375: press(a,KEY_K)
		420:
			print(seen.keys())
			print("Combat cells displayed ", combat_frames.size(), "/24")
			quit(0 if seen.size()==7 and combat_frames.size()==24 else 1)
	var expected = {204:"jab",220:"cross",243:"heavy",260:"heavy",266:"",
		288:"air_strike",307:"air_strike",315:"strike_land",333:"",
		343:"jab",346:"",383:"heavy",414:""}
	if tick in expected and (a.strike!=expected[tick] or not a.sprite.flip_h or
			(a.strike!=&"" and (not sheet.ends_with("combat.png") or a.sprite.offset.y!=196))):
		printerr("FAIL strike ",tick," ",a.strike," ",sheet," ",a.sprite.flip_h)
		quit(1)
	return false

func press(actor,key):
	var event := InputEventKey.new()
	event.keycode = key
	event.pressed = true
	actor._input(event)
