extends Node3D

# Open-front emergency bays flank the pedestrian concourse.
const MINT := "68ffdb"
const GOLD := "ffb445"
const BAY_Z := 12.0
const REACH := 2.4
const PULSE := 7.0
@onready var city = get_parent()
@onready var stage: Stage = city.get_node("Stage")
@onready var actor = city.get_node("Dabik")
var displays := {}
var lamps := {}
var used := {}
var report := ""
var report_time := 0.0
var roofs := {}
var stops: Array[Label3D] = []
var cue := AudioStreamPlayer.new()

func slab(x, y, z, w, h, d, paint, lit := false) -> MeshInstance3D:
	return city.block(Vector3(x,y,z),Vector3(w,h,d),paint,lit)

func sign_at(at: Vector3, words: String, paint: String, size: float) -> Label3D:
	var label := Label3D.new()
	label.text = words
	label.position = at
	label.font_size = 54
	label.pixel_size = size / 54
	label.modulate = Color(paint)
	label.outline_size = 9
	label.outline_modulate = Color("101122")
	add_child(label)
	return label

func light(at: Vector3, paint: String, power: float) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = Color(paint)
	lamp.light_energy = power
	lamp.omni_range = 7
	add_child(lamp)
	return lamp

func _ready():
	name = "District"
	cue.bus = &"SFX"
	add_child(cue)
	frontage(-13,8,"MEDICAL    07",MINT)
	frontage(-5,7,"M E T R O    04","9ebfff")
	frontage(3,6,"—EARCH   FA—",GOLD)
	# Crossing, storm drains and a tiled plaza with a central evacuation stripe.
	for i in 10:
		slab(0,.006,-3.9+i*.93,3.6,.009,.39,"a4a0a4")
	var tiles := slab(0,-.16,15,36,.32,19,"49495b")
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://concrete.gdshader")
	tiles.material_override = mat
	for i in range(-8,9):
		slab(i*2,.003,12, .025,.006,13,"252839")
	for i in 7:
		slab(0,.003,5.55+i*2,36,.006,.035,"232533")
	for side in [-1,1]:
		slab(side*1.9,.008,12,.09,.012,13,"cc9558")
		slab(side*6,.008,5.8,7,.012,.27,"202030")
		for i in 24:
			slab(side*(2.6+i*.29),.018,5.8,.05,.012,.25,"57596d")
		bay(side)
	for z in [6.6,8.1,9.6]:
		for side in [-1,1]:
			slab(side*.49,.014,z,1.2,.009,.16,"f0ab67").rotation.y = side*.53
	slab(0,.24,19,36,.48,.42,"333244")
	for i in range(-17,18,2):
		slab(i,.5,19,1.4,.04,.22,"f99847",true)
	metro()
	stage.wave_started.connect(_wave)
	_wave(1,0,0)

func frontage(x: float, w: int, words: String, paint: String):
	var height := 9.0 if x < 0 else 6.0
	slab(x,height/2,-8,w,height,3.5,"343447")
	for row in range(2 if x < 0 else 1):
		for i in range(w-1):
			var col := paint if (i+row*3)%5 == 1 else "191e31"
			slab(x-w*.5+1+i,4.74+row*2,-6.2,.78,1.24,.14,col,col == paint)
		slab(x,3.95+row*2,-6.1,w,.13,.44,"636075")
	slab(x,1.46,-6.1,w-.65,2.92,.44,"101325")
	for i in range(w-1):
		slab(x-w*.5+1+i,1.38,-5.82,.89,2.55,.09,"252c40")
		slab(x-w*.5+1+i,1.83,-5.75,.88,.044,.05,paint,true)
	for side in [-1,1]:
		slab(x+side*(w*.5-.22),1.65,-5.85,.44,3.3,1.2,"46455a")
	slab(x,3.25,-5.8,w,.8,1.5,"1b1a29")
	slab(x,2.86,-5.02,w-.25,.055,.08,paint,true)
	sign_at(Vector3(x,3.28,-5),words,paint,.45)
	light(Vector3(x,2,-4),paint,2.2)

func bay(side: int):
	arcade(side)
	var paint := MINT if side < 0 else GOLD
	var x := side*14.0
	# Recessed ground floors stay open to both streets, with the upper
	# storeys outside the fighting area so there is no blind spot.
	slab(side*18,4,12,3.2,8,14,"303047")
	for i in 7:
		slab(side*16.35,2.6,6+i*2,.2,5.2,.23,"535066")
		slab(side*16.34,2.1,7+i*2,.15,3.6,1.64,"192339")
		slab(side*16.2,3.85,7+i*2,.15,.11,1.9,paint,true)
	slab(side*13,.009,12,8,.012,9,"303246")
	for edge in [-1,1]:
		slab(side*13,.018,12+edge*4.5,8,.012,.09,paint,true)
		for i in 8:
			slab(side*9.3,.019,12+edge*(.55+i*.49),.42,.012,.19,paint).rotation.y = side*.5
	slab(x,.62,BAY_Z,1.28,1.24,.68,"18192a")
	slab(x,.67,BAY_Z+.35,1,.82,.03,"393855")
	slab(x,1.27,BAY_Z,1.36,.1,.78,paint,true)
	slab(x,1.63,BAY_Z,1.12,.64,.22,"121624")
	sign_at(Vector3(x,1.65,BAY_Z+.14),"✚" if side < 0 else "⚡",paint,.56)
	lamps[side] = light(Vector3(x,2.3,BAY_Z),paint,3.8)
	var display := sign_at(Vector3(x,2.82,BAY_Z),"",paint,.38)
	display.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	displays[side] = display

func _wave(index: int, _total: int, _count: int):
	if index == 1:
		used.clear()
		report_time = 0
		for lamp in lamps.values():
			lamp.light_energy = 3.8

func _physics_process(dt: float):
	report_time -= dt
	metro_input()
	var fighters := stage.live_targets()
	fighters.append(actor)
	for side in [-1,1]:
		var clear := true
		for fighter in fighters:
			if fighter.position.x * side > 7.8 and fighter.position.z < 6.0:
				clear = false
				break
		for piece in roofs[side]:
			piece.visible = clear
		var display: Label3D = displays[side]
		display.visible = stage.state == Stage.RUNNING and actor.alive and not stage.entrance.active
		if not display.visible: continue
		var near: bool = actor.is_on_floor() and actor.position.distance_to(Vector3(side*14,0,BAY_Z)) <= REACH
		var title := "FIRST AID" if side < 0 else "GRID PULSE"
		if near and not used.has(side) and Input.is_action_just_pressed("interact"):
			activate(side)
		if report_time > 0 and near:
			display.text = report
		elif used.has(side):
			display.text = "DEPLETED"
		else:
			display.text = (("[LB]  " if actor.using_pad else "[F]  ") if near else "") + title

func activate(side: int):
	report_time = 1.2
	if side < 0:
		var restored: float = actor.health.heal(actor.health.max_health*.35)
		if restored <= 0:
			report = "FULL HEALTH"
			return
		report = "+%d HP" % roundi(restored)
		cue.stream = preload("res://audio/sfx/respawn.wav")
	else:
		var hits := 0
		var origin := Vector3(14,0,BAY_Z)
		for target in stage.live_targets():
			if target.position.distance_to(origin) <= PULSE and target.health.damage(35,actor):
				city.impact_fx(target,35,target.position+Vector3.UP)
				hits += 1
		if hits == 0:
			report = "NO TARGETS"
			return
		report = "%d HIT" % hits
		cue.stream = preload("res://audio/sfx/hit.wav")
	used[side] = true
	cue.play()
	var flash: OmniLight3D = lamps[side]
	flash.light_energy = 15
	create_tween().tween_property(flash,"light_energy",.25,.55)

# The same line serves both ends. No exit overlaps the other trigger.
const NORTH := Vector3(-5,0,-4)
const SOUTH := Vector3(0,0,17.7)
func metro():
	for spot in [NORTH,SOUTH]:
		var north: bool = spot == NORTH
		var z: float = -5.43 if north else 18.74
		var x: float = spot.x
		var blue := "87cbff"
		if north:
			slab(x,1.5,z,3.2,2.9,.2,"11101d")
			for side in [-1,1]:
				slab(x+side*1.35,1.5,z+.15,.08,2.67,.09,blue,true)
				slab(x+side*.7,1.48,z+.11,1.23,2.52,.1,"24283b")
				slab(x+side*.7,1.78,z+.22,.93,1.22,.1,"131525")
		else:
			for j in 7:
				slab(x,.017,16.35+j*.34,3.3,.018,.27,"1b1e34")
				slab(x,.032,16.35+j*.34,3.3,.012,.03,blue,true)
			for side in [-1,1]:
				slab(x+side*1.83,.35,17.55,.22,.7,2.78,"232437")
				slab(x+side*1.83,.74,17.55,.22,.07,2.78,blue,true)
			light(Vector3(x,1.5,17),blue,2.8)
		var label := sign_at(Vector3(x,2.56 if north else 4.45,z+.32),"",blue,.37)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		stops.append(label)

func metro_input():
	for i in 2:
		var label := stops[i]
		label.visible = stage.state == Stage.RUNNING and actor.alive and not stage.entrance.active
		if not label.visible: continue
		var origin := NORTH if i == 0 else SOUTH
		var near: bool = actor.is_on_floor() and actor.position.distance_to(origin) < 1.95
		label.text = "M   04" if not near else ("[LB]  " if actor.using_pad else "[F]  ") + ("SOUTH PLAZA" if i == 0 else "NORTH LABS")
		if near and Input.is_action_just_pressed("interact"):
			actor.position = SOUTH + Vector3.FORWARD*2.5 if i == 0 else NORTH + Vector3.BACK*2.5
			actor.velocity = Vector3.ZERO
			city.follow_hunter(1.0)
			cue.stream = preload("res://audio/sfx/menu_confirm.wav")
			cue.play()
			return

func arcade(side: int):
	var tint := MINT if side < 0 else GOLD
	# Glazed upper floors, canopy, suspended wayfinding and service pipes.
	var x := side*13.2
	var first: int = city.get_child_count()
	slab(x,3.92,6.45,7.9,.25,1.95,"252438")
	slab(x,4.34,7.4,7.91,.91,.12,"161829")
	slab(x,3.87,7.49,7.87,.053,.07,tint,true)
	var header := sign_at(Vector3(x,4.34,7.5),"✚    EMERGENCY" if side < 0 else "ϟ    GRID   /   09",tint,.53)
	for i in 6:
		var sx := side*(9.97+i*1.28)
		slab(sx,5.7,6.24,1.22,2.75,.28,"242839" if i%3 else "394155")
		slab(sx,5.7,6.4,.053,2.75,.1,"161725")
		slab(sx,6.33,6.43,1.2,.07,.07,tint if i%3 == 1 else "4b4d63",true)
	for j in 3:
		slab(side*16.1,1+j*.28,12,.15,.16,13,"999298")
		slab(side*16,1+j*.28,12,.055,.04,13,tint,true)
	for j in 2:
		var post := side*(9.42+j*6.75)
		slab(post,3.85,7.34,.13,.9,.14,"181926")
		slab(post,3.45,7.36,.28,.08,.25,tint,true)
	roofs[side] = [header]
	for i in range(first,city.get_child_count()):
		roofs[side].append(city.get_child(i))
	light(Vector3(x,2.55,7),tint,3)

func clear_shot():
	for pieces in roofs.values():
		for piece in pieces:
			piece.hide()
	for display in displays.values():
		display.hide()
	for stop in stops:
		stop.hide()
