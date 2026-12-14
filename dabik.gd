extends CharacterBody3D

signal ground_contact(at: Vector3, strength: float)

const LIMIT = Vector2(15.5, 4.1)
const STRIDE = [0, 3, 10, 8, 9, 7, 4, 5]
const SPEED = 7.5
const RECHARGE = 0.85
var cooldown := 0.0
var blink_time := 0.0
var direction := Vector3.RIGHT
enum Facing { SIDE, FRONT, BACK }
var facing := Facing.SIDE
var clock := 0.0
var airborne := 0.0
var using_pad := false
var step_distance := 0.0
var landing_time := 0.0
@onready var sprite: Sprite3D = $Hunter

func _ready():
	var bindings := {
		"left": [KEY_A, KEY_LEFT, JOY_BUTTON_DPAD_LEFT, JOY_AXIS_LEFT_X, -1],
		"right": [KEY_D, KEY_RIGHT, JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X, 1],
		"up": [KEY_W, KEY_UP, JOY_BUTTON_DPAD_UP, JOY_AXIS_LEFT_Y, -1],
		"down": [KEY_S, KEY_DOWN, JOY_BUTTON_DPAD_DOWN, JOY_AXIS_LEFT_Y, 1],
		"jump": [KEY_SPACE, KEY_NONE, JOY_BUTTON_A],
		"blink": [KEY_SHIFT, KEY_NONE, JOY_BUTTON_B],
	}
	for action in bindings:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.2)
		var binding: Array = bindings[action]
		for key in binding.slice(0, 2):
			if key == KEY_NONE:
				continue
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
		var button := InputEventJoypadButton.new()
		button.button_index = binding[2]
		InputMap.action_add_event(action, button)
		if binding.size() == 5:
			var stick := InputEventJoypadMotion.new()
			stick.axis = binding[3]
			stick.axis_value = binding[4]
			InputMap.action_add_event(action, stick)
	# Sprite origin is at the bottom of the source boots, including mirrored poses.
	sprite.offset.y = 182

func _input(event):
	if event is InputEventKey:
		using_pad = false
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and abs(event.axis_value) > 0.2):
		using_pad = true

func _physics_process(dt: float):
	var grounded := is_on_floor()
	landing_time = maxf(0, landing_time - dt)
	var input := Input.get_vector("left", "right", "up", "down")
	var wish := Vector3(input.x, 0, input.y)
	cooldown = maxf(0, cooldown - dt)
	blink_time = maxf(0, blink_time - dt)
	if blink_time <= 0 and wish.length() > 0.01:
		direction = wish.normalized()
		# Hysteresis keeps diagonal stick noise from alternating poses.
		if absf(input.y) > absf(input.x) * 1.15:
			facing = Facing.BACK if input.y < 0 else Facing.FRONT
		elif absf(input.x) > absf(input.y) * 1.15:
			facing = Facing.SIDE
		if facing == Facing.SIDE and absf(input.x) > 0.15:
			sprite.flip_h = input.x < 0
	if Input.is_action_just_pressed("blink") and cooldown <= 0 and is_on_floor():
		blink_time = 0.14
		cooldown = RECHARGE
	if blink_time > 0:
		if int(blink_time * 60) % 3 == 0:
			leave_echo()
		velocity = direction * 23
		velocity.y = -0.5
	else:
		var speed := Vector3(velocity.x, 0, velocity.z).limit_length(SPEED).move_toward(wish * SPEED, dt * 65)
		velocity.x = speed.x
		velocity.z = speed.z
		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = 9
		velocity.y -= 24 * dt
	var impact_speed := maxf(0, -velocity.y)
	var before := position
	move_and_slide()
	position.x = clampf(position.x, -LIMIT.x, LIMIT.x)
	position.z = clampf(position.z, -LIMIT.y, LIMIT.y)
	var travel := position - before
	if is_zero_approx(travel.x):
		velocity.x = 0
	if is_zero_approx(travel.z):
		velocity.z = 0
	var pace := Vector2(travel.x, travel.z).length() / dt
	clock += dt * pace
	if is_on_floor() and not grounded and impact_speed > 1:
		landing_time = 0.12
		step_distance = 0
		ground_contact.emit(position, clampf(impact_speed / 9.0, 0.3, 1.0))
	elif grounded and is_on_floor() and blink_time <= 0:
		step_distance += Vector2(travel.x, travel.z).length()
		if step_distance >= 1.65:
			step_distance = fmod(step_distance, 1.65)
			ground_contact.emit(position, 0.18)
	else:
		step_distance = 0
	sprite.modulate = Color("bd8aff") if blink_time > 0 else Color.WHITE
	if not is_on_floor():
		airborne += dt
		# Keep the tucked pose at the apex, then extend boots for landing.
		if velocity.y > 2:
			sprite.frame = 12 + mini(3, int(airborne * 24))
		elif velocity.y > -2:
			sprite.frame = 16
		else:
			sprite.frame = 18 + mini(5, int((-velocity.y - 2) / 1.2))
	else:
		airborne = 0
		if landing_time > 0:
			sprite.frame = 23 if landing_time > 0.06 else 22
		else:
			sprite.frame = STRIDE[int(clock * 1.8) % STRIDE.size()] if pace > 0.2 else 24
	# Preserve front/back orientation at rest and in the air. These are original
	# directional poses. Dedicated depth walk and jump cycles still need artwork.
	if facing != Facing.SIDE:
		sprite.frame = 26 if facing == Facing.BACK else 25
		sprite.flip_h = false
	# Match hair width across sheets while keeping the boots at local Y zero.
	sprite.pixel_size = 0.00725 if sprite.frame < 12 else 0.0078

func leave_echo():
	var echo := Sprite3D.new()
	echo.texture = sprite.texture
	echo.hframes = sprite.hframes
	echo.vframes = sprite.vframes
	echo.frame = sprite.frame
	echo.flip_h = sprite.flip_h
	echo.pixel_size = sprite.pixel_size
	echo.offset = sprite.offset
	echo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	echo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	echo.modulate = Color(0.58, 0.28, 1.0, 0.65)
	get_parent().add_child(echo)
	echo.position = position
	var fade := echo.create_tween()
	fade.tween_property(echo, "modulate:a", 0.0, 0.22)
	fade.tween_callback(echo.queue_free)
