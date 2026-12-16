extends "res://legacy/duel.gd"

const ART = preload("res://legacy/skills.png")
const COST = {"step":15,"clone":40,"domain":0,"swap":0}
const COOLDOWN = {"step":150,"clone":360,"domain":0,"swap":40}
const LENGTH = {"step":26,"clone":30,"domain":240,"swap":24,"land":14}
var clocks := {"step":0,"clone":0,"domain":0,"swap":0}
var action := ""
var age := 0
var air := false
var follow := ""
const LINK_TICKS := 9
var echo_sprite: Sprite3D
var warning := ""
var warn_ticks := 0

func _ready():
	super._ready()
	echo_sprite = sprite.duplicate()
	var ghost := ShaderMaterial.new()
	ghost.shader = ECHO
	ghost.set_shader_parameter("opacity",0.68)
	echo_sprite.material_override = ghost
	echo_sprite.modulate = Color("9befff")
	echo_sprite.visible = false
	echo_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_sibling.call_deferred(echo_sprite)

func alert(message):
	warning = message
	warn_ticks = 48

func _input(e):
	if not (e is InputEventKey or e is InputEventJoypadButton) or not e.is_pressed() or e.is_echo():
		return
	using_pad = e is InputEventJoypadButton
	var code = e.button_index if using_pad else e.keycode
	if code==(JOY_BUTTON_START if using_pad else KEY_R):
		super._input(e)
		return
	if ending or air: return
	if action:
		# Only accept a follow-up during recovery. Interruption discards it.
		if age>=LENGTH[action]-LINK_TICKS:
			if code==(JOY_BUTTON_X if using_pad else KEY_J): follow = "attack_chain"
			if code==(JOY_BUTTON_Y if using_pad else KEY_K): follow = "attack_heavy"
		return
	var keys := [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_RIGHT_STICK,JOY_BUTTON_LEFT_STICK] if using_pad else [KEY_Q,KEY_E,KEY_F,KEY_TAB]
	var which := keys.find(code)
	if which>=0:
		if not clip and blink_time<=0 and is_on_floor():
			begin(["step","clone","domain","swap"][which])
		return
	if code==(JOY_BUTTON_X if using_pad else KEY_J) and not is_on_floor() and not clip:
		air = true
		age = 0
		pending = ""
		cue(0)
		return
	super._input(e)

func begin(name_key: String):
	if clocks[name_key]>0:
		alert("Recharging")
		return
	if name_key=="domain" and surge<100:
		alert("Build Surge")
		return
	if mana<COST[name_key]:
		alert("Low mana")
		return
	if name_key=="step" and position.distance_to(rival.position)>6:
		alert("Out of range")
		return
	mana -= COST[name_key]
	clocks[name_key] = COOLDOWN[name_key]
	if name_key=="domain":
		surge = 0
		windup = 0
		rival.modulate = Color("80ccff")
	age = 0
	action = name_key
	pending = ""
	velocity = Vector3.ZERO
	locked = -1 if rival.position.x<position.x else 1
	guard.side = locked
	cue(0)

func pose(n:int):
	sheet(sprite,ART,8,6)
	sprite.offset.y = 196
	sprite.frame = n
	sprite.flip_h = locked<0
	sprite.pixel_size = 0.0078*lane_scale()
	sprite.material_override.set_shader_parameter("yaw",0.0)
	sprite.material_override.set_shader_parameter("squash",1.0)

func opponent():
	# During a plunge, resolve landing contact before advancing the rival.
	if air and is_on_floor(): return
	super.opponent()

func airborne_attack(dt):
	age += 1
	# Let a simultaneous jump + light rise before tucking. Continuous
	# acceleration preserves the real landing tick across jump heights.
	if age>=6:
		velocity.y = minf(velocity.y, maxf(-12.0, 4.5-1.9*(age-6)))
	super._physics_process(dt)
	if clip or ending:
		air = false
		return
	locked = -1 if rival.position.x<position.x else 1
	if not is_on_floor():
		if age<=4: pose(0)
		elif age<=7: pose(1)
		elif velocity.y> -5.0: pose(2)
		elif position.y>0.64: pose(3)
		else: pose(4)
		return
	air = false
	age = 0
	action = "land"
	landing_time = 0
	velocity = Vector3.ZERO
	pose(5)
	# One radial test on actual floor contact, even for a very late press.
	# Include the echo’s foot radius where the two circles overlap.
	if Vector2(position.x-rival.position.x,position.z-rival.position.z).length()<=1.5+0.24:
		connect_hit(gear.current.hits[0],true)
	else: combo = 0
	opponent()

func cast():
	match action:
		"land": pose(5+mini(2,int(age/5)))
		"step":
			if age==14:
				leave_echo()
				var destination := rival.position+Vector3.RIGHT*locked*1.35
				if absf(destination.x)>LIMIT.x: destination.x -= 2.7*locked
				position = destination
				locked = -1 if rival.position.x<position.x else 1
				guard.side = locked
				primed = true
			pose(8+mini(7,int(age/3)))
		"clone":
			pose([23,21,16,17,18,19,22,23][mini(7,int(age/4))])
			if age==14:
				decoy_pos = position+Vector3.RIGHT*locked*0.95
				decoy_pos.x = clampf(decoy_pos.x,-LIMIT.x,LIMIT.x)
				decoy = 180
				echo_sprite.position = decoy_pos
				echo_sprite.flip_h = locked<0
				echo_sprite.pixel_size = sprite.pixel_size
				echo_sprite.offset.y = 196
				sheet(echo_sprite,guard.TEXTURE,4,3)
				echo_sprite.visible = true
		"swap":
			pose(44+int(age/6))
			if age==12: gear.swap(self)
		"domain":
			if age<36: pose(24+int(age/6))
			elif age>=216: pose(40+int((age-216)/6))
			else:
				var beat := (age-36)%30
				var count := int((age-36)/30)
				if beat==0:
					locked = -1 if count%2 else 1
					var dest := rival.position-Vector3.RIGHT*locked*1.4
					if absf(dest.x)>LIMIT.x:
						locked *= -1
						dest.x = rival.position.x-locked*1.4
					position = dest
					guard.side = locked
					cue(0)
				sprite.visible = beat>=4
				pose(31+mini(2,int(beat/4)) if beat<12 else 34+(count+int((beat-12)/6))%7)
				if beat==14:
					connect_hit(5,false,false)
					push = 0
					freeze = 0
					if enemy_hp: rival.frame = 22+count%3

func _physics_process(dt:float):
	update_powers(dt)
	gear.sync(sprite)

func update_powers(dt:float):
	if freeze>0:
		super._physics_process(dt)
		return
	if ending:
		if hp and not is_on_floor() and not clip:
			velocity.y -= 24*dt
			move_and_slide()
		action = ""
		air = false
		sprite.visible = true
		echo_sprite.visible = false
		super._physics_process(dt)
		return
	warn_ticks = maxi(0,warn_ticks-1)
	for k in clocks: clocks[k] = maxi(0,clocks[k]-1)
	mana = minf(120,mana+8*dt)
	if decoy:
		decoy -= 1
		echo_sprite.frame = int(decoy/12)%8
		echo_sprite.visible = decoy>0
		echo_sprite.material_override.set_shader_parameter("opacity",0.68*minf(1.0,decoy/18.0))
	if bleed_ticks:
		bleed_ticks -= 1
		if bleed_ticks%30==0:
			enemy_hp = maxi(0,enemy_hp-2)
			if not enemy_hp:
				ending = 1
				return
	if air:
		airborne_attack(dt)
		return
	if action=="":
		# Adjacent input events may straddle a physics boundary. Permit
		# the jump only before the opening anticipation pose has finished.
		var just_started := clip=="attack_chain" and index==0 and elapsed<3
		var requested := (not clip and pending=="attack_chain") or just_started
		if requested and Input.is_action_just_pressed("jump") and is_on_floor() and blink_time<=0:
			if just_started: play("")
			pending = ""
			super._physics_process(dt)
			if not is_on_floor() and not clip:
				air = true
				age = 0
				cue(0)
			return
		super._physics_process(dt)
		return
	if age>=LENGTH[action]-LINK_TICKS and Input.is_action_just_pressed("blink") and cooldown<=0:
		action = ""
		follow = ""
		super._physics_process(dt)
		return
	guard.update(rival.position-position,true,true)
	cooldown = maxf(0,cooldown-dt)
	flash = maxi(0,flash-1)
	cast()
	if action!="domain": opponent()
	age += 1
	if clip or age>=LENGTH[action]:
		action = ""
		sprite.visible = true
		if not clip and not ending:
			if follow: start_attack(follow)
			else: animate(0)
		follow = ""
