extends Node3D

# The shuttle lane beyond the south parapet is scenery. Its broken span
# exposes the hot mains beneath the district's electrical supply.
const BRIDGE = preload("res://art/breach/road-bridge.res")
const PIER = preload("res://art/breach/bridge-pillar-wide.res")
@onready var street = get_parent()
@onready var district = street.district
var signals := Node3D.new()

func _ready():
	name = "Evacuation"
	add_child(signals)
	street.place(self,BRIDGE,Vector3(-11,-3.63,23.6),Vector3(8,6.6,15),"615f70",PI/2)
	street.place(self,BRIDGE,Vector3(13,-4.35,23.6),Vector3(8,6.6,14),"615f70",PI/2,.14)
	for x in [-3.9,6.35]:
		street.place(self,PIER,Vector3(x,-4.4,20.6),Vector3(9,8,10),"90899a",0,x*.025)
	district.slab(0,-2.3,24,38,.4,12,"171421")
	district.slab(0,-1.5,19.12,38,2.85,.46,"292433")
	for i in range(-17,18,2):
		street.place(self,PIER,Vector3(i,-2.48,19.53),Vector3(3,4.85,4),"615f70")
	for i in 3:
		var z := 21.4+i*.86
		for side in [-1,1]:
			var x: float = 1.2+side*4.1+i*.47
			tube(self,Vector3(x,-.74,z),.32,7.45,"815343",Vector3.FORWARD)
			tube(self,Vector3(x-side*3.47,-.74,z),.39,.24,"312936",Vector3.FORWARD)
			tube(self,Vector3(x-side*3.64,-.74,z),.34,.09,"ff7829",Vector3.FORWARD,true)
	var fire = district.get_node("Ruins/Firefront")
	fire.burn(Vector3(1.5,-.62,22.4),3.4,3.3)
	district.light(Vector3(1.7,.13,22.5),"ff5521",4.5)
	for i in 5:
		var x := 6.35+i*.97
		street.place(self,street.BARRIER,Vector3(x,-1.31+i*.14,22+i*.32),Vector3.ONE*6,"615f70",PI/2+.28,.14)
		street.trim(signals,Vector3(x,-.46+i*.14,22+i*.32),Vector3(.28,.12,.16),"ffad30",true)
	build_shuttle()

func tube(parent: Node3D, at: Vector3, radius: float, length: float, paint: String, axis: Vector3, lit := false):
	var part: MeshInstance3D = street.trim(self,at,Vector3.ONE,paint,lit)
	var cylinder := CylinderMesh.new()
	cylinder.radial_segments = 16
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = length
	cylinder.material = part.mesh.material
	part.mesh = cylinder
	part.rotate(axis,PI/2)
	if parent != self: part.reparent(parent)
	part.position = at

func build_shuttle():
	var bus := Node3D.new()
	bus.name = "Shuttle04"
	add_child(bus)
	street.trim(bus,Vector3(0,.62,0),Vector3(8.9,.77,2.42),"67312b")
	street.trim(bus,Vector3(0,1.58,0),Vector3(8.86,1.22,2.36),"141823")
	street.trim(bus,Vector3(0,2.24,0),Vector3(8.75,.19,2.4),"554957")
	street.trim(bus,Vector3(-.7,2.38,0),Vector3(3.4,.19,1.36),"453e47")
	for i in 10:
		street.trim(bus,Vector3(-2.05+i*.3,2.48,0),Vector3(.15,.035,1.1),"1f1b29")
	for x in [-3,2.9]:
		tube(bus,Vector3(x,.38,1.16),.48,.29,"12111a",Vector3.RIGHT)
		tube(bus,Vector3(x,.38,1.32),.25,.07,"68606a",Vector3.RIGHT)
	for i in 8:
		var x := -4.31+i*1.22
		street.trim(bus,Vector3(x,1.57,1.18),Vector3(.11,1.24,.1),"766467")
		if i in [0,2,3,6]:
			street.trim(bus,Vector3(x+.61,1.57,1.19),Vector3(1.09,1.03,.05),"324659")
		else:
			street.trim(bus,Vector3(x+.46,1.48,1.21),Vector3(.06,1.38,.07),"685c59").rotation.z = -.67
	street.trim(bus,Vector3(0,.97,1.23),Vector3(8.81,.12,.06),"df9e52")
	street.trim(bus,Vector3(3.03,1.91,1.25),Vector3(2.2,.51,.06),"120e19")
	# Door jammed open at the front. The destination plate still identifies the transfer.
	street.trim(bus,Vector3(2.42,1.0,1.27),Vector3(.94,1.65,.055),"151420")
	for x in [1.89,2.96]:
		street.trim(bus,Vector3(x,1.03,1.29),Vector3(.09,1.7,.09),"78717a")
	for i in 3:
		street.trim(bus,Vector3(2.42,.23+i*.13,1.31),Vector3(.9,.06,.08),"8c785b")
	var coatings := {}
	for panel in bus.get_children():
		var paint: Color = panel.mesh.material.albedo_color
		if not coatings.has(paint):
			var soot := ShaderMaterial.new()
			soot.shader = preload("res://weathered.gdshader")
			soot.set_shader_parameter("tint",paint)
			coatings[paint] = soot
		panel.material_override = coatings[paint]
	var route: Label3D = district.sign_at(Vector3(3.03,1.91,1.3),"04  /  METRO","fbb360",.28)
	route.reparent(bus)
	bus.scale.y = .84
	bus.position = Vector3(-8.3,-.29,23.85)
	bus.rotation = Vector3(.07,-.13,.028)
	district.get_node("Ruins/Firefront").burn(Vector3(-11.35,.4,24.85),3.55,3.52)
	district.light(Vector3(-11.45,1.6,24),"ff5816",4.1)

func _process(_delta):
	signals.visible = not district.used.has(1)
