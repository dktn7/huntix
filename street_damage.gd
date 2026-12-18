extends Node3D

# Scenery is never a physics obstacle. A swing uses the same direction and
# contact sphere as the hunter attack, including depth and jump height.
const CRATE = preload("res://art/breach/kenny-crate.res")
const STEAM_RADIUS := 4.2
const STEAM_DAMAGE := 24.0
@onready var street = get_parent().street
@onready var stage: Stage = get_parent().stage
@onready var attack: Attack = stage.player.get_node("Attack")
var pieces: Array[Node3D] = []
var debris := Node3D.new()
var rng := RandomNumberGenerator.new()

func _ready():
	name = "Damage"
	add_child(debris)
	rng.seed = 307
	attack.swung.connect(strike)
	stage.wave_started.connect(reset)
	stage.boss_started.connect(watch_charge)

func reset(wave: int, _count: int, _total: int):
	if wave != 1: return
	for piece in pieces: piece.show()
	for obj in debris.get_children(): obj.queue_free()

func fixture(at: Vector3, pressurized: bool) -> Node3D:
	var piece := Node3D.new()
	piece.set_meta("pressurized",pressurized)
	piece.position = at
	pieces.append(piece)
	add_child(piece)
	return piece

func cargo(x: float, stacked: bool):
	var stack := fixture(Vector3(x,1,-5.45),false)
	for i in (2 if stacked else 1):
		var box := MeshInstance3D.new()
		box.mesh = CRATE
		box.rotation = Vector3(-PI/2,.1*sin(x+i),0)
		box.scale = Vector3(141,83,102)
		box.position = Vector3(i*.12,-.85+i*1.33,0)
		stack.add_child(box)
		for j in CRATE.get_surface_count():
			var mat := ShaderMaterial.new()
			mat.shader = preload("res://weathered.gdshader")
			mat.set_shader_parameter("tint",Color("bd895c") if j==0 else Color("775443"))
			mat.set_shader_parameter("damage",.72)
			box.set_surface_override_material(j,mat)
		for dx in [-.7,.7]:
			street.trim(stack,Vector3(x+dx,.83+i*1.33,-4.88),Vector3(.08,1.33,.05),"453d3d")
		street.trim(stack,Vector3(x+.45,.97+i*1.33,-4.865),Vector3(.32,.22,.04),"d2ba94")

func valve(x: float):
	var piece := fixture(Vector3(x,1.39,-4.77),true)
	street.tube(self,Vector3(x,1.39,-5.03),.25,.55,"202028",Vector3.RIGHT)
	street.tube(piece,Vector3(0,0,.04),.12,.24,"f8c16b",Vector3.RIGHT)
	var wheel := MeshInstance3D.new()
	var ring := TorusMesh.new()
	ring.inner_radius = .37
	ring.outer_radius = .51
	ring.rings = 18
	ring.ring_segments = 6
	var red := StandardMaterial3D.new()
	red.albedo_color = Color("e2592b")
	ring.material = red
	wheel.mesh = ring
	wheel.rotation.x = PI/2
	piece.add_child(wheel)
	for j in 3:
		street.trim(piece,piece.position,Vector3(.82,.07,.1),"c74727").rotation.z = j*PI/3
	get_parent().district.get_node("Ruins").plume(Vector3(x,1.74,-4.97),true)

func strike(origin: Vector3, toward: Vector3, heavy: bool):
	if not heavy or stage.state != Stage.RUNNING: return
	var tip := origin+toward*attack.heavy_reach
	for piece in pieces:
		if not piece.visible: continue
		var steam: bool = piece.get_meta("pressurized")
		var extents := Vector3(.49,.49,.14) if steam else Vector3(.97,.85,.56)
		var offset := tip-piece.position
		if offset.distance_to(offset.clamp(-extents,extents)) > attack.hit_radius: continue
		piece.hide()
		shatter(piece.position,steam)
		if steam: vent(piece.position)
		break

func shatter(at: Vector3, metal: bool):
	var cue := AudioStreamPlayer.new()
	cue.bus = &"SFX"
	cue.stream = preload("res://audio/sfx/hit.wav")
	cue.pitch_scale = 1.4 if metal else .68
	debris.add_child(cue)
	cue.finished.connect(cue.queue_free)
	cue.play()
	for i in (8 if metal else 17):
		var span := rng.randf_range(.18,.52) if metal else rng.randf_range(.29,1.18)
		var bit: MeshInstance3D = street.trim(debris,at,Vector3(span,.085,.14),"b64a26" if metal else ["604132","92674b","423439"][i%3])
		var end := Vector3(at.x+rng.randf_range(-1.72,1.72),.09,at.z+rng.randf_range(.86,3.7))
		var time := rng.randf_range(.43,.81)
		var tween := bit.create_tween()
		tween.tween_method(fly.bind(bit,at,end,time,i*2.71),0.,1.,time)

func fly(t: float, bit: MeshInstance3D, start: Vector3, end: Vector3, duration: float, angle: float):
	bit.position = start.lerp(end,t)+Vector3.UP*10*duration*duration*t*(1-t)
	bit.rotation = Vector3(PI*t,angle*t,TAU*t)

func vent(at: Vector3):
	# A single pressure wave, with friendly fire disabled like Grid 09.
	var jet := CPUParticles3D.new()
	jet.amount = 64
	jet.lifetime = .65
	jet.one_shot = true
	jet.explosiveness = .95
	jet.direction = Vector3.BACK
	jet.spread = 58
	jet.flatness = .72
	jet.gravity = Vector3.UP*2
	jet.initial_velocity_min = 3
	jet.initial_velocity_max = 7
	jet.position = at
	var mist: CPUParticles3D = get_parent().district.get_node("Ruins").steam_source
	jet.mesh = mist.mesh
	jet.color_ramp = mist.color_ramp
	jet.scale_amount_min = .5
	jet.scale_amount_max = 1.4
	debris.add_child(jet)
	jet.finished.connect(jet.queue_free)
	jet.restart()
	for target in stage.live_targets():
		var away: Vector3 = target.position-Vector3(at.x,0,at.z)
		if away.length() <= STEAM_RADIUS and target.health.damage(STEAM_DAMAGE,stage.player,away.normalized()*6):
			get_parent().city.impact_fx(target,STEAM_DAMAGE,target.position+Vector3.UP)

func watch_charge(boss: Boss):
	boss.charge_ended.connect(scorch)

func scorch(start: Vector3, end: Vector3):
	var delta := end-start
	if delta.length() < .4: return
	var mark := MeshInstance3D.new()
	var strip := PlaneMesh.new()
	strip.size = Vector2(1.76,delta.length())
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://scorch.gdshader")
	strip.material = mat
	mark.mesh = strip
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.position = (start+end)*.5+Vector3.UP*.045
	mark.rotation.y = atan2(delta.x,delta.z)
	debris.add_child(mark)
	var tween := mark.create_tween()
	tween.tween_method(func(heat: float): mat.set_shader_parameter("heat",heat),1.,0.,.65)
	tween.tween_interval(5.)
	tween.tween_property(mark,"transparency",1.,2.)
	tween.tween_callback(mark.queue_free)
