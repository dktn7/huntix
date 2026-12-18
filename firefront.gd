extends Node3D

# Flames and wreckage stay on the scenery side of the combat boundaries.
const TOWER := preload("res://art/breach/Building_3.res")
const SHOP := preload("res://art/breach/BuildingBlock_1.res")
const DEBRIS := preload("res://art/breach/debris-1.res")
var fire := ShaderMaterial.new()
var facade := StandardMaterial3D.new()
var foreground: Array[MeshInstance3D] = []
@onready var district = get_parent().get_parent()
var clock := 0.0
var lights: Array[OmniLight3D] = []

func _ready():
	name = "Firefront"
	fire.shader = preload("res://breach_fire.gdshader")
	fire.render_priority = -4
	facade.albedo_texture = preload("res://art/breach/T_Buildings_002Diffuse.webp")
	facade.emission_enabled = true
	facade.emission_texture = preload("res://art/breach/BAKE_Buildings_002Emissive.webp")
	facade.emission_energy_multiplier = .22
	facade.albedo_color = Color("b38a80")
	# Broken skyline behind the lab. Leave the Metro's doorway open.
	model(TOWER,Vector3(-10,-5,-10),.007,-.11,.06)
	model(TOWER,Vector3(2.7,-6.7,-10),.0068,.26,-.13)
	model(TOWER,Vector3(11,-4,-11),.008,-.36,.12)
	model(SHOP,Vector3(13.6,-.35,-8.6),.016,-.055,-.05)
	model(SHOP,Vector3(-16,-.45,-8.6),.013,.22,.12)
	model(DEBRIS,Vector3(3.65,-.09,-4.99),1.18,.7,0)
	model(DEBRIS,Vector3(-6.6,.13,19.18),1.35,-.9,0)
	# Separate columns along the lab windows, spilled fuel and roofline.
	for spec in [
		[-12.7,.12,-4.76,2.8,2.1],[-8.7,1.25,-5.38,1.4,2.0],
		[-2.25,2.8,-5.39,2.45,2.1],[-.48,.08,-4.94,2.2,1.85],
		[1.25,.15,-5.02,3.1,2.45],[3.5,.13,-4.67,3.7,3.6],
		[5.8,.47,-5.06,2.5,3.4],[6.3,3.26,-5.36,3.65,3.55],
		[8.2,.36,-5.1,2.7,2.25],[10.3,1.05,-5.56,2.85,3.4],
		[11.6,3.45,-6.8,3.5,3.3],[16.9,.44,-5.6,3.2,3.1],
		[-13.5,.32,19.8,3.2,2.5],[-6.8,.37,19.72,3.2,2.55],
		[5.2,.26,19.84,2.85,1.94],[12.55,.34,19.73,4.4,3.25],
		[-16.57,.2,8,2.1,3.2],[16.65,.18,7.8,2.45,3.8]
	]:
		burn(Vector3(spec[0],spec[1],spec[2]),spec[3],spec[4])
	for point in [Vector3(-.2,1.05,-4.7),Vector3(9,1.7,-4.9),Vector3(-6.6,1,19),Vector3(12,1,19),Vector3(16,1.5,8)]:
		var lamp := OmniLight3D.new()
		lamp.light_color = Color("ff631c")
		lamp.omni_range = 6.8
		lamp.position = point
		lights.append(lamp)
		add_child(lamp)

func model(mesh: Mesh, at: Vector3, factor: float, yaw: float, roll: float):
	var part := MeshInstance3D.new()
	part.mesh = mesh
	if mesh != DEBRIS:
		part.material_override = facade
	part.scale = Vector3.ONE*factor
	part.position = at
	part.rotation = Vector3(0,yaw,roll)
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(part)

func burn(base: Vector3, width: float, height: float):
	var card := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(width,height)
	quad.material = fire
	if base.z > 0:
		quad.material = fire.duplicate()
		foreground.append(card)
	card.mesh = quad
	card.position = base + Vector3.UP*height*.5
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(card)

func _process(delta):
	clock += delta
	fire.set_shader_parameter("seconds",clock)
	# Fade the southern fires as a fighter crosses behind their silhouette.
	var fighters: Array = district.stage.live_targets()
	fighters.append(district.actor)
	for card in foreground:
		var strength := 1.0
		for actor in fighters:
			var offset: Vector3 = card.position - actor.position
			if offset.z >= 0 and offset.z < 8:
				strength = minf(strength,.14+.86*smoothstep(1.2,3.1,absf(offset.x)))
		card.mesh.material.set_shader_parameter("seconds",clock)
		card.mesh.material.set_shader_parameter("strength",strength)
	for lamp in lights:
		var phase := lamp.position.x
		lamp.light_energy = 4.8 + .86*sin(clock*8.1+phase) + .4*sin(clock*14.2-phase)
