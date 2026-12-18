extends Node3D

# This is scenery. The live boss and its hitbox only enter at the handoff.
const BREAK := 0.30
const LAND := 0.93
const STEPS := [1.36,1.79]
const GATE := Vector3(14,0,-5)
const SHEET := preload("res://art/enemies/vrael-sheet.png")
var mark := Stage.BOSS_SPAWN
var figure := AnimatedSprite3D.new()
var flash := OmniLight3D.new()
var shutter := Node3D.new()
var shock := MeshInstance3D.new()
var cracks := Node3D.new()
var pieces: Array[MeshInstance3D] = []
var velocities: Array[Vector3] = []
var origins: Array[Vector3] = []
var rng := RandomNumberGenerator.new()

func box(at: Vector3, dims: Vector3, colour: String, parent: Node3D, lit := false) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dims
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(colour)
	if lit:
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = material
	obj.mesh = mesh
	obj.position = at
	parent.add_child(obj)
	return obj

func furnace():
	# The interior recedes into smoke behind the destroyed shutter.
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color("170f1a"),Color("fc6c24")])
	gradient.add_point(.48, Color("452027"))
	gradient.add_point(.85, Color("b23d1c"))
	var fire := GradientTexture2D.new()
	fire.gradient = gradient
	fire.fill_to = Vector2(0,1)
	var wall := box(GATE+Vector3(0,2.6,-1.4),Vector3(4.4,5.6,.2),"ffffff",self,true)
	wall.mesh.material.albedo_texture = fire
	for x in [-1.8,-1.6,1.35,1.65]:
		box(GATE+Vector3(x,2.6,-1.15),Vector3(.09,5.1,.12),"241d23",self)
	for i in 9:
		var h := rng.randf_range(.25,.95)
		box(GATE+Vector3(-2+i*.47,h*.35,-.86),Vector3(.68,h,.3),"221923",self).rotation.z = h
	for i in 6:
		var side := -1 if i%2 else 1
		var girder := box(GATE+Vector3(side*(1.8+i*.35),4.7-i*.51,-.85),Vector3(.19,3,.3),"292434",self)
		girder.rotation.z = side*(.55+i*.07)

func landing_point() -> Vector3:
	# Redirect the leap when the hunter is under the normal landing area.
	# The last two planted steps cover the same distance on each route.
	if mark == Stage.BOSS_SPAWN:
		return Vector3(12.5,0,-1.82)
	return mark + (GATE-mark).normalized()*minf(1.9,GATE.distance_to(mark)*.42)

func impact_marks():
	add_child(cracks)
	cracks.position = landing_point()+Vector3.UP*.032
	for i in 13:
		var angle := TAU*i/13.0
		var p := Vector3.ZERO
		for j in 4:
			angle += rng.randf_range(-.51,.51)
			var d := Vector3(cos(angle),0,sin(angle))*rng.randf_range(.22,.61)
			var line := box(p+d*.5,Vector3(d.length()+.01,.01,.05-j*.01),"ff993d",cracks,true)
			line.rotation.y = -angle
			p += d
	var torus := TorusMesh.new()
	torus.inner_radius = .974
	torus.outer_radius = 1.0
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("ffcc78")
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	torus.material = mat
	shock.mesh = torus
	shock.position = cracks.position + Vector3.UP*.03
	shock.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shock)

func _ready():
	rng.seed = 312
	add_child(shutter)
	# A blackened service entrance in the gap between parapet sections.
	furnace()
	impact_marks()
	for side in [-1,1]:
		var post := GATE+Vector3(2.16*side,2.6,-.6)
		box(post,Vector3(.44,5.25,1.45),"302735",self)
		box(post+Vector3(-.21*side,0,.74),Vector3(.05,5.1,.04),"ff7732",self,true)
		for j in 6:
			box(post+Vector3(0,j*.86-2.16,.74),Vector3(.57,.12,.09),"4d4452",self)
		for j in 9:
			var s := rng.randf_range(.24,.76)
			var stone := box(GATE+Vector3(side*rng.randf_range(2.25,3.5),.27,-.3),Vector3(s*1.4,s,s),"3b303a",self)
			stone.rotation = Vector3(s,side*j,.4*j)
	box(GATE+Vector3(0,5.36,-.45),Vector3(5,.55,1.6),"2c2732",self).rotation.z = -.055
	box(GATE+Vector3(-2.17,1.75,.24),Vector3(.36,.6,.16),"15121e",self)
	box(GATE+Vector3(-2.17,1.9,.33),Vector3(.27,.05,.02),"62ffba",self,true)
	for j in 13:
		box(GATE+Vector3(0,j*.4+.2,0),Vector3(3.96,.38,.22),"423b46",shutter)
		box(GATE+Vector3(0,j*.4+.395,.02),Vector3(3.89,.024,.08),"ff7423",shutter,true)
	for i in 76:
		var spark := i>=35
		var s := rng.randf_range(.06,.33) if not spark else .025
		var start := GATE + Vector3(rng.randf_range(-1.65,1.65),rng.randf_range(.4,4.5),.2)
		var bit := box(start,Vector3(s*rng.randf_range(1.4,3.4),s,s*.7),"ffb146" if spark else "463b44",self,spark)
		pieces.append(bit)
		origins.append(start)
		velocities.append(Vector3(signf(start.x-GATE.x)*rng.randf_range(1,5),rng.randf_range(1,6),rng.randf_range(1,7)))
	figure.sprite_frames = SpriteSheet.build(SHEET,"res://art/enemies/vrael-sheet.json")
	figure.pixel_size = .016
	figure.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	figure.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	figure.flip_h = true
	add_child(figure)
	flash.light_color = Color("ff7025")
	flash.omni_range = 7
	add_child(flash)
	sample(0)

func sample(t: float):
	var age := maxf(0,t-BREAK)
	shutter.visible = t<BREAK
	figure.visible = not shutter.visible
	var leap := clampf(age/(LAND-BREAK),0,1)
	var foot := GATE.lerp(landing_point(),leap)
	foot.y = 3.7*leap*(1-leap)
	if t < LAND:
		SpriteSheet.pose(figure,"charge_active",mini(3,int(leap*4)))
	elif t < LAND+.14:
		SpriteSheet.pose(figure,"pool_spawn",3)
	elif t < STEPS[1]:
		# Ease into each planted foot on the two recorded impact cues.
		var first := smoothstep(LAND+.14,STEPS[0],t)
		var second := smoothstep(STEPS[0]+.06,STEPS[1],t)
		foot = foot.lerp(mark,.5*(first+second))
		foot.y = .085*sin(PI*(first+second))
		if t < LAND+.23:
			SpriteSheet.pose(figure,"recover",1)
		else:
			SpriteSheet.pose(figure,"run",mini(3,int((first+second)*2)))
	else:
		foot = mark
		SpriteSheet.face(figure,get_parent().hunter.position.x-position.x-mark.x)
		SpriteSheet.pose(figure,"idle",0)
	figure.modulate = Color(1,.76,.62) if t<LAND else Color.WHITE
	figure.position = foot + Vector3.UP*2.56
	var wave := clampf((t-LAND)/.36,0,1)
	shock.visible = wave>0 and wave<1
	shock.scale = Vector3.ONE*(.1+2.3*wave)
	shock.transparency = wave
	cracks.visible = t>=LAND and t<LAND+.64
	cracks.scale = Vector3.ONE*(.05+.95*smoothstep(0,.14,t-LAND))
	if cracks.visible:
		for line in cracks.get_children():
			line.transparency = smoothstep(.16,.64,t-LAND)
	flash.position = foot + Vector3(0,1.2,.8)
	flash.light_energy = 1.6 + 10*pulse(t,BREAK)+8*pulse(t,LAND)+3*pulse(t,STEPS[0])+3*pulse(t,STEPS[1])
	for i in pieces.size():
		var bit := pieces[i]
		var v := velocities[i]
		var start := origins[i]
		var ground: float = bit.mesh.size.y*.33
		var impact := (v.y+sqrt(v.y*v.y+48*(start.y-ground)))/24
		var flight := minf(age,impact)
		bit.visible = t>=BREAK and (i<35 or age<impact)
		bit.position = start + v*flight - Vector3.UP*12*flight*flight
		bit.rotation = Vector3(i*.5,flight*i,flight*(3+i%9))
		if age>impact:
			bit.position.y = ground
			bit.rotation.z = 0

func settle():
	sample(3)
	figure.hide()
	flash.position = GATE + Vector3(0,1,-.45)
	flash.light_energy = 2.2

func pulse(t: float, when: float) -> float:
	return exp(-10*(t-when)) if t>=when else 0.0

func shake(t: float) -> Vector3:
	var strength := .14*pulse(t,BREAK)+.2*pulse(t,LAND)+.075*(pulse(t,STEPS[0])+pulse(t,STEPS[1]))
	return Vector3(sin(81*t),cos(66*t),0)*strength
