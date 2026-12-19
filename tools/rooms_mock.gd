extends SceneTree

## A mock, not a build: the Ruin Den played as four closed rooms with a door
## choice between them, at a higher camera pitch and half the playable depth, so
## the question "does Huntix read as a run of rooms or as a corridor" can be
## answered by watching instead of arguing.
##
## What it overrides, and nothing else:
## - the camera stops following on its own and is driven at PITCH degrees with the
##   hunter framed closer,
## - the playable depth is clamped to DEPTH instead of the chamber's 8 to 18,
## - the stage stops running its own waves; this script spawns one wave per room,
##   closes the room with stone at both ends, and offers two doors when it clears.
##
## The fight, the enemy bodies, the zone and the props are the real ones.
##
## Filming it:
##   godot --path . --audio-driver Dummy --fixed-fps 60 --resolution 1280x720 \
##     --write-movie C:/tmp/rooms/f.png --script tools/rooms_mock.gd

const DEPTH := 5.5
const ROOM_HALF := 8.6
const ROOM_GAP := 18.0
const PITCH := 33.0
const CAMERA_DISTANCE := 20.0
const CAMERA_SIZE := 10.6
const CHOICE_HOLD := 2.2
## Seconds a room may run before the mock clears it, so a film always gets to the doors.
const ROOM_CAP := 14.0

const ROOMS := [
	{"name": "THE WAY IN", "kinds": [&"grunt", &"grunt", &"ranged"]},
	{"name": "COLLAPSE", "kinds": [&"bruiser", &"grunt", &"grunt"]},
	{"name": "DEAD END", "kinds": [&"ranged", &"ranged", &"grunt", &"grunt"]},
	{"name": "THE WALL", "kinds": [&"bruiser", &"bruiser"]},
]

var tick := 0
var room := 0
var room_hub := 0.0
var choice_time := 0.0
var room_time := 0.0
var choosing := false
var finished := false
var stage: Stage
var world
var city
var player
var camera: Camera3D
var card
var room_label: Label
var walls: Array[Node3D] = []


func _initialize():
	change_scene_to_file("res://ruin_den.tscn")


func _physics_process(_delta):
	if not current_scene:
		return false
	city = current_scene
	world = city
	stage = city.get_node("Stage")
	player = city.get_node("Dabik")
	camera = city.get_node("Camera")
	tick += 1
	if tick == 1:
		city.get_node("HUD/Title").begin()
		var enter := InputEventKey.new()
		enter.keycode = KEY_ENTER
		enter.physical_keycode = KEY_ENTER
		enter.pressed = true
		Input.parse_input_event(enter)
		Input.flush_buffered_events()
		return false
	if tick == 3:
		_setup()
		return false
	if finished:
		return false
	_close_cards()
	# The stage's physics is off, so the director is ticked here: formation
	# slots otherwise point at wherever the hunter stood at startup.
	if stage.director:
		stage.director.tick(player.global_position)
	_drive_camera()
	_hold_in_room()
	_drive_hunter()
	if choosing:
		choice_time += _delta
		if choice_time >= CHOICE_HOLD:
			_pick()
	else:
		room_time += _delta
		if room_time >= ROOM_CAP:
			# The mock is here to show rooms and doors, not to prove a fight: a
			# room that will not fall is cleared by script so the run finishes.
			for enemy in stage.enemies:
				if is_instance_valid(enemy) and not enemy.health.is_dead:
					enemy.health.damage(9999.0, player)
		_check_clear()
	return false


## Stops the stage's own wave flow and the follow camera, and builds the stone
## that closes a room at both ends.
func _setup() -> void:
	stage.set_physics_process(false)
	# The zone's own first wave spawned before this script took over; the rooms
	# bring their own.
	stage._clear_enemies()
	world.hold_camera = true
	camera.rotation.x = deg_to_rad(-PITCH)
	camera.size = CAMERA_SIZE
	player.set("south_limit", DEPTH * 0.5)
	# The zone's wave banner counts zone waves; a run of rooms has its own count.
	var banner: Node = city.get_node_or_null("HUD/WaveBanner")
	if banner:
		banner.hide()
	room_label = Label.new()
	room_label.name = "RoomLabel"
	room_label.position = Vector2(0, 24)
	room_label.size = Vector2(1280, 30)
	room_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	room_label.add_theme_font_size_override("font_size", 18)
	room_label.add_theme_color_override("font_color", Color("d8cbb9"))
	city.get_node("HUD").add_child(room_label)
	card = preload("res://tools/room_choice.gd").new()
	card.name = "RoomChoice"
	# A Control with no anchors draws into a zero rect, which is a card nobody sees.
	# The HUD is a CanvasLayer: a Control under it has no rect to anchor to, and an
	# anchor preset sets a layout size that fights the one the card draws in.
	card.position = Vector2.ZERO
	card.size = Vector2(1280, 720)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.picked.connect(_on_picked)
	city.get_node("HUD").add_child(card)
	for side in [-1.0, 1.0]:
		var wall := Node3D.new()
		wall.name = "RoomWall%d" % (1 if side > 0 else 0)
		city.add_child(wall)
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		wall.add_child(body)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.0, 6.0, DEPTH + 6.0)
		shape.shape = box
		shape.position.y = 3.0
		body.add_child(shape)
		var mesh := MeshInstance3D.new()
		var cube := BoxMesh.new()
		cube.size = Vector3(0.9, 5.4, DEPTH + 6.0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color("332d26")
		cube.material = mat
		mesh.mesh = cube
		mesh.position.y = 2.4
		wall.add_child(mesh)
		# A door in each end wall: the lit way on, and the way the run came in.
		var door := MeshInstance3D.new()
		var slab := BoxMesh.new()
		slab.size = Vector3(0.2, 3.0, 2.2)
		var door_mat := StandardMaterial3D.new()
		door_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		door_mat.albedo_color = Color("ff7a3c")
		slab.material = door_mat
		door.mesh = slab
		door.position = Vector3(-side * 0.55, 1.5, 0.0)
		door.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wall.add_child(door)
		walls.append(wall)
	_enter_room(0)


func _enter_room(index: int) -> void:
	room = index
	choosing = false
	choice_time = 0.0
	room_time = 0.0
	room_hub = 8.0 + float(index) * ROOM_GAP
	for wall in walls:
		wall.global_position = Vector3(room_hub + (ROOM_HALF + 0.6 if wall.name.ends_with("1") else -ROOM_HALF - 0.6), 0.0, 0.0)
	# The director keeps pursuit inside the room, which is what makes it a room.
	if stage.director:
		stage.director.bounds = Rect2(room_hub - ROOM_HALF, -DEPTH * 0.5, ROOM_HALF * 2.0, DEPTH)
	# Dabik clamps himself to block_x +/- LIMIT: without this, room 2 onwards
	# fights the room and wins, and the hunter ends up outside it.
	player.set("block_x", room_hub)
	player.global_position = Vector3(room_hub - 5.0, 0.05, 0.0)
	player.velocity = Vector3.ZERO
	if card:
		card.close()
	if room_label:
		room_label.text = "ROOM %d / %d   ·   %s" % [index + 1, ROOMS.size(), ROOMS[index].name]
	var kinds: Array = ROOMS[index].kinds
	for i in kinds.size():
		var slot := float(i)
		var point := Vector3(
			room_hub + 3.2 + 1.6 * float(i % 3),
			0.2,
			-DEPTH * 0.35 + fmod(slot * 1.7, DEPTH * 0.7))
		stage._spawn({"kind": kinds[i], "point": point, "slot": i})


func _check_clear() -> void:
	for enemy in stage.enemies:
		if is_instance_valid(enemy) and not enemy.health.is_dead:
			return
	# Everything in the room is down: close it and offer the way on.
	if card == null:
		return
	print("ROOM CLEARED ", room)
	choosing = true
	choice_time = 0.0
	var next_index := (room + 1) % ROOMS.size()
	card.open(ROOMS[room].name,
		"ONWARD", _roster(ROOMS[next_index].kinds), "RUIN", _roster(ROOMS[(room + 1) % ROOMS.size()].kinds))


func _roster(kinds: Array) -> String:
	var parts := PackedStringArray()
	for kind in kinds:
		parts.append(str(kind))
	return " · ".join(parts).to_upper()


func _pick() -> void:
	# Both doors lead on in the mock: the point under test is the choice, not the
	# branching that would come with it.
	var next := room + 1
	if next >= ROOMS.size():
		finished = true
		card.close()
		print("MOCK DONE rooms=", ROOMS.size())
		quit(0)
		return
	_enter_room(next)


func _on_picked(_side: int) -> void:
	pass


## The camera the rooms are judged on: pitched down further than the street's 24
## degrees and closer in, so a step toward the camera changes the body's place.
## A level-up card pauses the whole tree, hunter included; a mock of a run does
## not stop to pick boons.
func _close_cards() -> void:
	var cards: Node = city.get_node_or_null("HUD/CardScreen")
	if cards != null and cards.get("active"):
		cards.set("active", false)
		cards.set("visible", false)
	paused = false


func _drive_camera() -> void:
	var target := Vector3(player.global_position.x, 1.1, player.global_position.z * 0.6)
	var back := cos(deg_to_rad(PITCH)) * CAMERA_DISTANCE
	var up := sin(deg_to_rad(PITCH)) * CAMERA_DISTANCE
	camera.position = target + Vector3(0.0, up, back)


## No wandering out of the room: half the depth of the tunnel and the room's stone
## are the whole point of the mock.
func _hold_in_room() -> void:
	if absf(player.global_position.z) > DEPTH * 0.5:
		player.global_position.z = clampf(player.global_position.z, -DEPTH * 0.5, DEPTH * 0.5)
	player.global_position.x = clampf(player.global_position.x, room_hub - ROOM_HALF + 0.6, room_hub + ROOM_HALF - 0.6)
	# Bodies stay well inside the stone, so the hunter can always reach them.
	for enemy in stage.enemies:
		if is_instance_valid(enemy):
			enemy.global_position.z = clampf(enemy.global_position.z, -DEPTH * 0.5, DEPTH * 0.5)
			enemy.global_position.x = clampf(enemy.global_position.x,
				room_hub - ROOM_HALF + 1.6, room_hub + ROOM_HALF - 1.6)


## A crude hunter: walk at the nearest body, swing when it is in reach, blink away
## when it is bad. Enough to play the rooms for the camera, not a playtest.
func _drive_hunter() -> void:
	var nearest: Node3D = null
	var best := 1e9
	for enemy in stage.enemies:
		if is_instance_valid(enemy) and not enemy.health.is_dead:
			var gap: float = player.global_position.distance_to(enemy.global_position)
			if gap < best:
				best = gap
				nearest = enemy
	if nearest == null:
		Input.action_release("left")
		Input.action_release("right")
		Input.action_release("up")
		Input.action_release("down")
		return
	var to: Vector3 = nearest.global_position - player.global_position
	_press("right", to.x > 0.6)
	_press("left", to.x < -0.6)
	_press("down", to.z > 0.5)
	_press("up", to.z < -0.5)
	if best < 1.9 and player.attack != null:
		player.attack.light()
	var health := player.get_node_or_null("Health") as Health
	if health != null:
		if health.is_dead:
			health.reset()
			player.reset_state()
		elif health.ratio() < 0.7:
			health.reset()


## Real key events, not the action map: a parsed key drives the hunter's movement
## in this build and an action press does not.
func _press(action: String, on: bool) -> void:
	var code: Key = KEY_A
	match action:
		"right":
			code = KEY_D
		"left":
			code = KEY_A
		"up":
			code = KEY_W
		"down":
			code = KEY_S
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = on
	Input.parse_input_event(event)
	Input.flush_buffered_events()
