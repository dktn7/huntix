extends Node3D

@onready var hunter = $Dabik
@onready var camera: Camera3D = $Camera
var skyline := Sprite3D.new()
var sky_grade: MeshInstance3D
var shade := MeshInstance3D.new()
var rng := RandomNumberGenerator.new()
var asphalt := ShaderMaterial.new()
var surfaces := {}
@onready var normal_lens: float = camera.size
var breakaway: Array[Node3D] = []

## The lens the Ruin Den proved: perspective instead of orthographic, framed at the
## height the rig already asks for, so the street has depth without the follow logic
## being rewritten. Set false to go back to the orthographic camera exactly as it was.
@export var perspective := true
const LENS_FOV := 32.0
const LENS_PITCH := 24.0

func block(pos: Vector3, dims: Vector3, paint: String, luminous := false):
	var obj := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = dims
	if not surfaces.has(paint):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(paint)
		if luminous:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		surfaces[paint] = mat
	box.material = surfaces[paint]
	obj.mesh = box
	obj.position = pos
	add_child(obj)
	return obj

func _ready():
	$Stage.boss_started.connect(_frame_entrance)
	hunter.ground_contact.connect(surface_contact)
	hunter.get_node("Attack").hit_landed.connect(impact_fx)
	rng.seed = 17
	if perspective:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = LENS_FOV
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("211d2c")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("abbef3")
	env.ambient_light_energy = 0.65
	camera.environment = env
	skyline.texture = preload("res://art/city-breach-bg.webp")
	skyline.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	skyline.pixel_size = 0.020
	skyline.position = Vector3(0, -3.3, -14)
	skyline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(skyline)
	if perspective:
		_build_sky()
	var road = block(Vector3(0,-0.2,0),Vector3(11,0.4,36),"737693")
	asphalt.shader = preload("res://asphalt.gdshader")
	asphalt.set_shader_parameter("road",preload("res://art/road.jpg"))
	road.material_override = asphalt
	road.rotation.y = PI/2
	block(Vector3(0,.08,-5),Vector3(36,.16,.65),"555665")
	for i in range(-17,18):
		block(Vector3(i,.17,-4.74),Vector3(.86,.04,.1),"dfa86b" if i%2 else "262631")
	# Broken parapets with a continuous low rail.
	for i in range(4,10):
		var x := i*2.0
		var first := get_child_count()
		block(Vector3(x,0.49,-5),Vector3(1.93,0.68,0.52),"434052")
		block(Vector3(x,0.85,-5),Vector3(1.96,0.07,0.58),"797786")
		block(Vector3(x,1.06,-5),Vector3(0.08,0.5,0.08),"282836")
		if i%2 != 0:
			block(Vector3(x,0.55,-4.73),Vector3(0.64,0.07,0.04),"ff9156",true)
		if i == 7:
			for index in range(first,get_child_count()):
				breakaway.append(get_child(index))
	block(Vector3(10,1.28,-5),Vector3(6,.07,.07),"373043")
	breakaway.append(block(Vector3(14,1.28,-5),Vector3(2,.07,.07),"373043"))
	block(Vector3(16.5,1.28,-5),Vector3(3,.07,.07),"373043")
	for x in [6,11]:
		lamp(x)
	for i in range(55):
		var pos := Vector3(rng.randf_range(-17,17),0.2, rng.randf_range(18.9,19.45))
		var s := rng.randf_range(0.06,0.36)
		block(pos,Vector3(s*1.6,s,s),"33303c").rotation = Vector3(0.2,s*9,s)
	for x in [-12,-4,8,16]:
		for j in 3:
			block(Vector3(x+j*0.52,0.44,19.3),Vector3(0.48,0.54,0.48),"292936")
			block(Vector3(x+j*0.52,0.6,19.05),Vector3(0.4,0.09,0.04),"ff7744",true)
	add_child(preload("res://district.gd").new())
	add_child(preload("res://crossings.gd").new())
	contact_shadow()
	atmosphere()

func lamp(x):
	block(Vector3(x,2.52,-5.18),Vector3(0.15,5,0.16),"282532")
	block(Vector3(x,4.97,-5.18),Vector3(1.7,0.2,0.35),"252231")
	block(Vector3(x,4.86,-5.04),Vector3(1.45,0.085,0.17),"ffda98",true)
	for j in 3:
		block(Vector3(x,1.6+j*0.14,-5.09),Vector3(0.16,0.065,0.05),"ff8440",true)
	var fill := OmniLight3D.new()
	fill.position = Vector3(x,2.6,-3.0)
	fill.light_color = Color("ff8040")
	fill.light_energy = 3.5
	fill.omni_range = 7
	add_child(fill)

func contact_shadow():
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color(0.02,0,0.05,0.92),Color(0,0,0,0)])
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5,0.5)
	tex.fill_to = Vector2(1,0.5)
	var plane := PlaneMesh.new()
	plane.size = Vector2(2,1.1)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plane.material = mat
	shade.mesh = plane
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shade)

# Project both fighters onto the camera axes. World Z alone misses the
# difference between VRAEL's head and the hunter's boots at the south stairs.
func _duel_frame(boss_at: Vector3, weight: float):
	var p: Vector3 = hunter.position
	var up := camera.basis.y
	var low := minf(Vector3(p.x,0,p.z).dot(up),boss_at.dot(up))
	var high := maxf(p.dot(up)+3.25,boss_at.dot(up)+5.35)
	var aspect := get_viewport().get_visible_rect().size.aspect()
	var span := maxf((absf(p.x-boss_at.x)+6.0)/aspect,(high-low)/.73)
	var lens := maxf(normal_lens + (2.25 if $Stage.block_x > 0 else 0.0),span)
	# Expand immediately on a dash or Metro trip, ease back in on approach.
	camera.size = maxf(lens,lerpf(camera.size,lens,weight*.65 if weight < 1 else 1.0))
	var half := camera.size*aspect*.5
	var edge := maxf(0,18.0-half)
	var mid := clampf((p.x+boss_at.x)*.5,$Stage.block_x-edge,$Stage.block_x+edge)
	var x := lerpf(camera.position.x,mid,weight)
	x = clampf(x,maxf(p.x,boss_at.x)+2.2-half,minf(p.x,boss_at.x)-2.2+half)
	var center := (high+low)*.5+.035*camera.size
	var y := lerpf(camera.position.dot(up),center,weight)
	y = clampf(y,high-.37*camera.size,low+.43*camera.size)
	var framed := Vector3(x,13.92,(y-13.92*up.y)/up.z)
	if perspective:
		# A perspective duel frame is not the orthographic one moved back: the two
		# subjects have to fit at their own sizes. Work out the span they need and
		# the distance that span implies, then ease onto it.
		var low_pt := minf(p.y, boss_at.y)
		var high_pt := maxf(p.y + 3.25, boss_at.y + 5.35)
		var need := maxf((absf(p.x - boss_at.x) + 6.0) / aspect, (high_pt - low_pt) / 0.73)
		var duel_focus := Vector3((p.x + boss_at.x) * 0.5, (low_pt + high_pt) * 0.5,
			(p.z + boss_at.z) * 0.5)
		var duel_distance := need / (2.0 * tan(deg_to_rad(LENS_FOV) * 0.5))
		var place := duel_focus + Vector3(0.0, sin(deg_to_rad(LENS_PITCH)),
			cos(deg_to_rad(LENS_PITCH))) * duel_distance
		camera.position = camera.position.lerp(place, weight)
	else:
		camera.position = framed
	_sync_skyline()

func _frame_entrance(boss: Boss):
	_duel_frame(boss.position,1.0)

func arrival_view(t: float, shake: Vector3):
	$District.clear_shot()
	var aspect := get_viewport().get_visible_rect().size.aspect()
	var framing := smoothstep(.92,2.35,t)
	_duel_frame($Stage.boss_entry_point(),1.0)
	var start := Vector3($Stage.block_x+minf(12.95,17.8-7.9*aspect*.5),14.72,24.5)
	camera.position = start.lerp(camera.position,framing) + shake
	camera.size = lerpf(7.9,camera.size,framing)
	_sync_skyline()

func _process(dt):
	follow_hunter(1-exp(-6*dt))

## Where a perspective camera has to sit to frame what the orthographic rig framed:
## keep its aim, and move the distance back until that framing is the same size.
func lens_target(ortho_position: Vector3, size: float) -> Vector3:
	if not perspective:
		return ortho_position
	var fwd := Vector3(0.0, -sin(deg_to_rad(LENS_PITCH)), -cos(deg_to_rad(LENS_PITCH)))
	if absf(fwd.y) < 0.001:
		return ortho_position
	var t := (2.1 - ortho_position.y) / fwd.y
	if t <= 0.0:
		return ortho_position
	var focus := ortho_position + fwd * t
	var distance := maxf(size, 1.0) / (2.0 * tan(deg_to_rad(LENS_FOV) * 0.5))
	return focus - fwd * distance


func follow_hunter(weight: float):
	var p: Vector3 = hunter.position
	shade.position = Vector3(p.x,0.017,p.z)
	shade.scale.x = 1.0 + 0.12 * p.y
	shade.transparency = clampf(p.y*0.38,0,0.72)
	if $Stage.boss_alive():
		_duel_frame($Stage.boss.position,weight)
		return
	# Pull back gradually after the narrow approach. Retain the original Metro framing.
	var inset := absf(p.x-$Stage.block_x)
	var opening := 1.0-smoothstep(7.0,15.5,inset) if $Stage.block_x > 0 else 0.0
	camera.size = lerpf(camera.size,normal_lens+opening*2.25,weight)
	var half_width := camera.size * get_viewport().get_visible_rect().size.aspect() / 2
	var bound := maxf(0,17.8-half_width)
	var target := Vector3(clampf(p.x,-bound,3*Stage.BLOCK+bound),13.92 + p.y*0.32,27.406+p.z*0.49+maxf(0,p.z-2)*0.51)
	camera.position = camera.position.lerp(lens_target(target, camera.size),weight)
	_sync_skyline()

## A painted strip is four screens wide and one tall: it is the horizon, not the
## whole sky. This puts a graded sky behind it so the frame's upper air is colour
## rather than stretched artwork, which is what made the backdrop read as thin.
func _build_sky() -> void:
	var plane := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(520.0, 300.0)
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	grad.colors = PackedColorArray([
		Color("141220"), Color("402a2c"), Color("8a4a30")])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.width = 8
	tex.height = 256
	tex.fill = GradientTexture2D.FILL_LINEAR
	tex.fill_from = Vector2(0.5, 0.0)
	tex.fill_to = Vector2(0.5, 1.0)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture = tex
	mat.disable_receive_shadows = true
	quad.material = mat
	plane.mesh = quad
	plane.name = "SkyGrade"
	plane.position = Vector3(0, 30, -80)
	plane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plane)
	sky_grade = plane


func _sync_skyline():
	if perspective:
		# A perspective camera sizes the backdrop by distance, so the painted layer
		# is put on a plane far behind the street and scaled to fill the frame at
		# that distance. Its own slow lateral drift is what sells the parallax.
		var fwd := -camera.global_transform.basis.z
		var plane_z := -46.0
		var travel := (plane_z - camera.position.z) / minf(fwd.z, -0.001)
		var horizon := camera.position + fwd * travel
		var visible_h := 2.0 * absf(travel) * tan(deg_to_rad(LENS_FOV) * 0.5)
		var texture_h := float(maxi(skyline.texture.get_height(), 1))
		# Twice the frame's height: the strip is four screens wide, so covering more of
		# the frame vertically is what puts more of the painting on screen, and more
		# texels on screen is what stops it reading as stretched artwork.
		skyline.pixel_size = maxf(visible_h * 0.95 / texture_h, 0.001)
		skyline.position = Vector3(camera.position.x - fmod(maxf(camera.position.x, 0), 36.0) * 0.05,
			horizon.y, plane_z)
		if sky_grade != null:
			# The grade sits behind the painting and carries the air above the
			# horizon, so the strip only has to be the skyline itself.
			sky_grade.position = Vector3(camera.position.x, horizon.y + visible_h * 0.55, plane_z - 30.0)
		return
	var half_width := camera.size * get_viewport().get_visible_rect().size.aspect() / 2
	# One continuous panorama across the hunt. Reserve enough horizontal
	# bleed for the full trip, including the widest duel and ultrawide views.
	var half_texture := skyline.texture.get_width() * .5
	var travel := clampf(camera.position.x / (3.0 * Stage.BLOCK), -0.1, 1.1)
	var drift := travel * 0.32
	skyline.pixel_size = maxf(.020 * maxf(1, camera.size / normal_lens), (half_width + .5) / (half_texture * .64))
	skyline.position.x = camera.position.x - drift * half_texture * skyline.pixel_size
	# Pin the upper edge in camera space when the duel lens zooms out.
	var up := camera.basis.y
	var horizon := lerpf(.55, .68, smoothstep(0.0, Stage.BLOCK, camera.position.x))
	var rise := horizon * camera.size - skyline.texture.get_height() * skyline.pixel_size * .5
	skyline.position.y = camera.position.y + (rise - (skyline.position.z - camera.position.z) * up.z) / up.y

func atmosphere():
	# Sagging utility lines follow the broken overpass.
	for span in [[6,11]]:
		for wire in 2:
			var last := Vector3.ZERO
			for j in 17:
				var t := j / 16.0
				var sag := (1.2 + wire * 0.43) * 4 * t * (1 - t)
				var point := Vector3(lerpf(span[0],span[1],t),4.75-sag,-5.24)
				if j:
					var delta := point-last
					var cable = block((last+point)/2,Vector3(delta.length()+0.01,0.024,0.025),"201e2b")
					cable.rotation.z = atan2(delta.y,delta.x)
					cable.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				last = point
	var sparks := CPUParticles3D.new()
	sparks.amount = 165
	sparks.lifetime = 5
	sparks.preprocess = 5
	sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	sparks.emission_box_extents = Vector3(18,1.4,3.5)
	sparks.position = Vector3(0,0.2,-3)
	sparks.direction = Vector3(-0.6,1,0)
	sparks.gravity = Vector3(-0.18,0.13,0)
	sparks.initial_velocity_min = 0.45
	sparks.initial_velocity_max = 1.25
	sparks.scale_amount_min = 0.25
	sparks.scale_amount_max = 1
	sparks.use_fixed_seed = true
	sparks.seed = 13
	var ember := QuadMesh.new()
	ember.size = Vector2(0.025,0.05)
	var fire := StandardMaterial3D.new()
	fire.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fire.albedo_color = Color("ffb354")
	fire.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	ember.material = fire
	sparks.mesh = ember
	sparks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sparks)

func impact_fx(_target: Node, _damage: float, at: Vector3):
	# A short violet burst marks a landed hit until the attack art exists.
	Fx.burst(self, Elements.SHADOW, at, {
		"count": 20, "life": 0.26, "size": 0.15, "shape": Fx.DOT,
		"speed": 2.6, "radius": 0.22, "gravity": Vector3(0, -6, 0),
	})

func surface_contact(at: Vector3, strength: float):
	# Asphalt dust stays low. Landing strength comes from actual downward speed.
	var dust := CPUParticles3D.new()
	dust.amount = 6 if strength < 0.3 else 18
	dust.lifetime = 0.38
	dust.one_shot = true
	dust.explosiveness = 1.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	dust.emission_sphere_radius = 0.12 + strength * 0.2
	dust.direction = Vector3.UP
	dust.spread = 75
	dust.gravity = Vector3(0, -1.3, 0)
	dust.initial_velocity_min = 0.15
	dust.initial_velocity_max = 0.3 + strength
	dust.scale_amount_min = 0.2
	dust.scale_amount_max = 0.5 + strength
	var fade := Gradient.new()
	fade.colors = PackedColorArray([Color(0.6,0.52,0.48,0.32), Color(0.6,0.52,0.48,0)])
	dust.color_ramp = fade
	var puff := QuadMesh.new()
	puff.size = Vector2(0.18,0.12)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color.WHITE, Color(1,1,1,0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5,0.5)
	texture.fill_to = Vector2(1,0.5)
	mat.albedo_texture = texture
	mat.vertex_color_use_as_albedo = true
	puff.material = mat
	dust.mesh = puff
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dust)
	dust.position = at + Vector3.UP * 0.05
	dust.finished.connect(dust.queue_free)
	dust.restart()
