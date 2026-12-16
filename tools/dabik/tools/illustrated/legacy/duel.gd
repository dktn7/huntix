extends "res://legacy/preview.gd"

var gear := preload("res://legacy/equipment.gd").new()
var mana := 120.0
var surge := 0
var decoy := 0
var decoy_pos := Vector3.ZERO
var primed := false
var bleed_ticks := 0
var guard := preload("res://legacy/guard.gd").new()
const HUD = preload("res://legacy/duel_hud.gd")
const REACH := 2.05
const LANE := 0.78
var rival: Sprite3D
var hp := 100
var enemy_hp := 100
var stun := 0
var windup := 0
var recovery := 0
var wait_before_start := 32
var freeze := 0
var combo := 0
var flash := 0
var impact := Vector3.ZERO
var push := 0.0
var pending := ""
var buffer := 0
var segment := 0
var grace := 0
var ending := 0
var locked := 1
var stride := 0.0
var sounds := []
var player := AudioStreamPlayer.new()

func _ready():
	super._ready()
	banner.hide()
	rival = sprite.duplicate()
	rival.material_override = sprite.material_override.duplicate()
	add_sibling.call_deferred(rival)
	rival.position = Vector3(2.9,0,0)
	rival.flip_h = true
	rival.offset.y = 196
	rival.frame = 0
	sheet(rival, POLISHED.get_frame_texture("hurt",0).atlas,8,9)
	rival.frame = 0
	var hud := HUD.new()
	hud.actor = self
	get_node("../HUD").add_child.call_deferred(hud)
	add_child(player)
	player.max_polyphony = 4
	for k in 3:
		sounds.append(sound(k))

func sound(k):
	var audio := AudioStreamWAV.new()
	audio.format = AudioStreamWAV.FORMAT_16_BITS
	audio.mix_rate = 22050
	var data := PackedByteArray()
	data.resize(9600)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var noise := 0.0
	for i in 4800:
		var t := i / 22050.0
		noise = lerpf(noise,rng.randf_range(-1,1),0.3)
		var value := noise * 0.42 * sin(PI*i/4800.0)
		if k:
			var freq := 84.0 if k==2 else 138.0
			value = (0.55*sin(TAU*freq*t/(1+4*t)) + noise*exp(-60*t))*exp(-17*t)
		data.encode_s16(i*2,clampi(int(value*24000),-32767,32767))
	audio.data = data
	return audio

func cue(k):
	if DisplayServer.get_name()=="headless": return
	player.stream = sounds[k]
	player.play()

func sheet(s, tex, cols, rows):
	if s.texture != tex:
		s.frame = 0
		s.texture = tex
		s.hframes = cols
		s.vframes = rows
		s.material_override.set_shader_parameter("sheet",tex)

func _input(e):
	if not (e is InputEventKey or e is InputEventJoypadButton) or not e.is_pressed() or e.is_echo():
		return
	using_pad = e is InputEventJoypadButton
	var code = e.button_index if using_pad else e.keycode
	if code == (JOY_BUTTON_START if using_pad else KEY_R):
		get_tree().reload_current_scene.call_deferred()
		return
	if ending or clip=="hurt":
		return
	if code == (JOY_BUTTON_X if using_pad else KEY_J):
		pending = "attack_chain"
	elif code == (JOY_BUTTON_Y if using_pad else KEY_K):
		pending = "attack_heavy"
	else:
		return
	buffer = 16

func start_attack(next: String):
	pending = ""
	segment = 0
	grace = 0
	locked = -1 if rival.position.x < position.x else 1
	guard.side = locked
	sprite.flip_h = locked < 0
	direction = Vector3.RIGHT*locked
	heading = Vector2.RIGHT*locked
	depth = false
	facing = Facing.SIDE
	turn_time = 0
	yaw = 0
	play(next)
	cue(0)

func strike(damage: int, strong: bool):
	var delta := rival.position-position
	if delta.x*locked < 0 or absf(delta.x)>REACH or absf(delta.z)>LANE:
		combo = 0
		return
	connect_hit(damage,strong)

func connect_hit(damage:int,strong:bool,physical:=true):
	if physical:
		surge = mini(100,surge+20)
		if damage!=gear.current.hits[3]: mana = minf(120,mana+gear.current.mana)
		if primed:
			primed = false
			bleed_ticks = 90
	rival.flip_h = locked>0
	enemy_hp = maxi(0,enemy_hp-damage)
	combo += 1
	windup = 0
	stun = 24 if strong else 17
	push = locked*(0.14 if strong else 0.035)
	freeze = 5 if strong else 2
	impact = rival.position + Vector3(-locked*0.33,1.34,0)
	flash = 11
	cue(2 if strong else 1)
	if not enemy_hp:
		ending = 1

func advance_attack():
	# A late press can still link during the first few recovery ticks.
	if grace>0:
		grace -= 1
		if pending=="attack_heavy":
			start_attack(pending)
			return
		if pending=="attack_chain":
			grace = 0
			pending = ""
			segment += 1
			clip = "attack_chain"
			index = 4 if segment==1 else 6
			elapsed = 0
			draw_cel()
			cue(0)
			return
	if clip == "attack_chain":
		# Branch at the end of each contact hold. A single tap recovers.
		for stage in 2:
			var gate := [3,5][stage] as int
			if segment!=stage or index!=gate or elapsed+1<library.get_frame_duration(clip,index):
				continue
			if pending=="attack_heavy":
				start_attack(pending)
				return
			if pending=="":
				grace = 6 if stage==0 else 8
				if stage==0:
					play("attack_light")
					index = 5
				else:
					index = 12
				elapsed = 0
				draw_cel()
				return
			pending = ""
			segment += 1
			cue(0)
	if clip.begins_with("attack_") and absf(rival.position.x-position.x)>1.45:
		if (clip=="attack_chain" and index in [1,2,4,8,9]) or (clip=="attack_heavy" and index in [6,7,8]):
			position.x = clampf(position.x+locked*0.055,-LIMIT.x,LIMIT.x)
	super._physics_process(1.0/60)
	if elapsed!=0:
		return
	if clip=="attack_chain":
		match index:
			3: strike(gear.current.hits[0],false)
			5: strike(gear.current.hits[1],false)
			10: strike(gear.current.hits[2],true)
	elif clip=="attack_heavy" and index==9:
		strike(gear.current.hits[3],true)

func opponent():
	var target := decoy_pos if decoy else position
	var diff := target-rival.position
	var near := absf(diff.x)<=1.65 and absf(diff.z)<0.48
	var cel := 0
	var run := false
	if not enemy_hp:
		rival.position.x = clampf(rival.position.x+push,-LIMIT.x,LIMIT.x)
		push *= 0.81
		cel = mini(45,30+int(ending/2.3))
		if ending>40: cel = 46
	elif wait_before_start>0 and stun==0:
		wait_before_start -= 1
	elif stun>0:
		rival.position.x = clampf(rival.position.x+push,-LIMIT.x,LIMIT.x)
		push *= 0.81
		cel = 22+mini(7,int((17-mini(17,stun))/2.2))
		stun -= 1
	elif windup:
		windup -= 1
		cel = 9 if windup>10 else 15
		if windup==0:
			recovery = 48
			if not decoy and is_on_floor() and absf(diff.x)<=REACH and absf(diff.z)<=LANE and blink_time<=0 and (diff.x<0)==rival.flip_h:
				hp = maxi(0,hp-20)
				pending = ""
				combo = 0
				freeze = 4
				impact = position+Vector3.UP*1.35
				flash = 11
				cue(2)
				play("hurt" if hp else "dead")
				if not hp: ending = 1
	elif recovery>0:
		recovery -= 1
		if recovery>=40: cel = 17 if recovery>=44 else 18
		elif recovery>=32: cel = 19
	elif hp:
		combo = 0
		rival.flip_h = diff.x<0
		if near:
			windup = 36
			cue(0)
		else:
			var dest := target
			dest.y = 0
			dest.x += 1.5 if diff.x<0 else -1.5
			rival.position = rival.position.move_toward(dest,0.064)
			stride += 0.19
			run = true
	if run:
		sheet(rival,SIDE_SHEET,6,5)
		rival.offset.y = 182
		rival.frame = STRIDE[int(stride)%8]
	else:
		sheet(rival,POLISHED.get_frame_texture("hurt",0).atlas,8,9)
		rival.offset.y = 196
		rival.frame = cel
	rival.pixel_size = (0.00725 if run else 0.0078)*(1-0.07*smoothstep(0,LIMIT.y,-rival.position.z))
	rival.modulate = Color("ff674c") if windup else Color("bc8dff")

func guard_pose(frame: int):
	sheet(sprite,gear.current.guard,4,3)
	sprite.frame = frame
	sprite.offset.y = 196
	sprite.pixel_size = 0.0078*lane_scale()
	sprite.flip_h = guard.side<0
	sprite.material_override.set_shader_parameter("yaw",0.0)
	sprite.material_override.set_shader_parameter("squash",1.0)

func animate(pace: float):
	if guard.remaining and is_on_floor() and blink_time<=0 and landing_time<=0 and pace<=0.2:
		# A neutral Blink follows the direction Dabik is actually facing.
		direction = Vector3.RIGHT*guard.side
		heading = Vector2.RIGHT*guard.side
		facing = Facing.SIDE
		depth = false
		yaw = 0
		turn_time = 0
		guard_pose(guard.pose())
	else:
		sprite.offset.y = 182
		super.animate(pace)

func draw_cel():
	# Keep the recovery clock intact, skipping the old upright end poses.
	if guard.remaining and clip.begins_with("attack_") and index>=library.get_frame_count(clip)-2:
		guard_pose(9 if index==library.get_frame_count(clip)-2 else guard.pose())
		return
	super.draw_cel()

func _physics_process(dt: float):
	if freeze>0:
		freeze -= 1
		return
	flash = maxi(0,flash-1)
	guard.update(rival.position-position,enemy_hp>0 and hp>0,clip.begins_with("attack_"))
	if ending:
		ending += 1
		if not enemy_hp: opponent()
		if clip:
			super._physics_process(dt)
		elif hp:
			idle_time = fmod(idle_time+dt,6.4)
			animate(0)
		return
	if buffer>0:
		buffer -= 1
	else:
		pending = ""
	if clip.begins_with("attack_") and Input.is_action_just_pressed("blink") and cooldown<=0:
		pending = ""
		play("")
	if not clip and pending and blink_time<=0 and is_on_floor():
		start_attack(pending)
	elif clip.begins_with("attack_"):
		advance_attack()
	else:
		super._physics_process(dt)
	opponent()
