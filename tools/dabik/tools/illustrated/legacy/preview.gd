extends "res://dabik.gd"

const POLISHED = preload("res://legacy/polished.tres")
const ORIGINAL = preload("res://legacy/legacy_timing.tres")
const NAMES = ["attack_light","attack_heavy","hurt","collapse","revive","dead","attack_chain"]
var library: SpriteFrames = POLISHED
var clip := ""
var queued_attack := ""
var index := 0
var elapsed := 0.0
var slow := false
var paused := false
var banner := Label.new()

func _ready():
	super._ready()
	banner.position = Vector2(36,646)
	banner.add_theme_font_size_override("font_size",20)
	banner.add_theme_color_override("font_color",Color("ffe4bf"))
	banner.add_theme_constant_override("outline_size",8)
	get_node("../HUD/Overlay").visible = false
	get_node("../HUD").add_child.call_deferred(banner)
	refresh()

func refresh():
	var title := "DABIK    /    " + (clip.replace("_"," ").to_upper() if clip else "CITY BREACH")
	if clip:
		title += "     %02d / %02d" % [index+1,library.get_frame_count(clip)]
	banner.text = title + ("     LEGACY" if library==ORIGINAL else "     POLISHED") + ("   0.25×" if slow else "   1×")
	banner.text += "\n1/J Light   2/K Heavy   3 Hurt   4 Down   5 Revive   6 Death   7 Chain   F2 Timing   F3 Slow   P Pause   R Reset"

func _input(event):
	super._input(event)
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	var code = event.keycode
	if code == KEY_J: code = KEY_1
	if code == KEY_K: code = KEY_2
	if code >= KEY_1 and code <= KEY_7 and is_on_floor() and blink_time <= 0:
		var next: String = NAMES[code-KEY_1]
		if next == "attack_chain" and library == ORIGINAL:
			library = POLISHED
		if next.begins_with("attack_") and clip.begins_with("attack_"):
			queued_attack = next
		else:
			play(next)
	elif code == KEY_R:
		play("")
	elif code == KEY_F2:
		library = ORIGINAL if library == POLISHED else POLISHED
		play(clip if library.has_animation(clip) else "")
	elif code == KEY_F3:
		slow = not slow
	elif code == KEY_P:
		paused = not paused
	refresh()

func play(next: String):
	clip = next
	queued_attack = ""
	index = 0
	elapsed = 0
	paused = false
	if clip:
		velocity = Vector3.ZERO
		sprite.offset.y = 196
		sprite.material_override.set_shader_parameter("yaw",0.)
		sprite.material_override.set_shader_parameter("squash",1.)
		draw_cel()
	else:
		sprite.offset.y = 182
		animate(0)
	refresh()

func draw_cel():
	var tex := library.get_frame_texture(clip,index) as AtlasTexture
	var cell := Vector2i(tex.region.position / Vector2(512,448))
	if sprite.texture != tex.atlas:
		sprite.frame = 0
		sprite.texture = tex.atlas
		sprite.hframes = 8
		sprite.vframes = tex.atlas.get_height() / 448
		sprite.material_override.set_shader_parameter("sheet",tex.atlas)
	sprite.frame_coords = cell
	sprite.pixel_size = 0.0078 * lane_scale()
	refresh()

func _physics_process(dt: float):
	if paused:
		return
	if not clip:
		super._physics_process(dt)
		return
	cooldown = maxf(0,cooldown-dt)
	elapsed += dt * library.get_animation_speed(clip) * (0.25 if slow else 1.0)
	while elapsed+0.00001 >= library.get_frame_duration(clip,index):
		elapsed -= library.get_frame_duration(clip,index)
		index += 1
		if index == library.get_frame_count(clip):
			if queued_attack != "":
				play(queued_attack)
				return
			match clip:
				"collapse": play("downed")
				"dead":
					index -= 1
					paused = true
					draw_cel()
				"downed":
					index = 0
					draw_cel()
				_: play("")
			return
		draw_cel()
