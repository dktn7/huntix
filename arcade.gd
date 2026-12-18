extends Node3D

# One cutaway block per service bay. Anchors are at the centre of each
# mesh's footprint. The modular buildings use cm, street furniture uses m.
const WINDOWS = preload("res://art/breach/BuildingBlock_2.res")
const MEDICAL = preload("res://art/breach/BuildingBlock_18.res")
const SHUTTERS = preload("res://art/breach/BuildingBlock_19.res")
const GARAGE = preload("res://art/breach/BuildingBlock_24.res")
const DISH = preload("res://art/breach/SateliteDish.res")
const Contact = preload("res://street_contact.gd")
const PILLAR = preload("res://art/breach/bridge-pillar.res")
const LAMP = preload("res://art/breach/light-curved.res")
const CONE = preload("res://art/breach/construction-cone.res")
const BARRIER = preload("res://art/breach/construction-barrier.res")
const MARKER = preload("res://art/breach/construction-light.res")
const PAVING = preload("res://art/breach/Sidewalk_Chunk_2.res")
const TILE = preload("res://art/breach/Sidewalk_Tile_1.res")

var materials := {}
var fronts := {}
var district
var indicators := {}
var headers := {}
var supply := {}
var clock := 0.0

func _ready():
	district = get_parent()
	# Load each texture atlas once for the whole street.
	for key in ["Buildings_001","Buildings_002","Props","Roads"]:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://weathered.gdshader")
		mat.set_shader_parameter("paint",load("res://art/breach/T_"+key+"Diffuse.webp"))
		mat.set_shader_parameter("lamps",load("res://art/breach/BAKE_"+key+"Emissive.webp"))
		mat.set_shader_parameter("tint",Color("a9abb9") if key!="Props" else Color("d7bda8"))
		mat.set_shader_parameter("damage",.48 if key=="Roads" else 1.0)
		materials[key] = mat
	for color in ["615f70","bf7550","90899a"]:
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = preload("res://art/breach/colormap.png")
		paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		paint.albedo_color = Color(color)
		materials[color] = paint
	for side in [-1,1]:
		build(side)
		perimeter(side)
	# The central path leads from the pedestrian crossing to Metro 04.
	metro_stairs()
	for i in 5:
		place(self,PAVING,Vector3(0,-.21,6.65+i*2.03),Vector3(.0186,.011,.0101),"Roads")

func place(parent: Node3D, mesh: Mesh, at: Vector3, scale_by: Vector3, paint: String, yaw := 0.0, roll := 0.0) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = materials[paint]
	part.scale = scale_by
	part.rotation = Vector3(0,yaw,roll)
	part.position = at
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(part)
	return part

func trim(parent: Node3D, at: Vector3, dims: Vector3, color: String, lit := false) -> MeshInstance3D:
	var obj: MeshInstance3D = district.slab(at.x,at.y,at.z,dims.x,dims.y,dims.z,color,lit)
	obj.reparent(parent)
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return obj

func build(side: int):
	var west := side < 0
	var block := Node3D.new()
	block.name = "Emergency" if west else "Substation"
	add_child(block)
	fronts[side] = block
	var x := side*12.65
	var tint: String = district.MINT if west else district.GOLD
	# A 4.5-wide through passage. Keep the pier bases when the roof cuts away.
	for i in [-1,1]:
		var bx: float = x+i*3.08
		place(block,MEDICAL if west else SHUTTERS,Vector3(bx,0,6.15),Vector3(.0041,.015,.011),"Buildings_001")
		Contact.solid(self,Vector3(bx,1.81,6.15),Vector3(1.66,3.62,2.6))
		trim(self,Vector3(bx,.16,6.15),Vector3(1.66,.32,2.6),"353344")
		trim(self,Vector3(bx,.33,6.15),Vector3(1.66,.035,2.6),"76717a")
		trim(block,Vector3(x+i*2.36,1.87,7.42),Vector3(.22,3.48,.24),"262632")
		trim(block,Vector3(x+i*2.36,2.98,7.55),Vector3(.06,.78,.04),tint,true)
		trim(self,Vector3(x+i*2.08,.024,6.15),Vector3(.055,.014,3.4),"99886f")
	trim(block,Vector3(x,3.75,6.28),Vector3(8.3,.26,3.25),"282530")
	trim(block,Vector3(x,4.12,7.67),Vector3(8.14,.71,.52),"181725")
	trim(block,Vector3(x,3.77,7.97),Vector3(4.5,.045,.085),tint,true)
	supply[side] = []
	if west:
		var text: Label3D = district.sign_at(Vector3(x,4.12,7.97),"CLINIC",tint,.39)
		text.reparent(block)
		headers[side] = text
		for i in 3:
			var bar := trim(block,Vector3(x+(3.44-i*.22)*side,4.12,7.98),Vector3(.1,.25,.04),tint,true)
			bar.material_override = bar.mesh.material.duplicate()
			supply[side].append(bar)
		place(block,WINDOWS,Vector3(x-.35,4.28,6),Vector3(.012,.009,.012),"Buildings_002",.02,-.065)
	else:
		place(block,GARAGE,Vector3(x+.8,4.02,6),Vector3(.015,.011,.013),"Buildings_001",-.08,.035)
		place(block,DISH,Vector3(10.4,5.29,6.25),Vector3.ONE*.024,"Props",-.6,-.25)
		for i in 3:
			trim(block,Vector3(14.5+i*.34,5.32,6.88),Vector3(.22,2.85-i*.34,.19),"44404b").rotation.z = -.18
	# Crumbling upper ledge. Keep soot and steel on the same cutaway.
	var wreck := Sprite3D.new()
	wreck.texture = preload("res://art/breach-rubble.png")
	wreck.pixel_size = .0037
	wreck.flip_h = west
	wreck.position = Vector3(x,5.54,7.56)
	wreck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	block.add_child(wreck)
	# Torn conduit stays on the outer pier, clear of the opening.
	for wire in 2:
		var origin := Vector3(x+side*(3.55-.27*wire),3.75,7.68)
		var end := origin+Vector3(-side*.48,-1.15-.52*wire,.07)
		var cable := trim(block,(origin+end)*.5,Vector3(.045,origin.distance_to(end),.045),"171321")
		cable.rotation.z = atan2(origin.x-end.x,end.y-origin.y)
	var lamp: OmniLight3D = district.light(Vector3(x,2.9,8.6),tint,2.7)
	lamp.reparent(block)
	indicators[side] = lamp

func perimeter(side: int):
	# Ground detail always stays in place when upper geometry cuts away.
	for i in 2:
		place(self,TILE,Vector3(side*(10.98+i*3.95),-.177,9.31),Vector3(.00985,.0098,.009),"Roads")
	place(self,LAMP,Vector3(side*16.94,0,-4.85),Vector3.ONE*7,"615f70",side*PI*.5,side*.11)
	place(self,BARRIER,Vector3(side*5,.09,19.16),Vector3.ONE*7,"90899a",PI*.5,side*.09)
	place(self,MARKER,Vector3(side*3.35,.1,19.12),Vector3.ONE*5.6,"bf7550",PI*.5)
	place(self,CONE,Vector3(side*7,.04,18.94),Vector3.ONE*7,"bf7550")
	place(self,CONE,Vector3(side*7.78,.12,19.2),Vector3.ONE*6,"bf7550",0,side*1.24)
	place(self,BARRIER,Vector3(side*7.8,.07,-4.86),Vector3.ONE*6,"615f70",PI*.43)
	place(self,CONE,Vector3(side*6.5,.06,-4.74),Vector3.ONE*6,"bf7550")

func metro_stairs():
	# The staircase is a transit trigger. Keep its threshold at deck height.
	for side in [-1,1]:
		var x: float = side*1.99
		place(self,PILLAR,Vector3(x,.02,16.13),Vector3(3.9,3.3,3.9),"615f70")
		trim(self,Vector3(x,1.69,16.13),Vector3(.41,.13,.41),"83c8ff",true)
		trim(self,Vector3(x,1.98,16.14),Vector3(.66,.58,.34),"112035")
		district.sign_at(Vector3(x,1.98,16.35),"M","90d9ff",.44)
		for i in 4:
			trim(self,Vector3(x,.98,16.5+i*.68),Vector3(.055,.54,.055),"878395")
		trim(self,Vector3(x,1.26,17.45),Vector3(.08,.085,2.85),"b6b4cc")
		for i in 5:
			trim(self,Vector3(side*(2.75+i*.56),.024,15.9),Vector3(.31,.012,.29),"b78745")
	# Recessed drainage covers and tactile warning strips at each end.
	for z in [5.75,15.58]:
		trim(self,Vector3(0,.024,z),Vector3(3.76,.012,.19),"2e2938")
		for i in 13:
			trim(self,Vector3(-1.68+.28*i,.032,z),Vector3(.17,.008,.135),"e1a155")

func update_cutaways(fighters: Array):
	# Clear immediately before a fighter reaches the wall. Reappear only
	# after the fighter has moved clear of the whole doorway.
	for side in [-1,1]:
		var margin := .7 if not fronts[side].visible else 0.0
		var clear := true
		for fighter in fighters:
			if fighter.position.x*side > 6.9-margin and fighter.position.z < 8.25+margin:
				clear = false
				break
		fronts[side].visible = clear

func _process(dt):
	clock += dt
	for side in [-1,1]:
		var spent: bool = district.used.has(side)
		var dip := .28 if fmod(clock+side+2,5.7)<.12 else 1.0
		indicators[side].light_energy = (.35 if spent else 2.7)*dip
		var tint := Color(district.MINT if side < 0 else district.GOLD)
		if not headers.has(side): continue
		headers[side].modulate = Color("9a9298") if spent else tint
		for bar in supply[side]:
			bar.material_override.albedo_color = Color("3a3540") if spent else tint

func tube(parent: Node3D, at: Vector3, radius: float, length: float, paint: String, axis: Vector3, lit := false):
	var part: MeshInstance3D = trim(self,at,Vector3.ONE,paint,lit)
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
