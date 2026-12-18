extends Node3D

@onready var city = get_parent()
@onready var district = city.get_node("District")
@onready var street = district.arcades
@onready var stage: Stage = city.get_node("Stage")
var gates: Array[Node3D] = []
var arrows: Array[Node3D] = []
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
		arrows[i].visible = open

func slab(x,y,z,w,h,d,color,lit := false):
	return district.slab(x,y,z,w,h,d,color,lit)

func build(index: int):
	var x := Stage.BLOCK * index
	var tint: String = TINT[index]
	var fire = district.get_node("Ruins/Firefront")
	var road = slab(x,-.2,0,11,.4,36,"777583")
	road.rotation.y = PI/2
	road.mesh.material.albedo_texture = preload("res://art/road.jpg")
	road.mesh.material.uv1_scale = Vector3(1,3.27,1)
	slab(x,-.35,12,36,.48,13,"292737")
	slab(x,-.15,-8,36,.3,5,"332d39")
	for side in [-1,1]:
		slab(x,.1,side*5.21,36,.2,.54,"544e57")
		for j in 36:
			slab(x-17.5+j,.218,side*5.16,.86,.03,.22,tint if j%2 else "1c1b28")
	for i in 9:
		var at := x-16+i*4
		if index == 3 and i >= 7: continue
		var mesh: Mesh = street.SHUTTERS if index == 1 else street.GARAGE
		street.place(self,mesh,Vector3(at,-.1,-7.25),Vector3(.01,.016,.012),"Buildings_001")
		street.place(self,street.WINDOWS,Vector3(at,3.42,-7.85),Vector3(.01,.017,.013),"Buildings_002",0,.07*sin(i*5))
		slab(at,3.24,-5.72,3.86,.09,.1,tint,true)
		if i%3 == 1:
			street.place(self,street.BARRIER,Vector3(at,.2,5.32),Vector3.ONE*6,"90899a",PI/2)
		if index == 1:
			# Stacked freight with diagonal braces. One stack has slid into the fire.
			for j in (2 if i%3 == 0 else 1):
				var h := .73+j*1.34
				slab(at,h,-5.56,2.2,1.29,.93,"784132" if i%2 else "45495b").rotation.z = .13*j
				slab(at,h,-5.06,2.42,.105,.08,"b78a61").rotation.z = .48
				slab(at,h,-5.06,2.42,.105,.08,"b78a61").rotation.z = -.48
		elif index == 2:
			for height in [1.15,1.82]:
				street.tube(self,Vector3(at,height,-5.34),.28,4,"406171",Vector3.FORWARD)
			if i%2 == 0: district.get_node("Ruins").plume(Vector3(at,.4,-4.9),true)
		else:
			for h in 5:
				slab(at-1.2+h*.46,1.65,-5.45,.16,3.3,.28,"403443").rotation.z = .25
				slab(at-1.12+h*.46,1.65,-5.26,.045,3.2,.04,tint,true).rotation.z = .25
	for offset in [-11,3,9]:
		var fx: float = x+offset
		fire.model(fire.DEBRIS,Vector3(fx,-.09,-5.05),1.1,.7,0)
		fire.burn(Vector3(fx,.13,-4.86),3.6,3.8 if index==3 else 2.25)
		district.light(Vector3(fx,1.5,-4.2),"ff5921",3.5)
	for i in 6:
		var at := x-15+i*6
		street.place(self,street.PILLAR,Vector3(at,-.35,6.5),Vector3(6,3,6),"615f70")
		slab(at,.78,6.51,5.87,.08,.08,"6a6572")
		slab(at,.54,6.51,5.87,.05,.05,"413744")
		if i%2:
			fire.model(fire.DEBRIS,Vector3(at,-.1,7.65),1.2,.2,0)
			fire.burn(Vector3(at,.1,7.9),3.8,2.3)
	slab(x-5,3.44,-5.2,8.4,.95,.28,"171521")
	district.sign_at(Vector3(x-5,3.48,-5),"%02d   /   %s" % [index+1,Stage.DISTRICTS[index]],tint,.48)
	district.light(Vector3(x-5,2.7,-3.7),tint,2.5)
	var gate := Node3D.new()
	var go := Node3D.new()
	add_child(gate)
	add_child(go)
	gates.append(gate)
	arrows.append(go)
	var edge := x-Stage.BLOCK+16
	for i in 9:
		street.trim(gate,Vector3(edge,.36,i-4),Vector3(.34,.72,.89),"453642")
		street.trim(gate,Vector3(edge,.75,i-4),Vector3(.35,.06,.8),"fa593c",true)
		street.trim(gate,Vector3(edge,.4,i-3.54),Vector3(.38,.64,.1),"e49a5a").rotation.x = .38
	for j in 4:
		for side in [-1,1]:
			street.trim(go,Vector3(edge-1+j*2.55,.026,side*.63),Vector3(.23,.04,1.65),"84ffcd",true).rotation.y = -side*.64
