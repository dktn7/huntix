extends CharacterBody3D

signal ground_contact(at: Vector3, strength: float)

const LIMIT = Vector2(15.5, 4.1)
const STRIDE = [0, 3, 10, 8, 9, 7, 4, 5]
const SPEED = 7.5
const RECHARGE = 0.85
const SIDE_SHEET = preload("res://art/dabik.png")
# Row 0 is the back cycle, row 1 is the front cycle. Columns 0-5 walk, 6 air, 7 landing.
const DEPTH_SHEET = preload("res://art/dabik-depth.png")
const DEPTH_FRAMES = 8
const DEPTH_WALK = 6
const PIVOT = 0.1
var cooldown := 0.0
var blink_time := 0.0
# Movement speed multiplier. The Swift Soles level-up card raises it.
var speed_mult := 1.0
var direction := Vector3.RIGHT
enum Facing { SIDE, FRONT, BACK }
var facing := Facing.SIDE
var depth := false
var turn_time := 0.0
var yaw := 0.0
var clock := 0.0
var airborne := 0.0
var using_pad := false
var step_distance := 0.0
var landing_time := 0.0
@onready var sprite: Sprite3D = $Hunter
@onready var health: Health = $Health
@onready var attack: Attack = $Attack
# Gameplay input stops while this is false. Death and respawn drive it.
var alive := true
# Team name. `Attack` skips bodies that share the owner's team.
var team := "player"

func _ready():
	var bindings := {
		"left": [KEY_A, KEY_LEFT, JOY_BUTTON_DPAD_LEFT, JOY_AXIS_LEFT_X, -1],
		"right": [KEY_D, KEY_RIGHT, JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X, 1],
		"up": [KEY_W, KEY_UP, JOY_BUTTON_DPAD_UP, JOY_AXIS_LEFT_Y, -1],
		"down": [KEY_S, KEY_DOWN, JOY_BUTTON_DPAD_DOWN, JOY_AXIS_LEFT_Y, 1],
		"jump": [KEY_SPACE, KEY_NONE, JOY_BUTTON_A],
		"blink": [KEY_SHIFT, KEY_NONE, JOY_BUTTON_B],
		"light": [KEY_J, KEY_NONE, JOY_BUTTON_X],
		"heavy": [KEY_K, KEY_NONE, JOY_BUTTON_Y],
		"spell": [KEY_E, KEY_NONE, JOY_BUTTON_RIGHT_SHOULDER],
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
	health.died.connect(_on_health_died)
	health.damaged.connect(_on_health_damaged)

func _input(event):
	if event is InputEventKey:
		using_pad = false
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and abs(event.axis_value) > 0.2):
		using_pad = true

func _physics_process(dt: float):
	if not alive:
		velocity = Vector3.ZERO
		return
	var grounded := is_on_floor()
	landing_time = maxf(0, landing_time - dt)
	var input := Input.get_vector("left", "right", "up", "down")
	var wish := Vector3(input.x, 0, input.y)
	cooldown = maxf(0, cooldown - dt)
	blink_time = maxf(0, blink_time - dt)
	if blink_time <= 0 and wish.length() > 0.01:
		direction = wish.normalized()
		var before := facing
		# Hysteresis keeps diagonal stick noise from alternating poses.
		if absf(input.y) > absf(input.x) * 1.15:
			facing = Facing.BACK if input.y < 0 else Facing.FRONT
		elif absf(input.x) > absf(input.y) * 1.15:
			facing = Facing.SIDE
		if facing != before:
			turn_time = PIVOT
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
		var top_speed := SPEED * speed_mult
		var speed := Vector3(velocity.x, 0, velocity.z).limit_length(top_speed).move_toward(wish * top_speed, dt * 65)
		velocity.x = speed.x
		velocity.z = speed.z
		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = 9
		velocity.y -= 24 * dt
	# Attacks read the facing direction and the cooldown on their own. The pose
	# stays standing until the attack frames exist.
	if Input.is_action_just_pressed("light"):
		attack.light()
	elif Input.is_action_just_pressed("heavy"):
		attack.heavy()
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
	var want_depth := facing != Facing.SIDE
	if want_depth != depth:
		use_depth_sheet(want_depth)
	if depth:
		# Front and back use the derived cycles. Dedicated depth art remains pending.
		sprite.flip_h = false
		# Row 0 holds the back cycle and row 1 the front one, so pick the row first.
		var row := DEPTH_FRAMES if facing == Facing.FRONT else 0
		if not is_on_floor():
			sprite.frame = row + DEPTH_WALK
		elif landing_time > 0:
			sprite.frame = row + DEPTH_WALK + 1
		elif pace > 0.2:
			sprite.frame = row + int(clock * 1.5) % DEPTH_WALK
		else:
			sprite.frame = row
		sprite.pixel_size = 0.0078
	else:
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
		# Match hair width across sheets while keeping the boots at local Y zero.
		sprite.pixel_size = 0.00725 if sprite.frame < 12 else 0.0078
	# Turn the card toward the movement direction and narrow it during a pivot,
	# so a facing change reads as a step instead of a swap.
	turn_time = maxf(0, turn_time - dt)
	var target_yaw := 0.0
	if depth:
		target_yaw = clampf(-input.x * 0.75, -0.7, 0.7)
	elif absf(input.y) > 0.15:
		target_yaw = clampf(-input.y * 0.45, -0.45, 0.45)
	yaw = lerpf(yaw, target_yaw, 1 - exp(-14 * dt))
	var material := sprite.material_override as ShaderMaterial
	if material:
		material.set_shader_parameter("yaw", yaw)
		material.set_shader_parameter("squash", 1.0 - 0.6 * (turn_time / PIVOT))

## Turns Dabik toward a world point without moving him. Spell teleports use it.
func face_point(point: Vector3):
	var to := Vector3(point.x - position.x, 0.0, point.z - position.z)
	if to.length() <= 0.01:
		return
	direction = to.normalized()
	# Same axis preference as movement, so diagonals keep the side pose.
	if absf(direction.z) > absf(direction.x) * 1.15:
		facing = Facing.BACK if direction.z < 0 else Facing.FRONT
	else:
		facing = Facing.SIDE
		if absf(direction.x) > 0.15:
			sprite.flip_h = direction.x < 0
	turn_time = 0.0


## Keeps a point inside the street limits. Shadow Step uses it.
func clamp_to_arena(point: Vector3) -> Vector3:
	point.x = clampf(point.x, -LIMIT.x, LIMIT.x)
	point.z = clampf(point.z, -LIMIT.y, LIMIT.y)
	return point


func reset_state():
	# Clears combat and movement state after a respawn. Art and animation stay put.
	alive = true
	velocity = Vector3.ZERO
	clock = 0.0
	airborne = 0.0
	landing_time = 0.0
	step_distance = 0.0
	turn_time = 0.0
	blink_time = 0.0
	cooldown = 0.0
	yaw = 0.0
	facing = Facing.SIDE
	sprite.flip_h = false
	use_depth_sheet(false)
	sprite.modulate = Color.WHITE
	attack.clear_cooldown()

func _on_health_died(_source: Node):
	alive = false
	velocity = Vector3.ZERO

func _on_health_damaged(_amount: float, _source: Node, knockback: Vector3):
	# The knockback vector length is the push speed.
	if knockback != Vector3.ZERO and alive:
		velocity.x = knockback.x
		velocity.z = knockback.z

func use_depth_sheet(on: bool):
	depth = on
	sprite.texture = DEPTH_SHEET if on else SIDE_SHEET
	sprite.hframes = DEPTH_FRAMES if on else 6
	sprite.vframes = 2 if on else 5
	sprite.frame = 0 if on else 24
	# The cutout shader samples its own sheet, so keep it on the same atlas.
	var material := sprite.material_override as ShaderMaterial
	if material:
		material.set_shader_parameter("sheet", sprite.texture)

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
