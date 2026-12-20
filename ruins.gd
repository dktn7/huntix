extends Node3D

# Visual damage only. Keep the street, Metro and combat bounds traversable.
const LAB = preload("res://art/breached-lab.png")
const RUBBLE = preload("res://art/breach-rubble.png")
var rng := RandomNumberGenerator.new()
var heat: OmniLight3D
var steam_source: CPUParticles3D
var clock := 0.0
@onready var district = get_parent()

func _ready():
	name = "Ruins"
	# Keep the fire moving during the scripted reveal, but respect player pause.
	process_mode = Node.PROCESS_MODE_PAUSABLE
	rng.seed = 401
	# The Metro opening is slightly left of centre in the facade.
	silhouette(LAB,-4.15,-5.58,27.9,7.9,.442)
	silhouette(RUBBLE,9.3,-5.36,8.3,3.3,.4)
	silhouette(RUBBLE,-12.8,-4.83,8.6,2.6,.4)
	silhouette(RUBBLE,-9.8,20.25,15.6,4.1,.4)
	silhouette(RUBBLE,10.25,20.1,15.1,3.7,.4)
	# A scorched mounting rail and two torn brackets survive the lab fire.
	district.slab(2.3,3.18,-5.35,3.76,.09,.09,"251e24").rotation.z = -.15
	for side in [-1,1]:
		district.slab(2.3+side*1.52,3.28-side*.23,-5.39,.095,.53,.16,"43383b")
	district.light(Vector3(-12,2,-4),"8dceff",2.8)
	heat = district.light(Vector3(4.7,1.35,-3.8),"ff641d",4)
	plume(Vector3(3.8,1.25,-5),false)
	plume(Vector3(6.8,1.1,-5),true)
	plume(Vector3(-9,.55,19.6),false)
	plume(Vector3(9.4,1.4,-5.1),false)
	plume(Vector3(12.5,1.2,19.9),false)
	fractures()
	fallout()
	add_child(preload("res://firefront.gd").new())

func silhouette(texture: Texture2D,x: float,z: float,w: float,h: float,baseline: float):
	var art := Sprite3D.new()
	art.texture = texture
	art.pixel_size = w/texture.get_width()
	art.scale.y = h/(art.pixel_size*texture.get_height())
	art.position = Vector3(x,h*baseline,z)
	art.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	art.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	add_child(art)

func _process(dt):
	clock += dt
	heat.light_energy = 4.1 + .46*sin(11*clock) + .28*sin(17*clock)

func plume(at: Vector3, steam: bool):
	var particles := CPUParticles3D.new()
	particles.position = at
	particles.amount = 14
	particles.lifetime = 1.45 if steam else 3.7
	particles.preprocess = particles.lifetime
	particles.direction = Vector3(-.45,1,0)
	particles.spread = 15
	particles.initial_velocity_min = .65
	particles.initial_velocity_max = 1.35
	particles.gravity = Vector3(-.24,.21,0)
	particles.scale_amount_min = .54
	particles.scale_amount_max = 1.4
	var fade := Gradient.new()
	var tint := Color("dae8ff") if steam else Color("201c29")
	fade.colors = PackedColorArray([Color(tint,0),Color(tint,0)])
	fade.add_point(.3,Color(tint,.28 if steam else .56))
	particles.color_ramp = fade
	var haze := GradientTexture2D.new()
	haze.fill = GradientTexture2D.FILL_RADIAL
	haze.fill_from = Vector2(.5,.5)
	haze.fill_to = Vector2(.5,1)
	haze.gradient = Gradient.new()
	haze.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = haze
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.render_priority = -10
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * (1.2 if steam else 2.25)
	quad.material = mat
	particles.mesh = quad
	if steam: steam_source = particles
	add_child(particles)
	if steam:
		var cycle := create_tween().set_loops()
		cycle.tween_interval(1.1)
		cycle.tween_callback(particles.set_emitting.bind(false))
		cycle.tween_interval(3.4)
		cycle.tween_callback(particles.set_emitting.bind(true))

# Bake branching cracks and their incandescent cores into one draw call.
func fractures():
	var mesh := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,mat)
	for entry in [[26,15,-.9,14],[80,12,-2,14],[97,18,-.8,22],[118,18,-2.3,23],[114,-5,2.1,19],[6,-5,2.13,20],[-16,-2,.45,16],[17,6,2.76,19],[-9,19,-1.28,17],[9,19,-2.18,13],[-1,5,3.02,11]]:
		crack(mesh,Vector2(entry[0],entry[1]),entry[2],entry[3],.13)
	mesh.surface_end()
	var marks := MeshInstance3D.new()
	marks.mesh = mesh
	marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(marks)

func crack(mesh: ImmediateMesh, p: Vector2, angle: float, steps: int, width: float):
	for i in steps:
		var dir := Vector2.from_angle(angle+rng.randf_range(-.82,.82))
		var q := p+dir*rng.randf_range(.26,.82)
		var size := width*(1.0-float(i)/steps)
		var across := dir.orthogonal()*size
		strip(mesh,p,q,across,.034,Color("201a24"))
		if width > .08 and rng.randf() < .81:
			strip(mesh,p,q,across*.35,.037,Color("ff812c"))
			strip(mesh,p,q,across*.105,.039,Color("ffdb85"))
		if width > .08 and i%3 == 1:
			crack(mesh,q,angle+(-1 if i%2 else 1),6,.053)
		p = q

func strip(mesh: ImmediateMesh, p: Vector2, q: Vector2, edge: Vector2, height: float, paint: Color):
	mesh.surface_set_color(paint)
	for v in [p-edge,p+edge,q+edge*.48,q+edge*.48,q-edge*.48,p-edge]:
		mesh.surface_add_vertex(Vector3(v.x,height,v.y))

# Soft soot patches with a mix of ash chips and split aggregate.
func fallout():
	var mesh := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.render_priority = -10
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,mat)
	for center in [Vector2(-13,-4),Vector2(-8,-3),Vector2(1,-4),Vector2(4,-3),Vector2(6,-4),Vector2(1.35,2),Vector2(-4,5.4),Vector2(12,6),Vector2(-10,8),Vector2(8,15),Vector2(-8,17),Vector2(3,18)]:
		for i in 12:
			var p: Vector2 = center + Vector2(rng.randfn(0,1.1),rng.randfn(0,.84))
			var radius := rng.randf_range(.35,1.95)
			for j in 8:
				mesh.surface_set_color(Color("100d1999"))
				mesh.surface_add_vertex(Vector3(p.x,.024,p.y))
				mesh.surface_set_color(Color("100d1900"))
				for k in [j,j+1]:
					var e := Vector2.from_angle(k*PI/4)*radius
					mesh.surface_add_vertex(Vector3(p.x+e.x,.024,p.y+e.y))
		for i in 70:
			var p: Vector2 = center + Vector2(rng.randfn(0,1.52),rng.randfn(0,1.2))
			if absf(p.x)>17.7 or p.y < -4.7 or p.y>19: continue
			var size := .016 + .23*pow(rng.randf(),4)
			var edge := Vector2.from_angle(rng.randf()*TAU)*size
			var a := Vector3(p.x-edge.x,.029,p.y-edge.y)
			var b := Vector3(p.x+edge.x,.029,p.y+edge.y)
			var c := Vector3(p.x-edge.y,.029,p.y+edge.x)
			var peak := Vector3(p.x,size*.58+.03,p.y)
			mesh.surface_set_color(Color("181521"))
			for v in [a,b,peak,a,c,peak]:
				mesh.surface_add_vertex(v)
			mesh.surface_set_color(Color("615358") if i%3 else Color("a4775f"))
			for v in [b,c,peak]:
				mesh.surface_add_vertex(v)
	mesh.surface_end()
	var dust := MeshInstance3D.new()
	dust.mesh = mesh
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust)
