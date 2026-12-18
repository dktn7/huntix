extends Node3D

@onready var city = get_parent()
@onready var district = city.get_node("District")
@onready var street = district.arcades
@onready var stage: Stage = city.get_node("Stage")
var gates: Array[Node3D] = []
var guide_lights: Array[Node3D] = []
const TINT := ["","ffc25c","60e5eb","ff633b"]

func _ready():
	name = "Crossings"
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
	road.mesh.material.albedo_texture = preload("res://art/road.jpg")
	road.mesh.material.uv1_scale = Vector3(1,.545 if index==3 else 3.27,1)
	courtyard(index,x,tint,fire)
	slab(x,-.15,-8,36,.3,5,"332d39")
	slab(x,.1,-5.21,36,.2,.54,"544e57")
	for j in 36:
		slab(x-17.5+j,.218,-5.16,.86,.03,.22,tint if j%2 else "1c1b28")
	for i in 9:
		var at := x-16+i*4
		if index == 3 and i >= 7: continue
		var mesh: Mesh = street.SHUTTERS if index == 1 else street.GARAGE
		street.place(self,mesh,Vector3(at,-.1,-7.25),Vector3(.01,.016,.012),"Buildings_001")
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
			for j in (2 if i in [0,3,6] else 1):
				var h := .73+j*1.34
				var load_x := at+.46*sin(i*2.1)+j*.18
				slab(load_x,h,-5.56,2.2,1.29,.93,"784132" if i%2 else "45495b")
				for side in [-1,1]:
					slab(load_x,h,-5.06,2.42,.105,.08,"b78a61").rotation.z = side*.48
				if j == 0:
					slab(load_x-.7,h+.36,-5,.4,.23,.035,"bda886")
		elif index == 2:
			for height in [1.15,1.82]:
				street.tube(self,Vector3(at,height,-5.34),.28,4,"406171",Vector3.FORWARD)
				street.tube(self,Vector3(at-1.91,height,-5.34),.34,.16,"292932",Vector3.FORWARD)
			if i in [1,4,7]:
				district.get_node("Ruins").plume(Vector3(at-1.91,1.65,-4.96),true)
		else:
			for h in 5:
				slab(at-1.2+h*.46,1.65,-5.45,.16,3.3,.28,"403443").rotation.z = .25
				slab(at-1.12+h*.46,1.65,-5.26,.045,3.2,.04,tint,true).rotation.z = .25
	for offset in [-11,3,9]:
		var fx: float = x+offset
		fire.model(fire.DEBRIS,Vector3(fx,-.09,-5.05),1.1,.7,0)
		fire.burn(Vector3(fx,.13,-4.86),3.6,3.8 if index==3 else 2.25)
		district.light(Vector3(fx,1.5,-4.2),"ff5921",3.5)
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
	var deck = slab(x,-.16,17.5,36,.32,24,"373446")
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
	var rail := south+1.1
	slab(x,.19,rail,32,.38,.49,"36323f")
	for i in 16:
		slab(x-15+i*2,.4,rail,1.45,.046,.19,tint,true)
	for side in [-1,1]:
		var fx: float = x+side*11.6
		fire.model(fire.DEBRIS,Vector3(fx,-.12,rail+1.36),1.3,.8*side,0)
		fire.burn(Vector3(fx,.18,rail+1.25),3.7,2.65)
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
			for j in 5:
				var fx := x-8+j*4
				fire.model(fire.DEBRIS,Vector3(fx,-.1,rail+1.4),1.38,j*.58,0)
				if j != 2:
					fire.burn(Vector3(fx,.1,rail+1.6),3.4,2.8)
			for side in [-1,1]:
				street.place(self,street.PILLAR,Vector3(x+side*15.96,0,10),Vector3(8,6.4,8),"615f70",0,side*.16)
