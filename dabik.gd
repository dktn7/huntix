extends CharacterBody3D

signal ground_contact(at: Vector3, strength: float)

const LIMIT = Vector2(15.5, 4.1)
var block_x := 0.0
var exit_open := false
@export var south_limit := 4.1
const STRIDE = [0, 3, 10, 8, 9, 7, 4, 5]
const SPEED = 7.5
const RECHARGE = 0.85
const PIVOT = 0.1
# Weaponless movement sheets from the Dabik animation kit (`base/`, copied from
# tools/dabik). Base cells are 320 x 384; combat and skill cells are 512 x 448.
const IDLE_SHEET = preload("res://base/idle.png")
const SIDE_SHEET = preload("res://base/side.png")
const FRONT_SHEET = preload("res://base/front.png")
const REAR_SHEET = preload("res://base/rear.png")
const CITY_SHEET = preload("res://base/city.png")
const STRIKE_SHEET = preload("res://base/strikes.png")
const COMBAT_SHEET = preload("res://base/legacy.png")
const SKILL_SHEET = preload("res://base/skills.png")
const BASE_CELL := Vector2i(320, 384)
const ACTION_CELL := Vector2i(512, 448)
const BASE_OFFSET_Y := 182.0
const ACTION_OFFSET_Y := 196.0
const IDLE_COLUMNS := 8
const DEPTH_FRAMES := 8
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
var idle_time := 0.0
var airborne := 0.0
var using_pad := false
var step_distance := 0.0
var landing_time := 0.0
# Current presentation clip (attack, spell, hurt, downed, revive). Gameplay
# timing stays on Attack, Magic, Health and Respawn; the clip only draws.
var action_clip: StringName = &""
var action_time := 0.0
# -1 keeps the current flip, 0 faces right, 1 faces left.
var action_flip := -1
var strike_row := 0
@onready var sprite: Sprite3D = $Hunter
@onready var health: Health = $Health
@onready var attack: Attack = $Attack
# Gameplay input stops while this is false. Death and respawn drive it.
var alive := true
var contact := preload("res://street_contact.gd").new()
# Team name. `Attack` skips bodies that share the owner's team.
var team := "player"

func _ready():
	add_child(contact)
	sprite.material_override = sprite.material_override.duplicate()
	var bindings := {
		"left": [KEY_A, KEY_LEFT, JOY_BUTTON_DPAD_LEFT, JOY_AXIS_LEFT_X, -1],
		"right": [KEY_D, KEY_RIGHT, JOY_BUTTON_DPAD_RIGHT, JOY_AXIS_LEFT_X, 1],
		"up": [KEY_W, KEY_UP, JOY_BUTTON_DPAD_UP, JOY_AXIS_LEFT_Y, -1],
		"down": [KEY_S, KEY_DOWN, JOY_BUTTON_DPAD_DOWN, JOY_AXIS_LEFT_Y, 1],
		"jump": [KEY_SPACE, KEY_NONE, JOY_BUTTON_A],
		"blink": [KEY_SHIFT, KEY_NONE, JOY_BUTTON_B],
		"light": [KEY_J, KEY_NONE, JOY_BUTTON_X],
		"heavy": [KEY_K, KEY_NONE, JOY_BUTTON_Y],
		"interact": [KEY_F, KEY_NONE, JOY_BUTTON_LEFT_SHOULDER],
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
	health.died.connect(_on_health_died)
	health.damaged.connect(_on_health_damaged)
	attack.swung.connect(_on_attack_swung)
	var magic := get_node_or_null("Magic") as Magic
	if magic:
		magic.spell_cast.connect(_on_spell_cast)
	_draw_pose(0.0)

func _input(event):
	if event is InputEventKey:
		using_pad = false
	elif event is InputEventJoypadButton or (event is InputEventJoypadMotion and abs(event.axis_value) > 0.2):
		using_pad = true

func _physics_process(dt: float):
	_tick_action(dt)
	if not alive:
		velocity = Vector3.ZERO
		_draw_pose(0.0)
		_update_card(dt, 0.0, Vector2.ZERO)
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
		var planar := Vector3(velocity.x, 0, velocity.z).limit_length(top_speed)
		# Allow a sharp cut across an attacker without changing straight-line speed.
		var pivot := grounded and wish.dot(planar) < 0.0
		var speed := planar.move_toward(wish * top_speed, dt * (125 if pivot else 65))
		velocity.x = speed.x
		velocity.z = speed.z
		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = 9
		velocity.y -= 24 * dt
	# Attacks read the facing direction and the cooldown on their own. The
	# animation clip is presentation only; damage stays on Attack.swing.
	if Input.is_action_just_pressed("light"):
		attack.light()
	elif Input.is_action_just_pressed("heavy"):
		attack.heavy()
	var impact_speed := maxf(0, -velocity.y)
	var before_position := position
	var incoming := velocity
	move_and_slide()
	var moved := position
	position = clamp_to_arena(position,before_position.x)
	contact.check_motion(dt, incoming, position - moved)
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
	depth = facing != Facing.SIDE
	airborne = 0.0 if is_on_floor() else airborne + dt
	var resting := is_on_floor() and landing_time <= 0 and pace <= 0.2 and blink_time <= 0 and action_clip == &""
	if resting:
		idle_time = fmod(idle_time + dt, 6.4)
	else:
		idle_time = 0.0
	sprite.modulate = Color("bd8aff") if blink_time > 0 else Color.WHITE
	_draw_pose(pace)
	_update_card(dt, input.y, input)

## Advances the active presentation clip. When a collapse ends, it settles into
## the downed loop until Respawn calls `reset_state`.
func _tick_action(dt: float):
	if action_clip == &"":
		return
	action_time += dt
	if DabikAnim.is_loop(action_clip):
		return
	if action_time < DabikAnim.duration(action_clip):
		return
	if action_clip == &"collapse" and not alive:
		_play_action(&"downed", -1)
	else:
		_clear_action()

func _play_action(clip: StringName, flip: int = -1):
	if not DabikAnim.has_clip(clip):
		return
	action_clip = clip
	action_time = 0.0
	action_flip = flip

func _clear_action():
	action_clip = &""
	action_time = 0.0
	action_flip = -1

## Draws the active clip, or the movement pose when no clip is playing.
func _draw_pose(pace: float):
	if DabikAnim.sheet_of(action_clip) == DabikAnim.SHEET_STRIKES:
		# Release the planted stance when movement resumes. This never
		# changes Attack's cooldown or the direction of an active strike.
		var recover := 0.25 if action_clip == &"attack_heavy" else 0.15
		var moving := pace > 0.2 or not is_on_floor()
		if blink_time > 0 or (moving and action_time >= recover):
			_clear_action()
			if facing == Facing.SIDE:
				sprite.flip_h = direction.x < 0
		else:
			sprite.flip_h = action_flip == 1
			var cell := strike_row * 8 + DabikAnim.frame_at(action_clip, action_time)
			show_pose(STRIKE_SHEET, cell, BASE_CELL, BASE_OFFSET_Y, lane_scale() * 0.0078)
			return
	if action_clip != &"":
		var sheet: Texture2D = SKILL_SHEET if DabikAnim.sheet_of(action_clip) == DabikAnim.SHEET_SKILLS else COMBAT_SHEET
		if action_flip >= 0:
			sprite.flip_h = action_flip == 1
		show_pose(sheet, DabikAnim.frame_at(action_clip, action_time), ACTION_CELL, ACTION_OFFSET_Y, lane_scale() * 0.0078)
		return
	var scale := lane_scale()
	if blink_time > 0:
		var step := mini(3, int((0.14 - blink_time) * 28))
		if depth:
			var base_frame := 12 if facing == Facing.BACK else 8
			show_pose(CITY_SHEET, base_frame + step, BASE_CELL, BASE_OFFSET_Y, scale * 0.0078)
		else:
			show_pose(SIDE_SHEET, [0, 3, 10, 8][step], BASE_CELL, BASE_OFFSET_Y, scale * 0.00725)
		return
	if not is_on_floor():
		if depth:
			var pose := 2 if absf(velocity.y) < 3.5 else 1
			if airborne < 0.05:
				pose = 0
			var base_frame := 4 if facing == Facing.BACK else 0
			show_pose(CITY_SHEET, base_frame + pose, BASE_CELL, BASE_OFFSET_Y, scale * 0.0078)
		else:
			var frame := 12 + mini(3, int(airborne * 24))
			if velocity.y <= 2:
				if velocity.y > -2:
					frame = 16
				else:
					frame = 18 + mini(5, int((-velocity.y - 2) / 1.2))
			show_pose(SIDE_SHEET, frame, BASE_CELL, BASE_OFFSET_Y, scale * 0.0078)
		return
	if landing_time > 0:
		if depth:
			var base_frame := 4 if facing == Facing.BACK else 0
			show_pose(CITY_SHEET, base_frame + 3, BASE_CELL, BASE_OFFSET_Y, scale * 0.0078)
		else:
			show_pose(SIDE_SHEET, 23 if landing_time > 0.06 else 22, BASE_CELL, BASE_OFFSET_Y, scale * 0.0078)
		return
	if pace > 0.2:
		if depth:
			sprite.flip_h = false
			var frame := int(clock * 1.2) % DEPTH_FRAMES
			show_pose(REAR_SHEET if facing == Facing.BACK else FRONT_SHEET, frame, BASE_CELL, BASE_OFFSET_Y, scale * 0.0078)
		else:
			show_pose(SIDE_SHEET, STRIDE[int(clock * 1.8) % STRIDE.size()], BASE_CELL, BASE_OFFSET_Y, scale * 0.00725)
		return
	# Idle rows of base/idle.png are front, quarter and back.
	var row := 0
	if facing == Facing.BACK:
		row = 2
	elif facing == Facing.SIDE:
		row = 1
	if depth:
		sprite.flip_h = false
	elif absf(direction.x) > 0.01:
		sprite.flip_h = direction.x < 0
	show_pose(IDLE_SHEET, row * IDLE_COLUMNS + int(idle_time * 2.5) % IDLE_COLUMNS, BASE_CELL, BASE_OFFSET_Y, scale * 0.0078)

## Changes the Sprite3D sheet and keeps the hunter shader sampler in step.
func show_pose(sheet: Texture2D, index: int, cell: Vector2i, offset_y: float, scale_px: float):
	if sprite.texture != sheet:
		sprite.texture = sheet
		sprite.hframes = sheet.get_width() / cell.x
		sprite.vframes = sheet.get_height() / cell.y
		var material := sprite.material_override as ShaderMaterial
		if material:
			material.set_shader_parameter("sheet", sheet)
	sprite.offset.y = offset_y
	sprite.pixel_size = scale_px
	sprite.frame = index

## Shrinks the sprite slightly toward the back lane, keeping the boots planted.
func lane_scale() -> float:
	return 1.0 - 0.07 * smoothstep(0.0, LIMIT.y, -position.z)

func _update_card(dt: float, input_y: float, input: Vector2):
	# Turn the card toward the movement direction and narrow it during a pivot,
	# so a facing change reads as a step instead of a swap.
	turn_time = maxf(0, turn_time - dt)
	var target_yaw := 0.0
	if DabikAnim.sheet_of(action_clip) == DabikAnim.SHEET_STRIKES:
		yaw = 0.0
		turn_time = 0.0
	elif action_clip == &"":
		if depth:
			target_yaw = clampf(-input.x * 0.75, -0.7, 0.7)
		elif absf(input_y) > 0.15:
			target_yaw = clampf(-input_y * 0.45, -0.45, 0.45)
	yaw = lerpf(yaw, target_yaw, 1 - exp(-14 * dt))
	var material := sprite.material_override as ShaderMaterial
	if material:
		material.set_shader_parameter("yaw", yaw)
		material.set_shader_parameter("squash", 1.0 - 0.6 * (turn_time / PIVOT))

func _on_attack_swung(origin: Vector3, toward: Vector3, heavy: bool):
	if not alive:
		return
	strike_row = DabikAnim.strike_view(toward)
	var mirror := toward.x < 0 and strike_row in [DabikAnim.View.PROFILE, DabikAnim.View.FRONT_DIAGONAL, DabikAnim.View.REAR_DIAGONAL]
	var flip := 1 if mirror else 0
	var arc := preload("res://swing_trail.gd").new()
	get_parent().add_child(arc)
	arc.show_swing(origin,toward,heavy,attack.heavy_reach if heavy else attack.light_reach)
	_play_action(&"attack_heavy" if heavy else &"attack_light", flip)

func _on_spell_cast(id: StringName):
	if not alive:
		return
	var clip: StringName = &""
	if id == Magic.STEP:
		clip = &"step"
	elif id == Magic.CLONE:
		clip = &"clone"
	if clip == &"":
		return
	var flip := -1
	if absf(direction.x) > 0.01:
		flip = 1 if direction.x < 0 else 0
	_play_action(clip, flip)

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
func clamp_to_arena(point: Vector3, from_x := position.x) -> Vector3:
	var east := block_x + LIMIT.x
	if exit_open and (from_x > east or point.z <= 4.1):
		east += 16
	point.x = clampf(point.x, block_x - LIMIT.x, east)
	var south := south_limit if point.x <= block_x + LIMIT.x else LIMIT.y
	point.z = clampf(point.z, -LIMIT.y, south)
	return point


func reset_state():
	contact.clear()
	# Clears combat and movement state after a respawn. Lost poses are cleared
	# here and a revive clip plays when Dabik was down.
	var was_down := not alive or action_clip == &"collapse" or action_clip == &"downed"
	alive = true
	velocity = Vector3.ZERO
	clock = 0.0
	idle_time = 0.0
	airborne = 0.0
	landing_time = 0.0
	step_distance = 0.0
	turn_time = 0.0
	blink_time = 0.0
	cooldown = 0.0
	yaw = 0.0
	facing = Facing.SIDE
	depth = false
	sprite.flip_h = false
	sprite.modulate = Color.WHITE
	attack.clear_cooldown()
	_clear_action()
	if was_down:
		_play_action(&"revive", -1)
	_draw_pose(0.0)

func _on_health_died(_source: Node):
	contact.clear()
	alive = false
	velocity = Vector3.ZERO
	_play_action(&"collapse", -1)

func _on_health_damaged(_amount: float, _source: Node, knockback: Vector3):
	if alive:
		_play_action(&"hurt", -1)
	# The knockback vector length is the push speed.
	if knockback != Vector3.ZERO and alive:
		velocity.x = knockback.x
		velocity.z = knockback.z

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
