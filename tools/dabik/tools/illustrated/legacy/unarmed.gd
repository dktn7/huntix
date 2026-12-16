extends "res://dabik.gd"
const PLAIN = preload("res://base/idle.png")
const RUN = preload("res://base/side.png")
const BACK_RUN = preload("res://base/rear.png")
const FRONT_RUN = preload("res://base/front.png")
const LEAP = preload("res://base/city.png")
const GUARD = preload("res://base/guard.png")
var defending := false

func _ready():
	super._ready()
	show_pose(CITY,0)
	var tip := Label.new()
	tip.text = "DABIK   /   UNARMED      G   Toggle guard"
	tip.position = Vector2(40,650)
	tip.add_theme_constant_override("outline_size",6)
	get_node("../HUD").add_child.call_deferred(tip)

func _input(event):
	super._input(event)
	if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_G:
		defending = not defending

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
		sprite.frame = 0
		sprite.texture = GUARD
		sprite.hframes = 4
		sprite.vframes = 3
		sprite.material_override.set_shader_parameter("sheet",GUARD)
		sprite.frame = 8 if tick>=96 and tick<102 else int(tick/12)%8
		sprite.pixel_size = lane_scale()*0.0078
		sprite.offset.y = 196
	else:
		var row := 2 if facing==Facing.BACK else (0 if facing==Facing.FRONT else 1)
		super.show_pose(PLAIN,row*8+int(idle_time*2.5)%8)
