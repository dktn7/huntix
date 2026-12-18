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
	var overlays := [load("res://base/steel.tres"),load("res://base/frost.tres")]
	for name in library.get_animation_names():
		for i in library.get_frame_count(name):
			var frame := library.get_frame_texture(name,i) as AtlasTexture
			if not frame or frame.get_size()!=Vector2(512,448) or not Rect2(Vector2.ZERO,frame.atlas.get_size()).encloses(frame.region):
				printerr("FAIL atlas region ",name," ",i)
				quit(1)
				return
			for overlay in overlays:
				if not matching_layer(library,overlay,name,i,frame):
					printerr("FAIL overlay registration ",name," ",i)
					quit(1)
					return
	print("PASS steel and frost registered against all 22 body clips")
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
	if tick == 2:
		for variant in ["steel","frost"]:
			for atlas in a.layers[variant]:
				var overlay = a.layers[variant][atlas]
				if not overlay or overlay.get_size() != atlas.get_size():
					printerr("FAIL equipment grid ",variant," ",atlas)
					quit(1)
					return false
	if tick in [2,118,209,305,391]:
		var before = [a.strike,a.step,a.sprite.texture,a.sprite.frame]
		var key = {2:KEY_2,118:KEY_3,209:KEY_2,305:KEY_3,391:KEY_1}[tick]
		press(a,key)
		if before != [a.strike,a.step,a.sprite.texture,a.sprite.frame]:
			printerr("FAIL equipment reset the action")
			quit(1)
			return false
	var variant := "" if tick<2 or tick>=391 else ("steel" if tick<118 or (tick>=209 and tick<305) else "frost")
	var material = a.sprite.material_override
	if material.get_shader_parameter("armed") != (variant!="") or (variant!="" and material.get_shader_parameter("item")!=a.layers[variant][a.sprite.texture]):
		printerr("FAIL item mismatch ",tick," ",sheet)
		quit(1)
		return false
	if tick==118:
		var echoes := get_nodes_in_group("blink_echo")
		if echoes.is_empty() or echoes[0].material_override.get_shader_parameter("item")!=a.layers.steel[echoes[0].texture]:
			printerr("FAIL Blink did not retain the original equipment")
			quit(1)
			return false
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

func matching_layer(body: SpriteFrames, layer: SpriteFrames, clip: StringName, index: int, frame: AtlasTexture) -> bool:
	if not layer or not layer.has_animation(clip):
		return false
	if layer.get_frame_count(clip) != body.get_frame_count(clip):
		return false
	var item := layer.get_frame_texture(clip,index) as AtlasTexture
	return (item and item.region == frame.region and item.margin == frame.margin
		and item.atlas.resource_path == layer.resource_path.get_basename()+"/"+frame.atlas.resource_path.get_file()
		and layer.get_animation_loop(clip) == body.get_animation_loop(clip)
		and layer.get_animation_speed(clip) == body.get_animation_speed(clip)
		and layer.get_frame_duration(clip,index) == body.get_frame_duration(clip,index))
