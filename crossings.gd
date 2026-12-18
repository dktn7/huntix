extends Node3D

@onready var city = get_parent()
@onready var district = city.get_node("District")
@onready var street = district.arcades
@onready var stage: Stage = city.get_node("Stage")
var damage := preload("res://street_damage.gd").new()
var gates: Array[Node3D] = []
var guide_lights: Array[Node3D] = []
const TINT := ["","ffc25c","60e5eb","ff633b"]

func _ready():
	name = "Crossings"
	add_child(damage)
	for index in range(1,4):
		build(index)
	stage.changed.connect(refresh)
	refresh()

func refresh():
	for i in gates.size():
		var open := stage.route_open and stage.wave == i+1
		gates[i].position.x = 4.0 if stage.block_x > i*Stage.BLOCK else 0.0
		gates[i].visible = not open
		guide_lights[i].visible = open

func slab(x,y,z,w,h,d,color,lit := false):
	return district.slab(x,y,z,w,h,d,color,lit)

func build(index: int):
	var x := Stage.BLOCK * index
	var tint: String = TINT[index]
	var fire = district.get_node("Ruins/Firefront")
	# The delivery road ends at the containment threshold.
	var road = slab(x-15 if index==3 else x,-.2,0,11,.4,6 if index==3 else 36,"777583")
	road.rotation.y = PI/2
	road.material_override = city.asphalt
	# Back the modular walls with a continuous dark interior at floor height.
	slab(x,1.62,-8.75,36,3.54,.44,"191925")
	# The failed bays expose the same distant city through each structure.
	# Keep the floor below them sealed and the cinematic shutter intact.
	var broken_bays: Array = [[1, 5, 6, 7], [1, 3, 4, 5, 7], [1, 2, 4, 5, 6]][index-1]
	slab(x,3.34,-6.86,36,.37,2.64,"312e39")
	for i in 9:
		var post := x-18+i*4
		if index==3 and i>=8: break
		var snapped := i in broken_bays and i-1 in broken_bays
		var height := 3.75+.21*(i%3) if snapped else 6.6
		slab(post,height*.5,-6.05,.46 if index==1 else .24,height,.53,"373440")
		if snapped:
			slab(post+.39,height+.18,-6.02,1.26,.21,.44,"8d5842").rotation.z = -.54
		elif (i+index)%3 == 1:
			slab(post+.65,4.42,-5.95,.19,2.54,.26,"745044").rotation.z = -.58
		slab(post,3.37,-5.73,.5,.43,.27,"514a4c")
	courtyard(index,x,tint,fire)
	slab(x,-.15,-8,36,.3,5,"332d39")
	slab(x,.1,-5.21,36,.2,.54,"544e57")
	for j in 36:
		slab(x-17.5+j,.218,-5.16,.86,.03,.22,tint if j%2 else "1c1b28")
	for i in 9:
		var at := x-16+i*4
		if index == 3 and i >= 7: continue
		var mesh: Mesh = street.SHUTTERS if index == 1 or i%4 == 1 else street.GARAGE
		if index==2 and i in [2,6]:
			mesh = street.MEDICAL
		street.place(self,mesh,Vector3(at,-.1,-7.25),Vector3(.01,.016,.012),"Buildings_001")
		if i in broken_bays:
			var side := 1 if (i + index) % 2 else -1
			var height := .32 + .22 * ((i * 2 + index) % 4)
			slab(at + side*1.51,3.5 + height*.5,-6.71,.96,height,1.45,"3a3238")
			slab(at + side*1.15,3.68 + height,-6.27,1.84,.19,.64,"524245").rotation.z = side*.31
			for rod in 3:
				slab(at + side*(1.08 + rod*.29),3.72 + height,-6.19,.048,.86 + .33*rod,.06,"211f2c").rotation.z = side*(.45 - .17*rod)
		else:
			slab(at,5.43,-8.75,4,4.08,.44,"191925")
			if (i+index)%3 == 0:
				# Louvered extraction plant above the surviving bays.
				for row in 6:
					slab(at,3.86+row*.49,-6.87,3.61,.24,.51,"58464a").rotation.x = -.34
			else:
				street.place(self,street.WINDOWS,Vector3(at,3.42,-7.85),Vector3(.01,.017,.013),"Buildings_002",0,.07*sin(i*5))
		# Work lamps survive in patches. Broken brackets hang toward the blast.
		if i in [1,3,4,7]:
			var broken := i == 4 and index > 1
			var tilt := -.39 if broken else 0.0
			slab(at,3.24,-5.65,1.64,.19,.38,"302f3d").rotation.z = tilt
			slab(at,3.17,-5.42,1.43,.075,.09,"483536" if broken else tint,not broken).rotation.z = tilt
			if not broken and i in [3,4]:
				district.light(Vector3(at,2.96,-4.65),tint,1.7)
		if index == 1:
			# Keep two shutters clear for unloading. Loose lids lie at the burnt bay.
			if i in [2,5]:
				for dx in [-1.4,1.4]:
					street.place(self,street.CONE,Vector3(at+dx,.16,-4.96),Vector3.ONE*6,"bf7550")
				if i == 5:
					slab(at,.34,-4.98,2.3,.17,.64,"624638").rotation.z = -.19
				continue
			damage.cargo(at+.46*sin(i*2.1),i in [0,3,6])
		elif index == 2:
			for height in [1.15,1.82]:
				street.tube(self,Vector3(at,height,-5.34),.28,4,"406171",Vector3.FORWARD)
				street.tube(self,Vector3(at-1.91,height,-5.34),.34,.16,"292932",Vector3.FORWARD)
			if i in [1,4,7]:
				damage.valve(at-1.91)
		else:
			for h in 5:
				var length := 3.3 if i<3 else 1.1+absf(sin(i+h))*1.9
				var lean := .25 if i<3 else .42+.18*sin(h)
				slab(at-1.2+h*.46,length*.5,-5.45,.16,length,.28,"403443").rotation.z = lean
				if i<3 or h==1:
					slab(at-1.12+h*.46,length*.5,-5.26,.045,length-.1,.04,tint,true).rotation.z = lean
	# Scorch the same structural bays that have lost their upper floors.
	var breaches: Array = [[-11,4,10],[-12,-1,9],[-10,2,9]][index-1]
	for j in breaches.size():
		var fx: float = x+breaches[j]
		var height: float = [2.3,1.15,3.4][j] * (.68 if index==2 else 1.0)
		wreck(fx,height,index+j)
		if j != 1 or index == 3:
			fire.burn(Vector3(fx,.14,-4.71),height*1.18,height)
			district.light(Vector3(fx,1.5,-4.2),"ff5921",height)
	if index == 3:
		# The cinematic shutter sits in front of this recess.
		slab(x+14,3.7,-7.2,8,7.6,.4,"1c1924")
		for row in 12:
			slab(x+14,.23+row*.46,-6.83,6.8,.421,.24,"3b3036")
		for dx in [-2.45,2.45]:
			slab(x+14+dx,2.68,-6.42,.16,5.36,.28,"dc693a",true)
		for dx in [10.65,17.2]:
			slab(x+dx,3.85,-6,1.1,7.7,1.24,"403844")
			for j in 6:
				slab(x+dx,.34+j*1.2,-5.29,1.17,.19,.22,"655458")
		slab(x+14,6.3,-5.97,7.1,1.3,1.6,"393340")
		slab(x+14,5.87,-5.12,5.6,.09,.14,"ff813e",true)
		rubble(Vector3(x+14,7,-5.54),7.4,true)
	var gate := Node3D.new()
	var go := Node3D.new()
	add_child(gate)
	add_child(go)
	gates.append(gate)
	guide_lights.append(go)
	var edge := x-Stage.BLOCK+16
	for i in 9:
		street.trim(gate,Vector3(edge,.36,i-4),Vector3(.34,.72,.89),"453642")
		street.trim(gate,Vector3(edge,.75,i-4),Vector3(.35,.06,.8),"fa593c",true)
		street.trim(gate,Vector3(edge,.4,i-3.54),Vector3(.38,.64,.1),"e49a5a").rotation.x = .38
	# Recessed guide lights trace the open lane between the two gate posts.
	for side in [-1,1]:
		for j in 6:
			var at: float = edge-1+j*1.55
			street.trim(self,Vector3(at,.018,side*2.7),Vector3(.82,.03,.19),"282631")
			street.trim(go,Vector3(at,.041,side*2.7),Vector3(.62,.022,.09),"84ffcd",true)
		street.trim(go,Vector3(edge,.76,side*4.5),Vector3(.28,.22,.26),"84ffcd",true)

func courtyard(index: int, x: float, tint: String, fire):
	var south: float = Stage.SOUTH[index]
	var rail := south+1.1
	var deck = slab(x,-.16,(rail+5.5)*.5,36,.32,rail-5.5,"373446")
	var lower := preload("res://lower_street.gd").new()
	lower.position = Vector3(x,0,rail)
	add_child(lower)
	lower.build(index)
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://yard.gdshader")
	surface.set_shader_parameter("centre",x)
	surface.set_shader_parameter("district",index)
	deck.material_override = surface
	if index == 3:
		var pad = slab(x+3,-.16,0,30,.32,11,"373446")
		pad.material_override = surface
		for i in 18:
			slab(x-11.7,.012,-4.7+i*.55,.42,.015,.29,"b68b57").rotation.y = -.48
	# Low divider walls leave the active floor entirely clear for melee and dashes.
	for side in [-1,1]:
		var edge: float = x + side*16
		slab(edge,.22,(south+6)*.5,.46,.44,south-4,"413c4b")
		slab(edge,.46,(south+6)*.5,.21,.04,south-4,tint,true)
		street.place(self,street.BARRIER,Vector3(edge+side*.94,0,5.03),Vector3.ONE*6,"90899a",PI/2)
		for i in 3:
			street.place(self,street.PILLAR,Vector3(edge,0,5.1+i*(south-4)*.5),Vector3(4,1.6,4),"615f70")
	slab(x,.19,rail,32,.38,.49,"36323f")
	for i in 16:
		slab(x-15+i*2,.4,rail,1.45,.046,.19,tint,true)
	for side in [-1,1]:
		var fx: float = x+side*(10.7+index*.63)
		rubble(Vector3(fx,.41,rail+2.32),6.9,side<0)
		scatter(fx,rail-1,6.,index*7+side)
		if side < 0 or index == 3:
			fire.burn(Vector3(fx,.18,rail+2.45),3.7,2.65)
			district.light(Vector3(fx,1,rail+1),"ff6424",3.1)
	match index:
		1:
			# Freight hoist spans the north loading doors. Two rails end at the dock stops.
			for dx in [-8.6,8.6]:
				slab(x+dx,3.3,-5.28,.44,6.6,.64,"8f5732")
				slab(x+dx,.67,-5.16,.78,1.34,.86,"302f3d")
				slab(x+dx*.86,5.16,-5.26,.28,3.9,.34,"aa6934").rotation.z = -.68*signf(dx)
			slab(x,6.36,-5.22,20.4,.62,.88,"ba7839")
			slab(x,6.13,-4.73,20.5,.13,.12,"423645")
			for dx in [1.9,3.7]:
				slab(x+dx,5.17,-4.97,.07,1.96,.08,"201d27")
			slab(x+2.8,4.16,-4.94,2.32,.3,.41,"d99549").rotation.z = -.08
			for dx in [-9,-3,3,9]:
				street.place(self,street.BARRIER,Vector3(x+dx,.04,rail+.66),Vector3.ONE*7,"bf7550",PI/2)
				for off in [-1.62,1.62]:
					slab(x+dx+off,.51,rail+.66,.16,1.06,.21,"523b33")
					slab(x+dx+off,1.05,rail+.66,.18,.13,.22,tint,true)
		2:
			# The return pipes follow the drains back toward the cooling stacks.
			for dx in [-6,6]:
				for h in [0.26,.79]:
					street.tube(self,Vector3(x+dx,h,rail+1.24),.24,11.8,"456172",Vector3.FORWARD)
				for offset in [-5.65,-1.25,1.25,5.65]:
					for h in [.26,.79]:
						street.tube(self,Vector3(x+dx+offset,h,rail+1.24),.31,.15,"242837",Vector3.FORWARD)
				district.get_node("Ruins").plume(Vector3(x+dx,.5,rail+1.24),true)
				for off in [-1.65,1.65]:
					var drum := CylinderMesh.new()
					drum.top_radius = 1.02
					drum.bottom_radius = 1.5
					drum.height = 5.7
					var tower = slab(x+dx+off,5.1,-9,1,1,1,"344d59")
					drum.material = tower.mesh.material
					tower.mesh = drum
					slab(x+dx+off,7.85,-9,2.26,.17,2.25,"739291")
		3:
			# A breached perimeter faces the blast ring. Keep the central warning
			# paint dimmer than VRAEL's live fire-pool telegraphs.
			rubble(Vector3(x-4,.46,rail+2.24),10.1,false)
			rubble(Vector3(x+5,.24,rail+2.05),8.8,true)
			slab(x+3,.61,rail+2.71,11,.45,.5,"3e3641").rotation.z = -.11
			fire.burn(Vector3(x-5.8,.22,rail+2.7),5.2,2.9)
			fire.burn(Vector3(x+6,.08,rail+2.7),2.8,1.65)
			for side in [-1,1]:
				street.place(self,street.PILLAR,Vector3(x+side*15.96,0,10),Vector3(8,6.4,8),"615f70",0,side*.16)

func rubble(at: Vector3, width: float, flip: bool):
	var pile := Sprite3D.new()
	pile.texture = preload("res://art/breach-rubble.png")
	pile.pixel_size = width/pile.texture.get_width()
	pile.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	pile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pile.flip_h = flip
	# Much of the source is transparent sky above the silhouette.
	pile.position = at+Vector3.UP*(width*.147-.42)
	add_child(pile)

func wreck(x: float, height: float, variant: int):
	var ruins = district.get_node("Ruins")
	var size := 3.4+height*.83
	scatter(x,-4.45,size,variant)
	var sign_x := 1 if variant%2 else -1
	rubble(Vector3(x,.42,-4.88),size,sign_x<0)
	if height > 1.6:
		rubble(Vector3(x,3.68,-5.6),size+.65,sign_x>0)
		slab(x,3.42,-5.39,size,.25,.75,"493e40").rotation.z = sign_x*.115
		ruins.plume(Vector3(x,2.44,-5),false)
		for i in 4:
			slab(x+i*.35-1,4,-5.5,.055,1.2+i*.22,.06,"221e28").rotation.z = .47*sin(i+variant)
	# Slack lines between the surviving supports.
	var last := Vector3(x-size*.55,4.6,-5.02)
	for j in range(1,11):
		var f := j*.1
		var next := Vector3(x+size*1.1*(f-.5),4.6-4*f*(1-f)*(1.2+.23*variant)-.54*f,-5.02)
		var delta := next-last
		var mid := (next+last)*.5
		slab(mid.x,mid.y,mid.z,delta.length()+.02,.048,.054,"151421").rotation.z = atan2(delta.y,delta.x)
		last = next

# Keep the blast fragments in a single draw per pile and below the boots.
func scatter(x: float, z: float, width: float, variant: int):
	var rand := RandomNumberGenerator.new()
	rand.seed = 327+variant
	var shards := MultiMesh.new()
	shards.transform_format = MultiMesh.TRANSFORM_3D
	shards.use_colors = true
	var chip := BoxMesh.new()
	var stone := StandardMaterial3D.new()
	stone.vertex_color_use_as_albedo = true
	chip.material = stone
	shards.mesh = chip
	shards.instance_count = 58
	for i in shards.instance_count:
		var spread := rand.randf()
		var s := (.29-.23*spread)*rand.randf_range(.3,1.1)
		var local := Vector3(rand.randf_range(-.5,.5)*width,.025,spread*spread*3.4*signf(-z))
		var rot := Basis.from_euler(Vector3(.16,rand.randf_range(0,TAU),.28))
		shards.set_instance_transform(i,Transform3D(rot * Basis.from_scale(Vector3(s*1.7,s*.38,s)),local))
		shards.set_instance_color(i,Color(["302932","453944","594f55","867266"][i%4]))
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = shards
	batch.position = Vector3(x,0,z)
	batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)
