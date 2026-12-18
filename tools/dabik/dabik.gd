extends CharacterBody3D

signal ground_contact(at: Vector3, strength: float)

const LIMIT = Vector2(15.5, 4.1)
const STRIDE = [0, 3, 10, 8, 9, 7, 4, 5]
const SPEED = 7.5
const RECHARGE = 0.85
const SIDE_SHEET = preload("res://art/dabik.png")
# Row 0 is the back cycle, row 1 is the front cycle. Columns 0-5 walk, 6 air, 7 landing.
const DEPTH_SHEET = preload("res://art/dabik-depth.png")
const REAR = preload("res://art/dabik-rear.png")
const FRONT = preload("res://art/dabik-front.png")
const STEP_LENGTH := 1.85
const CITY = preload("res://art/dabik-city.png")
const ECHO = preload("res://dabik_echo.gdshader")
const DEPTH_FRAMES = 8
const PIVOT = 0.1
var idle_time := 0.0
var echo_count := 0
var cooldown := 0.0
var blink_time := 0.0
var direction := Vector3.RIGHT
enum Facing { SIDE, FRONT, BACK }
var facing := Facing.SIDE
var depth := false
var turn_time := 0.0
var yaw := 0.0
var heading := Vector2.RIGHT
var airborne := 0.0
var using_pad := false
var stride_distance := 0.0
var landing_time := 0.0
@onready var sprite: Sprite3D = $Hunter

func _ready():
	sprite.material_override = sprite.material_override.duplicate()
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

func movement_input() -> Vector2:
	return Input.get_vector("left", "right", "up", "down")

func _physics_process(dt: float):
	var grounded := is_on_floor()
	landing_time = maxf(0, landing_time - dt)
	var input := movement_input()
	var wish := Vector3(input.x, 0, input.y)
	cooldown = maxf(0, cooldown - dt)
	blink_time = maxf(0, blink_time - dt)
	if blink_time <= 0 and wish.length() > 0.01:
		direction = wish.normalized()
		# Keep analogue travel continuous. Only the visual heading snaps to octants.
		# Five degrees of hysteresis around sector boundaries filters stick jitter.
		if absf(heading.angle_to(input)) > PI / 8.0 + deg_to_rad(5.0):
			var before := facing
			heading = Vector2.from_angle(snappedf(input.angle(), PI / 4.0)).round()
			facing = Facing.SIDE
			if heading.y != 0:
				facing = Facing.BACK if heading.y < 0 else Facing.FRONT
			if before != facing:
				turn_time = PIVOT
		sprite.flip_h = heading.x < 0
	if Input.is_action_just_pressed("blink") and cooldown <= 0 and is_on_floor():
		blink_time = 0.14
		echo_count = 0
		cooldown = RECHARGE
	if blink_time > 0:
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
	var before_position := position
	move_and_slide()
	position.x = clampf(position.x, -LIMIT.x, LIMIT.x)
	position.z = clampf(position.z, -LIMIT.y, LIMIT.y)
	var travel := position - before_position
	if is_zero_approx(travel.x):
		velocity.x = 0
	if is_zero_approx(travel.z):
		velocity.z = 0
	var pace := Vector2(travel.x, travel.z).length() / dt
	if is_on_floor() and not grounded and impact_speed > 1:
		landing_time = 0.12
		stride_distance = 0
		ground_contact.emit(position, clampf(impact_speed / 9.0, 0.3, 1.0))
	elif grounded and is_on_floor() and blink_time <= 0 and landing_time <= 0 and pace > 0.2:
		# One travel clock drives all views and ground-contact effects.
		var half := stride_distance >= STEP_LENGTH
		stride_distance = fmod(stride_distance + pace * dt, 2.0 * STEP_LENGTH)
		if half != (stride_distance >= STEP_LENGTH):
			ground_contact.emit(position, 0.18)
	else:
		stride_distance = 0
	sprite.modulate = Color("bd8aff") if blink_time > 0 else Color.WHITE
	depth = facing != Facing.SIDE
	airborne = 0.0 if is_on_floor() else airborne + dt
	var resting := is_on_floor() and landing_time <= 0 and pace <= 0.2 and blink_time <= 0
	idle_time = fmod(idle_time + dt, 6.4) if resting else 0.0
	turn_time = maxf(0, turn_time - dt)
	var target_yaw := -heading.x * heading.y * 0.45
	yaw = lerpf(yaw, target_yaw, 1 - exp(-14 * dt))
	var material := sprite.material_override as ShaderMaterial
	material.set_shader_parameter("yaw", yaw)
	material.set_shader_parameter("squash", 1.0 - 0.055 * (turn_time / PIVOT))
	animate(pace)
	# Sample the new pose after facing changes, including a dash from rest.
	if blink_time > 0 and echo_count < 3 and 0.14 - blink_time >= echo_count * 0.05:
		leave_echo()
		echo_count += 1

# Ease into the back lane without changing the collision body or boot pivot.
func lane_scale() -> float:
	return 1.0 - 0.07 * smoothstep(0.0, LIMIT.y, -position.z)

func show_pose(sheet: Texture2D, index: int):
	if sprite.texture != sheet:
		sprite.frame = 0
		sprite.texture = sheet
		sprite.hframes = sheet.get_width() / 320
		sprite.vframes = sheet.get_height() / 384
		sprite.material_override.set_shader_parameter("sheet", sheet)
	sprite.frame = index
	sprite.pixel_size = lane_scale() * (0.00725 if sheet == SIDE_SHEET and index < 12 else 0.0078)

func animate(pace: float):
	var back := facing == Facing.BACK
	var row := 0 if back else DEPTH_FRAMES
	var offset := 4 if back else 0
	if blink_time > 0:
		if depth:
			show_pose(CITY, 40 + offset + mini(3, int((0.14 - blink_time) * 28)))
		else:
			show_pose(SIDE_SHEET, [0, 3, 10, 8][mini(3, int((0.14 - blink_time) * 28))])
	elif not is_on_floor():
		if depth:
			var pose := 2 if absf(velocity.y) < 3.5 else 1
			if airborne < 0.05:
				pose = 0
			show_pose(CITY, 32 + offset + pose)
		elif velocity.y > 2:
			show_pose(SIDE_SHEET, 12 + mini(3, int(airborne * 24)))
		elif velocity.y > -2:
			show_pose(SIDE_SHEET, 16)
		else:
			show_pose(SIDE_SHEET, 18 + mini(4, int((-velocity.y - 2) / 1.2)))
	elif landing_time > 0:
		if depth:
			show_pose(CITY, 35 + offset)
		else:
			show_pose(SIDE_SHEET, 23 if landing_time > 0.06 else 22)
	elif pace > 0.2:
		var phase := int(stride_distance * 4.0 / STEP_LENGTH) % 8
		if depth:
			show_pose(REAR if back else FRONT, phase)
		else:
			show_pose(SIDE_SHEET, STRIDE[phase])
	elif idle_time < 0.4:
		if depth:
			show_pose(DEPTH_SHEET, row)
		else:
			show_pose(SIDE_SHEET, 24)
	else:
		var i := int(idle_time * 5) % 16
		# One short eye closure every two breaths.
		if i == 10 and idle_time > 2.1:
			i = 9
		show_pose(CITY, i + (16 if back else 0))

func configure_echo(_material: ShaderMaterial):
	pass

func leave_echo():
	var echo := Sprite3D.new()
	echo.texture = sprite.texture
	echo.hframes = sprite.hframes
	echo.vframes = sprite.vframes
	echo.frame = sprite.frame
	echo.flip_h = sprite.flip_h
	echo.pixel_size = sprite.pixel_size
	echo.offset = sprite.offset
	echo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tint := ShaderMaterial.new()
	tint.shader = ECHO
	tint.set_shader_parameter("sheet", sprite.texture)
	tint.set_shader_parameter("opacity", 0.65)
	tint.set_shader_parameter("yaw", yaw)
	configure_echo(tint)
	echo.material_override = tint
	get_parent().add_child(echo)
	echo.position = position
	echo.add_to_group("blink_echo")
	var fade := echo.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	fade.tween_property(tint, "shader_parameter/opacity", 0.0, 0.22)
	fade.tween_callback(echo.queue_free)
