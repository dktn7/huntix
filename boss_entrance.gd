extends Control

# Play between the last wave and boss creation. Only this shot and the pause
# interface run during the reveal. Never create a second combat body.
signal finished

const CUT := 3.23
const LENGTH := 5.6
const ARRIVAL = preload("res://breach_arrival.gd")
var arrival: ARRIVAL
var camera_start: Vector3
var camera_size: float
var overlay_visible: bool
var banner_visible: bool
const RUN := preload("res://art/enemies/vrael-run.png")
const IDLE := preload("res://art/enemies/vrael-idle.png")
const STING := preload("res://audio/sfx/vrael_entrance.wav")
const ASH := Color("100f19")
const HEAT := Color("ff7838")
var elapsed := 0.0
var active := false
var previous_mode: ProcessMode
var sting := AudioStreamPlayer.new()
var light: GradientTexture2D
var world: Node
var canvas := Transform2D.IDENTITY

func _ready():
	world = get_parent().get_parent()
	sting.stream = STING
	sting.bus = &"SFX"
	add_child(sting)
	light = GradientTexture2D.new()
	light.width = 256
	light.height = 256
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = Vector2(.5,.5)
	light.fill_to = Vector2(1,.5)
	light.gradient = Gradient.new()
	light.gradient.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	light.gradient.add_point(.48,Color(1,1,1,.26))
	hide()

func begin():
	if active:
		return
	camera_start = world.camera.position
	camera_size = world.camera.size
	overlay_visible = $"../Overlay".visible
	banner_visible = $"../WaveBanner".visible
	$"../Overlay".hide()
	$"../WaveBanner".hide()
	arrival = ARRIVAL.new()
	arrival.position.x = world.get_node("Stage").block_x
	arrival.mark = world.get_node("Stage").boss_entry_point() - arrival.position
	world.add_child(arrival)
	previous_mode = world.process_mode
	world.process_mode = Node.PROCESS_MODE_DISABLED
	active = true
	elapsed = 0
	show()
	sting.play()
	queue_redraw()

func cancel():
	if is_instance_valid(arrival):
		arrival.hide()
		arrival.queue_free()
		arrival = null
		for section in world.breakaway:
			section.show()
	if active:
		world.camera.position = camera_start
		world._sync_skyline()
		restore()

func restore(reset_lens := true):
	if active:
		$"../Overlay".visible = overlay_visible
		$"../WaveBanner".visible = banner_visible
		if reset_lens: world.camera.size = camera_size
		active = false
		hide()
		sting.stop()
		world.process_mode = previous_mode

func complete():
	if active:
		arrival.settle()
		for section in world.breakaway:
			section.hide()
		world.arrival_view(LENGTH-CUT,Vector3.ZERO)
		restore(false)
		finished.emit()

func _input(event: InputEvent):
	if not active or not event.is_pressed() or event.is_echo():
		return
	if (event is InputEventKey and event.keycode in [KEY_ENTER, KEY_KP_ENTER]) or (
			event is InputEventJoypadButton and event.button_index == JOY_BUTTON_Y):
		get_viewport().set_input_as_handled()
		complete()

func _physics_process(dt):
	if active:
		elapsed += dt
		if elapsed >= CUT:
			var t := elapsed-CUT
			arrival.sample(t)
			if t >= ARRIVAL.BREAK:
				for section in world.breakaway:
					section.hide()
			world.arrival_view(t,arrival.shake(t))
		if elapsed >= LENGTH:
			complete()
		else:
			queue_redraw()

func glow(p: Vector2, extent: Vector2, color: Color):
	draw_texture_rect(light,Rect2(p-extent*.5,extent),false,color)

func slab(points: Array, color: Color):
	draw_colored_polygon(PackedVector2Array(points),color)

func facility(t: float):
	draw_rect(Rect2(-100,-100,1480,920),ASH)
	glow(Vector2(879,362),Vector2(1200,970),Color("873524"))
	draw_rect(Rect2(610,76,515,465),Color("180e18"))
	glow(Vector2(890,448),Vector2(780,800),Color("ed5424"))
	for x in [678,723,1014,1067]:
		draw_line(Vector2(x,80),Vector2(x,500),Color("3a1d22"),12)
	for y in range(113,425,28):
		draw_line(Vector2(640,y),Vector2(1080,y),Color("110b153e"),4)
	# Bent reinforced lintel and two buckled doorposts.
	for x in [568,1095]:
		draw_rect(Rect2(x,78,66,466),Color("201d27"))
		draw_rect(Rect2(x+7,79,6,462),Color("41313a"))
		draw_rect(Rect2(x+46,79,15,462),ASH)
		for y in range(110,541,88):
			draw_rect(Rect2(x-4,y,74,9),Color("392c32"))
			draw_circle(Vector2(x+31,y+4),3,ASH)
	draw_line(Vector2(634,64),Vector2(634,510),HEAT,3)
	draw_line(Vector2(1094,82),Vector2(1094,510),HEAT,3)
	slab([Vector2(0,0),Vector2(1300,0),Vector2(1300,158),Vector2(1086,118),Vector2(908,91),Vector2(602,122),Vector2(0,290)],ASH)
	for x in [653,702,1019]:
		draw_polyline(PackedVector2Array([Vector2(x,64),Vector2(x+4,146),Vector2(x-12,174),Vector2(x-4,213+x%42)]),ASH,5,true)
	draw_rect(Rect2(583,309,39,68),Color("090b10"))
	var lamp := Color("65ffb1") if fmod(t,.82)<.48 else Color("174433")
	draw_rect(Rect2(589,317,27,5),lamp)
	glow(Vector2(602,319),Vector2(68,42),Color(lamp,.38))
	for y in range(333,363,7):
		draw_line(Vector2(590,y),Vector2(613,y),Color("484451"),2)
	draw_rect(Rect2(-100,510,1480,300),Color("261b21"))
	glow(Vector2(880,525),Vector2(980,260),Color("a44226"))
	for x in range(-600,1900,130):
		draw_line(Vector2(860+(x-860)*.21,510),Vector2(x,731),Color("140f1b83"),3)
	for y in [529,568,645]:
		draw_line(Vector2(0,y),Vector2(1280,y),Color("1c141e88"),3)
	for i in 62:
		var x := fmod(i*283.7,1390.0)-40
		if x>640 and x<1080:
			continue
		var y := 530+sin(i*8.4)*40
		var h := 32+fmod(i*67.2,115.0)
		var a := Vector2(x-h*.7,y-h*.5)
		var b := Vector2(x+h*.22,y-h)
		var c := Vector2(x+h,y-10)
		slab([a,b,c,Vector2(x-h*.5,y+20)],Color("17151f"))
		draw_line(a if x>850 else c,b,Color("56323a"),3)
	draw_line(Vector2(344,494),Vector2(626,128),ASH,33)
	draw_line(Vector2(1150,385),Vector2(1320,183),ASH,62)

func sparks(t: float):
	for i in 93:
		var y := 650-fmod(t*(58+i%11*19)+i*73.72,631.0)
		var x := fmod(i*139.11,1300.0)+sin(i+3*t)*21-t*20
		var p := Vector2(x,y)
		draw_line(p,p+Vector2(2+i%4,-3-i%7),Color(1,.42+.08*(i%4),.16,.3+.3*sin(t*5+i)),1+i%2,true)

func approach(t: float):
	var p := smoothstep(.28,1.73,t)
	var foot := Vector2(937-107*p,515+117*p)
	var w := 134+411*p
	glow(foot,Vector2(w*.93,w*.16),Color("120e19"))
	draw_set_transform_matrix(canvas * Transform2D(0,Vector2(-w,w)/512,0,foot))
	var frame := int(maxf(0,t-.33)*11)%4
	var lit := .075+.63*p
	draw_texture_rect_region(RUN,Rect2(-256,-489,512,512),Rect2(frame*512,0,512,512),Color(lit,lit*.87,lit*.79))
	draw_set_transform_matrix(canvas)

func portrait(t: float):
	var p := smoothstep(1.67,3.7,t)
	var column := 0 if t<2.03 else (1 if t<2.47 else 2)
	var scale_factor := 1.64+.26*p+.32*smoothstep(3.21,3.64,t)
	var centre := Vector2(894-42*p,173+33*p)
	var offset: Vector2 = [Vector2(282,94),Vector2(276,72),Vector2(280,69)][column]
	glow(centre+Vector2(0,150),Vector2(1050,900),Color("fd6323"))
	draw_set_transform_matrix(canvas * Transform2D(0,Vector2(-scale_factor,scale_factor),0,centre))
	draw_texture_rect_region(IDLE,Rect2(-offset,Vector2(512,512)),Rect2(column*512,0,512,512))
	# Burnt crust across the brow, lit from inside. Track both sockets across
	# the three different head positions instead of locking them to screen.
	slab([Vector2(-29,-18),Vector2(-16,-25),Vector2(-4,-18),Vector2(2,-21),Vector2(17,-12),Vector2(17,5),Vector2(9,11),Vector2(1,5),Vector2(-14,13),Vector2(-23,8)],Color("1c1116e8"))
	# Fused jaw and branching fractures follow the same anchor as the eyes.
	slab([Vector2(-18,6), Vector2(-6,3), Vector2(2,11), Vector2(14,8),
		Vector2(15,24), Vector2(8,33), Vector2(-5,34), Vector2(-15,25)], Color("301b20e8"))
	slab([Vector2(-14,13),Vector2(0,18),Vector2(13,15),Vector2(7,27),
		Vector2(-3,30),Vector2(-10,24)],Color("62382f"))
	draw_polyline(PackedVector2Array([Vector2(-17,6),Vector2(-11,14),Vector2(-9,22),
		Vector2(1,25),Vector2(4,30)]),HEAT,1.2,true)
	draw_polyline(PackedVector2Array([Vector2(13,10),Vector2(6,15),Vector2(3,21),
		Vector2(-4,22)]),Color("ffad5f"),.85,true)
	for i in 36:
		var point := Vector2(sin(i*57.36)*16-4,cos(i*19.81)*13-5)
		draw_circle(point,1.1+i%3,Color("0d0a13a4"))
		if i%3==0:
			draw_line(point,point+Vector2(i%5-2,2),Color("ce5129"),.7,true)
	for branch in [[Vector2(-23,-18),Vector2(-17,-9),Vector2(-8,-6),Vector2(-7,1)],
			[Vector2(7,-17),Vector2(3,-7),Vector2(10,0)], [Vector2(-19,9),Vector2(-12,3),Vector2(-9,1)]]:
		draw_polyline(PackedVector2Array(branch),HEAT,1.35,true)
	for x in [-8,12]:
		glow(Vector2(x,0),Vector2(33,22),Color(1,.24,.015,.78+.17*sin(10*t)))
		draw_line(Vector2(x-4,-1),Vector2(x+3,0),Color("fff4ba"),3,true)
	# A scorched badge on the outer plate, never called out in the title.
	draw_set_transform_matrix(canvas * Transform2D(.38,Vector2.ONE*scale_factor,0,centre+Vector2(105,68)*scale_factor))
	slab([Vector2(-15,0),Vector2(12,0),Vector2(10,6),Vector2(6,8),Vector2(4,13),Vector2(-15,13)],Color("766046"))
	for x in range(-12,6,3):
		draw_line(Vector2(x,3),Vector2(x,9),ASH,1+x%2)
	draw_set_transform_matrix(canvas)

func _draw():
	if not active:
		return
	var t := elapsed
	var zoom := minf(size.x/1280,size.y/720)
	var origin := (size-Vector2(1280,720)*zoom)*.5
	if t >= CUT:
		var bars := 62*zoom*(1-smoothstep(4.94,LENGTH,t))
		draw_rect(Rect2(0,0,size.x,bars),ASH)
		draw_rect(Rect2(0,size.y-bars,size.x,bars),ASH)
		var burst := 1-smoothstep(0,.17,absf(t-CUT-ARRIVAL.BREAK))
		draw_rect(Rect2(Vector2.ZERO,size),Color(1,.56,.23,burst*.52))
		if bars>40:
			draw_string(ThemeDB.fallback_font,Vector2(size.x-226,size.y-21),"ENTER   /   Y     SKIP",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("f2dcc6"))
		return
	draw_rect(Rect2(Vector2.ZERO,size),Color.BLACK)
	canvas = Transform2D(0,Vector2.ONE*zoom,0,origin)
	draw_set_transform_matrix(canvas)
	facility(t)
	# Draw the character in a nested canvas transform.
	if t < 1.67:
		approach(t)
	else:
		portrait(t)
	draw_set_transform_matrix(canvas)
	glow(Vector2(140,340),Vector2(1530,1390),Color("0a0915"))
	sparks(t)
	var font := ThemeDB.fallback_font
	if t >= 1.67:
		var reveal := smoothstep(1.67,2.05,t)
		var x := 109.0-32*(1-reveal)
		draw_rect(Rect2(x,268,65*reveal,4),HEAT)
		draw_string(font,Vector2(x,312),"01    /    CITY BREACH",HORIZONTAL_ALIGNMENT_LEFT,-1,21,Color(HEAT,reveal))
		draw_string(font,Vector2(x-6,430),Boss.DISPLAY_NAME,HORIZONTAL_ALIGNMENT_LEFT,-1,124,Color(1,.93,.82,reveal))
		draw_string(font,Vector2(x,480),"F I R E    B R U I S E R",HORIZONTAL_ALIGNMENT_LEFT,-1,23,Color(1,.65,.36,reveal))
	for i in 12:
		var age := t-1.67-i*.012
		if age > 0 and age < .7:
			var pos := Vector2(881,300)+Vector2(sin(i*3.4)*870,-540+i*82)*age
			draw_line(pos,pos+Vector2(23*sin(i*3.4),i-7),Color(1,.58,.24,.85-age),3,true)
	var flash := maxf(0,1-absf(t-1.67)*10)
	draw_rect(Rect2(0,0,1280,720),Color(1,.51,.17,flash*.52))
	draw_rect(Rect2(0,0,1280,62),Color("06050b"))
	draw_rect(Rect2(0,658,1280,62),Color("06050b"))
	draw_string(font,Vector2(1034,696),"ENTER   /   Y     SKIP",HORIZONTAL_ALIGNMENT_LEFT,-1,16,Color("f2dcc6"))
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(Vector2.ZERO,size),Color(0,0,0,1-smoothstep(0,.22,t)+smoothstep(3.13,CUT,t)))
