extends Node3D

# Open-front emergency bays flank the pedestrian concourse.
const Contact = preload("res://street_contact.gd")
const MINT := "68ffdb"
const GOLD := "ffb445"
const BAY_Z := 12.0
const REACH := 2.4
@onready var city = get_parent()
@onready var stage: Stage = city.get_node("Stage")
@onready var actor = city.get_node("Dabik")
var displays := {}
var lamps := {}
var used := {}
var report := ""
var report_time := 0.0
var arcades := preload("res://arcade.gd").new()
var stops: Array[Label3D] = []
var cue := AudioStreamPlayer.new()

var masonry := {}
const STONE := ["554e4f","363441","574d4c","514950","74645a","303047","535066","49434a","353344"]

func slab(x, y, z, w, h, d, paint, lit := false) -> MeshInstance3D:
	var piece: MeshInstance3D = city.block(Vector3(x,y,z),Vector3(w,h,d),paint,lit)
	if not lit and paint in STONE:
		if not masonry.has(paint):
			var surface := ShaderMaterial.new()
			surface.shader = preload("res://cast_concrete.gdshader")
			surface.set_shader_parameter("stone",Color(paint))
			masonry[paint] = surface
		piece.material_override = masonry[paint]
	return piece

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
	add_child(arcades)
	cue.bus = &"SFX"
	add_child(cue)
	add_child(preload("res://ruins.gd").new())
	arcades.add_child(preload("res://evacuation.gd").new())
	# Crossing, storm drains and a tiled plaza with a central evacuation stripe.
	for i in 10:
		slab(NORTH.x,.006,-3.9+i*.93,3.6,.009,.39,"948f89")
	var tiles := slab(0,-.16,12.35,36,.32,13.7,"49495b")
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://concrete.gdshader")
	tiles.material_override = mat
	# Two dropped kerbs and a continuous transverse pedestrian concourse.
	for side in [-1,1]:
		var span: float = 16.0 + side*5
		var centre: float = NORTH.x+side*(2+span*.5)
		slab(centre,.023,5.68,span,.045,.3,"736e6c")
		slab(centre,.008,5.44,span,.014,.17,"211f29")
		bay(side)
	for z in [5.97,15.32]:
		var at := NORTH.x if z < 10 else SOUTH.x
		slab(at,.024,z,3.68,.04,.42,"ad8152")
		for i in 16:
			slab(at-1.68+i*.224,.047,z,.065,.025,.33,"d3ab71")
	slab(0,.24,19,36,.48,.42,"333244")
	for i in range(-17,18,2):
		slab(i,.5,19,1.4,.04,.22,"f99847",true)
	metro()
	stage.wave_started.connect(_wave)
	_wave(1,0,0)

func bay(side: int):
	var paint := MINT if side < 0 else GOLD
	var x := side*14.0
	# Recessed ground floors stay open to both streets, with the upper
	# storeys outside the fighting area so there is no blind spot.
	# The eastern wall projects across the road when the camera scrolls.
	# Let it cut away with the matching shop front.
	var wall: Node3D = arcades.fronts[side]
	arcades.trim(wall,Vector3(side*17.17,1.98,12),Vector3(1.55,3.96,14),"303047")
	# Roof service run follows the outer wall, visible from above.
	for track in [-1,1]:
		arcades.trim(wall,Vector3(side*17.17+track*.32,4.04,12),Vector3(.18,.16,13.87),"615965")
	for i in 7:
		arcades.trim(wall,Vector3(side*17.17,4.14,6+i*2),Vector3(1.46,.09,.14),"262635")
		arcades.trim(wall,Vector3(side*16.35,2,6+i*2),Vector3(.2,4,.23),"535066")
		arcades.trim(wall,Vector3(side*16.34,2.1,7+i*2),Vector3(.15,3.6,1.64),"192339")
		arcades.trim(wall,Vector3(side*16.2,3.85,7+i*2),Vector3(.15,.11,1.9),paint,true)
	# Recessed side gallery. Roof and its brackets clear with the same wall.
	for i in 3:
		var z := 8.3+i*3.52
		var depth := 3.48 if side < 0 or i != 1 else 1.42
		for rib in [-1,1]:
			arcades.trim(wall,Vector3(side*15.39,3.72,z+rib*depth*.46),Vector3(1.82,.16,.12),"49434a")
		arcades.trim(wall,Vector3(side*14.48,3.64,z),Vector3(.1,.28,depth),"27252c")
		arcades.trim(wall,Vector3(side*15.56,3.09,z-depth*.46),Vector3(.17,1.76,.2),"675952").rotation.z = side*.87
	if side > 0: return
	Contact.solid(self,Vector3(x,.97,BAY_Z),Vector3(1.28,1.94,.68))
	slab(x,.62,BAY_Z,1.28,1.24,.68,"18192a")
	slab(x,.67,BAY_Z+.35,1,.82,.03,"393855")
	# Clinic drawers sit on a protected plinth.
	slab(x,.09,BAY_Z,1.34,.18,.73,"303044")
	slab(x,1.27,BAY_Z,1.34,.1,.73,"6c6870")
	slab(x,1.22,BAY_Z+.37,.97,.046,.02,paint,true)

	for row in 2:
		slab(x,.47+row*.4,BAY_Z+.38,.94,.35,.04,"81818b")
		slab(x,.54+row*.4,BAY_Z+.41,.46,.078,.04,"242531")
	slab(x,1.63,BAY_Z,1.12,.64,.22,"121624")
	sign_at(Vector3(x,1.65,BAY_Z+.14),"✚",paint,.56)
	lamps[side] = light(Vector3(x,2.3,BAY_Z),paint,3.8)
	var display := sign_at(Vector3(side*11.75,.19,BAY_Z+3.18),"",paint,.38)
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
	arcades.update_cutaways(fighters)
	for side in displays:
		var display: Label3D = displays[side]
		display.visible = stage.state == Stage.RUNNING and actor.alive and not stage.entrance.active
		if not display.visible: continue
		var near: bool = actor.is_on_floor() and actor.position.distance_to(Vector3(side*14,0,BAY_Z)) <= REACH
		display.visible = near
		if not near: continue
		var title := "FIRST AID"
		if not used.has(side) and Input.is_action_just_pressed("interact"):
			use_clinic()
		if report_time > 0:
			display.text = report
		elif used.has(side):
			display.text = "DEPLETED"
		else:
			display.text = ("[LB]  " if actor.using_pad else "[F]  ") + title

func use_clinic():
	const side := -1
	report_time = 1.2
	var restored: float = actor.health.heal(actor.health.max_health*.35)
	if restored <= 0:
		report = "FULL HEALTH"
		return
	report = "+%d HP" % roundi(restored)
	cue.stream = preload("res://audio/sfx/respawn.wav")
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
			# Reinforced portal set against the shell, outside the north movement limit.
			for side in [-1,1]:
				var column: float = x+side*2.34
				slab(column+side*.89,1.62,-5.44,1.13,3.24,.68,"554e4f")
				slab(column+side*.89,3.25,-5.44,1.33,.17,.81,"363441")
				slab(column,1.99,-5.31,.83,3.98,1.18,"554e4f")
				slab(column,.38,-5.24,1.03,.76,1.25,"363441")
				slab(column,2.18,-4.69,.47,2.77,.12,"272630")
				slab(column,2.74,-4.61,.26,.82,.04,blue,true)
				slab(column-side*.28,3.48,-4.77,.26,1.45,.56,"373440").rotation.z = side*.79
			slab(x,4.04,-5.72,6.14,.54,2.66,"574d4c")
			for rib in [-2,-1,0,1,2]:
				slab(x+rib*1.33,4.34,-5.72,.074,.065,2.66,"38323b")
			slab(x,4.29,-4.38,6.17,.13,.15,"332e34")
			slab(x,3.76,-4.48,5.76,.19,.44,"24222c")
			slab(x,3.64,-4.48,3.52,.055,.15,blue,true)
			slab(x,4.12,-4.36,2.15,.64,.12,"172437")
			sign_at(Vector3(x,4.12,-4.25),"M  04",blue,.41)
			light(Vector3(x,1.7,-3.8),blue,2.1)
		else:
			for j in 7:
				slab(x,.017,16.35+j*.34,3.3,.018,.27,"1b1e34")
				slab(x,.032,16.35+j*.34,3.3,.012,.03,blue,true)
			for side in [-1,1]:
				Contact.solid(self,Vector3(x+side*1.9,.63,17.49),Vector3(.36,1.26,2.9))
				slab(x+side*1.83,.35,17.55,.22,.7,2.78,"232437")
				slab(x+side*1.83,.74,17.55,.22,.07,2.78,blue,true)
			light(Vector3(x,1.5,17),blue,2.8)
		var label := sign_at(Vector3(x,2.27 if north else 4.45,z+.32),"",blue,.37)
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		stops.append(label)

func metro_input():
	for i in 2:
		var label := stops[i]
		label.visible = stage.state == Stage.RUNNING and actor.alive and not stage.entrance.active
		if not label.visible: continue
		var origin := NORTH if i == 0 else SOUTH
		var near: bool = actor.is_on_floor() and actor.position.distance_to(origin) < 1.95
		label.visible = near
		label.text = ("[LB]  " if actor.using_pad else "[F]  ") + ("RIDE SOUTH" if i == 0 else "RIDE NORTH")
		if near and Input.is_action_just_pressed("interact"):
			actor.position = SOUTH + Vector3.FORWARD*2.5 if i == 0 else NORTH + Vector3.BACK*2.5
			actor.velocity = Vector3.ZERO
			city.follow_hunter(1.0)
			cue.stream = preload("res://audio/sfx/menu_confirm.wav")
			cue.play()
			return

func clear_shot():
	for front in arcades.fronts.values():
		front.hide()
	for display in displays.values():
		display.hide()
	for stop in stops:
		stop.hide()
