extends "res://dabik.gd"
const PLAIN = preload("res://base/idle.png")
const RUN = preload("res://base/side.png")
const BACK_RUN = preload("res://base/rear.png")
const FRONT_RUN = preload("res://base/front.png")
const LEAP = preload("res://base/city.png")
const GUARD = preload("res://base/guard.png")
const CLIPS: SpriteFrames = preload("res://base/unarmed.tres")
const COMBAT = preload("res://base/combat.png")
var strike: StringName = &""
var step := 0
var elapsed := 0.0
var queued := false
var mirrored := false
var defending := false
var equipment := ""
var layers := {}
var tip := Label.new()

func apply_item(material: ShaderMaterial):
	material.set_shader_parameter("armed", equipment != "")
	if equipment != "":
		material.set_shader_parameter("item", layers[equipment][sprite.texture])

func configure_echo(material: ShaderMaterial):
	apply_item(material)

func equip(name: String):
	equipment = name
	apply_item(sprite.material_override)
	var label := "Unarmed" if name == "" else name.capitalize()
	tip.text = label + "    /    1  Unarmed    2  Steel    3  Frost       G  Guard    J  Combo / air strike    K  Heavy"

func _ready():
	super._ready()
	show_pose(CITY,0)
	for name in ["steel","frost"]:
		layers[name] = {}
		for sheet in [PLAIN,RUN,BACK_RUN,FRONT_RUN,LEAP,GUARD,COMBAT]:
			layers[name][sheet] = load("res://base/"+name+"/"+sheet.resource_path.get_file())
	equip("")
	tip.position = Vector2(450,661)
	tip.add_theme_constant_override("outline_size",6)
	get_node("../HUD").add_child.call_deferred(tip)

func _input(event):
	super._input(event)
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode in [KEY_1,KEY_2,KEY_3]:
		equip(["","steel","frost"][event.keycode-KEY_1])
	elif event.keycode == KEY_G:
		defending = not defending
	elif event.keycode in [KEY_J, KEY_K] and blink_time <= 0:
		if strike == &"":
			mirrored = sprite.flip_h
			if not is_on_floor():
				start_clip(&"air_strike")
			else:
				start_clip(&"jab" if event.keycode == KEY_J else &"heavy")
		elif event.keycode == KEY_J and strike in [&"jab", &"cross"]:
			queued = true

# Plant the feet during grounded strikes. Keep air steering and Blink direction.
func movement_input() -> Vector2:
	if strike != &"" and is_on_floor() and not Input.is_action_just_pressed("blink"):
		return Vector2.ZERO
	return super.movement_input()

func start_clip(name: StringName):
	strike = name
	step = 0
	elapsed = 0
	queued = false

func advance_clip():
	while elapsed + 0.00001 >= CLIPS.get_frame_duration(strike, step):
		elapsed -= CLIPS.get_frame_duration(strike, step)
		step += 1
		if step == CLIPS.get_frame_count(strike):
			if strike == &"air_strike":
				step -= 1
				elapsed = 0
			elif queued:
				start_clip(&"cross" if strike == &"jab" else &"heavy")
			else:
				start_clip(&"")
			break

func animate(pace: float):
	if strike != &"":
		if blink_time > 0 or (not is_on_floor() and strike != &"air_strike"):
			start_clip(&"")
		elif strike == &"air_strike" and is_on_floor():
			start_clip(&"strike_land")
		else:
			advance_clip()
	if strike == &"":
		sprite.flip_h = heading.x < 0
		super.animate(pace)
		apply_item(sprite.material_override)
		return
	var texture := CLIPS.get_frame_texture(strike, step) as AtlasTexture
	var cell := Vector2i(texture.region.position / texture.region.size)
	sprite.flip_h = mirrored
	sprite.material_override.set_shader_parameter("yaw", 0.0)
	sprite.material_override.set_shader_parameter("squash", 1.0)
	show_large(COMBAT, cell.y * 4 + cell.x)
	apply_item(sprite.material_override)
	elapsed += get_physics_process_delta_time() * CLIPS.get_animation_speed(strike)

func show_large(sheet: Texture2D, index: int):
	if sprite.texture != sheet:
		sprite.frame = 0
		sprite.texture = sheet
		sprite.hframes = 4
		sprite.vframes = sheet.get_height() / 448
		sprite.material_override.set_shader_parameter("sheet",sheet)
	sprite.frame = index
	sprite.pixel_size = lane_scale()*0.0078
	sprite.offset.y = 196

func show_pose(sheet:Texture2D,index:int):
	sprite.offset.y = 182
	if sheet==SIDE_SHEET and index<24:
		super.show_pose(RUN,index)
		if index<12: sprite.pixel_size = lane_scale()*0.00725
	elif sheet==REAR or sheet==FRONT:
		super.show_pose(BACK_RUN if sheet==REAR else FRONT_RUN,index)
	elif sheet==CITY and index>=32:
		super.show_pose(LEAP,index-32)
	elif defending and facing==Facing.SIDE:
		var tick := int(idle_time*60)%192
		show_large(GUARD, 8 if tick>=96 and tick<102 else int(tick/12)%8)
	else:
		var row := 2 if facing==Facing.BACK else (0 if facing==Facing.FRONT else 1)
		super.show_pose(PLAIN,row*8+int(idle_time*2.5)%8)
