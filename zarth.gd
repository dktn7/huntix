extends "res://boss.gd"

## ZARTH, the Ruin Den's boss. Designed in `huntix-legacy/docs/bosses/ZARTH.md`
## and kept as written: he is not a creature that entered the zone, he is the
## zone. He does not chase, he does not stagger, and the moments where he moves
## are events.
##
## - Entrance: he is the far wall. He rises out of it during `zarth_entrance.gd`
##   and spends the first second of the fight standing up.
## - Phase 1 (100-60%): Slam (overhead impact, shockwave across the lane, 8 s)
##   and Arm Wall (stone lifted out of the floor in a line, blocks the walk in and
##   pushes back, 6 s), alternating. Between attacks he stands, breathing, with
##   the dust he carries hanging in the air around him.
## - Phase 2 (60-0%): the arena quiets for one beat, his fissures go almost dark
##   and surge back. Slam+, Crumble Pulse and Rubble Spawn alternate, and his
##   fragments fall on the hunter's position.
## - Death: he lowers like a building finishing a collapse, the fissures go out
##   one by one from the outside in, the deepest one last, and the dust settles.
##
## He has no sprite sheet in this build: the design is architectural, so the body
## is geometry — stone masses, plates and fused reinforcement with red-gold
## fissures running through them. The sheet from Google Flow drops in without
## touching this script: set `sheet_texture` and `sheet_data` on `zarth.tscn` and
## the sprite is used in place of the blocks.

const STONE := Color("4a443d")
const STONE_DARK := Color("332d26")
const PLATE := Color("5a5147")
const IRON := Color("3b322a")
const FISSURE := Color("ff7a3c")
const FISSURE_DEEP := Color("d94b1e")

## Seconds he takes to stand up out of the floor at the start of the fight.
const RISE_TIME := 1.15
## Beat the arena takes to answer the phase change: everything stops, the
## fissures drop to almost nothing, then they come back brighter.
const PHASE_QUIET := 0.55
## Slam: an overhead impact that sends a shockwave down the whole lane.
const SLAM_TELEGRAPH := 1.15
const SLAM_RECOVER := 0.85
const SLAM_DAMAGE := 30.0
const SLAM_RADIUS := 7.4
const SLAM_PUSH := 3.2
## Arm Wall: stone lifted out of the floor between him and the hunter.
const WALL_TELEGRAPH := 0.9
const WALL_RECOVER := 0.65
const WALL_DISTANCE := 4.2
const WALL_LIFE := 4.6
const WALL_PUSH := 2.4
const WALL_GAP := 1.6
## Slam+: same telegraph, shorter, wider.
const SLAM_PLUS_TELEGRAPH := 0.72
const SLAM_PLUS_RECOVER := 0.7
const SLAM_PLUS_DAMAGE := 38.0
const SLAM_PLUS_RADIUS := 8.6
## Crumble Pulse: the wider quake that shakes the lane and dislodges the edges.
const PULSE_TELEGRAPH := 1.0
const PULSE_RECOVER := 0.95
const PULSE_DAMAGE := 34.0
const PULSE_RADIUS := 9.6
const PULSE_PUSH := 4.2
## Rubble Spawn: pieces of him fall on the place the hunter is standing.
const SPAWN_TELEGRAPH := 1.1
const SPAWN_RECOVER := 0.9
const SPAWN_DAMAGE := 26.0
const SPAWN_RADIUS := 1.7
const SPAWN_FALL := 0.72
const SPAWN_COUNT := 3
## He stands his ground. A step only happens when the hunter will not come to him,
## and the floor tells them it is coming before the foot lands.
const SHIFT_GAP := 4.6
const SHIFT_EVERY := 7.0
const SHIFT_STEP := 1.5
const SHIFT_TIME := 0.5
const SHIFT_WARN := 0.35
const IDLE_FIRST := 1.1
const IDLE_AGAIN := 0.8

var _rig: Node3D
var _fissures: Array[MeshInstance3D] = []
var _fissure_mats: Array[StandardMaterial3D] = []
var _eyes: Array[MeshInstance3D] = []
## The eye materials, kept apart from the seams: they are the last to go out.
var _eye_mats: Array[StandardMaterial3D] = []
var _dust: CPUParticles3D
var _ring: MeshInstance3D
var _ring_time := 0.0
var _ring_radius := 0.0
var _walls: Array[Node3D] = []
var _fragments: Array[Node3D] = []
var _rise := RISE_TIME
var _quiet := 0.0
var _tremble := 0.0
var _shift_left := SHIFT_EVERY
var _shift_warn := 0.0
var _shift_move := 0.0
var _shift_target := 0.0
var _bounds_set := false
var _dying := false
## Times the Arm Wall has shoved the hunter, which the tests read.
var shoves := 0
var _wall_x := 0.0


## The sheet from Flow, if it is in the project. Dropping the two files in is the
## whole integration: nothing else needs to change, and until they exist he is the
## geometry the design describes.
const SHEET := "res://art/enemies/zarth-sheet.png"
const SHEET_DATA := "res://art/enemies/zarth-sheet.json"


func _ready() -> void:
	display_name = "ZARTH"
	display_title = "EARTH TANK"
	if sheet_texture == null and ResourceLoader.exists(SHEET):
		sheet_texture = load(SHEET)
		if sheet_data.is_empty() and FileAccess.file_exists(SHEET_DATA):
			sheet_data = SHEET_DATA
	# The rubble stays; the hunters walk out through what used to be him.
	stays_on_death = true
	_build_body()
	if health:
		health.damaged.connect(_on_damaged)
		health.died.connect(_on_died)
	_idle_left = IDLE_FIRST
	state = State.IDLE


func _physics_process(delta: float) -> void:
	if _dying:
		return
	if not alive or health == null or health.is_dead:
		return
	if stage != null and stage.state != Stage.RUNNING:
		return
	if not _bounds_set and stage != null:
		# He stands where he was built: against the far wall of the last chamber,
		# whichever entry point the stage picked for a hunter camping the shutter.
		# The fight is the hunter's walk in, not his walk out.
		global_position = Vector3(stage.block_x + 12.6, 0.0, 0.0)
		bounds = Rect2(global_position.x - 3.5, -4.0, 7.0, 8.0)
		_bounds_set = true
	state_time += delta
	_life += delta
	_tick_tremble(delta)
	_tick_ring(delta)
	if _rise > 0.0:
		_rise = maxf(0.0, _rise - delta)
		_rig.position.y = -5.4 * (_rise / RISE_TIME)
		if _rise == 0.0:
			_rig.position.y = 0.0
			_pop = 0.16
			_tremble = 0.5
		_apply_pop()
		return
	if _quiet > 0.0:
		_tick_phase_quiet(delta)
		return
	if phase == 1 and health.ratio() <= PHASE_TWO_AT:
		_enter_phase_two()
		return
	if _shift_warn > 0.0:
		_tick_shift_warning(delta)
		return
	if _shift_move > 0.0:
		_tick_shift_step(delta)
		return
	match state:
		State.IDLE:
			_tick_idle(delta)
		State.TELEGRAPH:
			_tick_telegraph(delta)
		State.RECOVER:
			_timer -= delta
			_apply_pop()
			if _timer <= 0.0:
				_dim_fissures(1.0)
				_set_state(State.IDLE)
				_idle_left = IDLE_AGAIN
		_:
			pass


# ---------------------------------------------------------------- the body ---


func _build_body() -> void:
	_rig = Node3D.new()
	_rig.name = "Rig"
	add_child(_rig)
	# Legs, hip and a torso that widens upward like a beam: he is load-bearing
	# shapes, not limbs.
	_mass(Vector3(-0.72, 0.55, 0.0), Vector3(0.9, 1.1, 1.15), STONE_DARK)
	_mass(Vector3(0.72, 0.55, 0.0), Vector3(0.9, 1.1, 1.15), STONE_DARK)
	_mass(Vector3(0.0, 1.28, 0.0), Vector3(2.3, 0.9, 1.6), STONE_DARK)
	_mass(Vector3(0.0, 2.1, 0.0), Vector3(2.05, 1.0, 1.45), STONE)
	_mass(Vector3(0.0, 3.05, 0.0), Vector3(2.5, 1.05, 1.5), STONE)
	# The front: a carved slab rather than a face. Grooves, not features, and no
	# mouth anywhere on him.
	_mass(Vector3(0.0, 2.72, 0.72), Vector3(1.42, 1.9, 0.42), PLATE)
	for i in 3:
		_mass(Vector3(-0.34 + i * 0.34, 2.9 - i * 0.16, 0.95), Vector3(0.1, 1.3 - i * 0.18, 0.12), STONE_DARK)
	_mass(Vector3(0.0, 4.14, 0.06), Vector3(0.96, 0.86, 0.9), PLATE)
	_mass(Vector3(0.0, 4.32, 0.5), Vector3(0.88, 0.26, 0.18), STONE_DARK)
	_mass(Vector3(0.0, 3.96, 0.5), Vector3(0.74, 0.14, 0.16), STONE_DARK)
	# Shoulder beams overhanging the arms, which is what gives him a silhouette
	# instead of an outline.
	for side in [-1.0, 1.0]:
		_mass(Vector3(side * 1.72, 3.72, 0.0), Vector3(1.55, 0.72, 1.72), STONE)
		_mass(Vector3(side * 2.32, 3.52, 0.0), Vector3(0.5, 1.3, 0.9), STONE_DARK)
		_mass(Vector3(side * 1.9, 2.5, 0.1), Vector3(0.8, 2.2, 0.92), STONE_DARK)
		_mass(Vector3(side * 1.9, 1.16, 0.28), Vector3(1.02, 0.82, 1.02), PLATE)
	# Reinforcement fused into the back, and slabs hanging off the shoulders.
	for i in 4:
		var bar := _mass(Vector3(-1.1 + i * 0.72, 2.5 + (i % 2) * 0.9, -0.84),
			Vector3(0.1, 1.5 + (i % 3) * 0.4, 0.1), IRON)
		bar.rotation.z = 0.2 - 0.13 * i
	_mass(Vector3(0.0, 3.86, -0.92), Vector3(1.9, 0.5, 0.5), STONE_DARK)
	# Two narrow fissures for eyes: dark unless he is about to strike or shift.
	for side in [-1.0, 1.0]:
		var eye := _glow_bar(Vector3(side * 0.28, 4.14, 0.53), Vector3(0.36, 0.12, 0.06), FISSURE)
		_eyes.append(eye)
		_eye_mats.append(_fissure_mats.pop_back())
	# Red-gold fractures through the body, static and pressurised. Each gets its
	# own material so the death can put them out one at a time.
	var seams := [
		[Vector3(-0.36, 2.86, 0.95), Vector3(0.09, 1.5, 0.06)],
		[Vector3(0.3, 2.5, 0.95), Vector3(0.07, 1.0, 0.06)],
		[Vector3(0.86, 3.0, 0.95), Vector3(0.06, 0.8, 0.06)],
		[Vector3(-1.6, 3.72, 0.88), Vector3(0.7, 0.07, 0.06)],
		[Vector3(1.62, 3.4, 0.88), Vector3(0.5, 0.07, 0.06)],
		[Vector3(0.0, 1.3, 0.82), Vector3(1.5, 0.08, 0.06)],
		[Vector3(-0.72, 0.62, 0.6), Vector3(0.07, 0.7, 0.06)],
		[Vector3(0.78, 0.6, 0.6), Vector3(0.07, 0.6, 0.06)],
		[Vector3(-1.9, 2.2, 0.58), Vector3(0.07, 1.2, 0.06)],
		[Vector3(1.9, 2.4, 0.58), Vector3(0.07, 1.0, 0.06)],
	]
	for seam in seams:
		var bar := _glow_bar(seam[0], seam[1], FISSURE)
		_fissures.append(bar)
	# His own light: what he is made of leaks out around him, so a body the same
	# value as the wall behind it still reads as a presence.
	var rim := OmniLight3D.new()
	rim.name = "SeamGlow"
	rim.light_color = Color("ff6a2a")
	rim.light_energy = 2.4
	rim.omni_range = 7.0
	rim.omni_attenuation = 1.9
	rim.position = Vector3(0.0, 2.2, 1.0)
	add_child(rim)
	# The dust around him never settles: it is part of him.
	_dust = CPUParticles3D.new()
	_dust.name = "ZarthDust"
	_dust.amount = 22
	_dust.lifetime = 4.0
	_dust.preprocess = 4.0
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(2.1, 2.4, 1.3)
	_dust.position = Vector3(0.0, 2.4, 0.0)
	_dust.direction = Vector3(0.0, 1.0, 0.0)
	_dust.spread = 60.0
	_dust.gravity = Vector3(-0.03, -0.06, 0.0)
	_dust.initial_velocity_min = 0.02
	_dust.initial_velocity_max = 0.12
	_dust.scale_amount_min = 0.4
	_dust.scale_amount_max = 1.3
	_dust.use_fixed_seed = true
	_dust.seed = 17
	var mote := QuadMesh.new()
	mote.size = Vector2(0.09, 0.09)
	var haze := StandardMaterial3D.new()
	haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	haze.albedo_color = Color(0.62, 0.55, 0.46, 0.34)
	mote.material = haze
	_dust.mesh = mote
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dust)
	# The shockwave ring, hidden until a quake needs it.
	_ring = MeshInstance3D.new()
	_ring.name = "Shockwave"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.86
	torus.outer_radius = 1.0
	torus.rings = 8
	torus.ring_segments = 28
	_ring.mesh = torus
	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.albedo_color = Color(1.0, 0.47, 0.15, 0.72)
	_ring.material_override = ring_mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.visible = false
	_ring.top_level = true
	add_child(_ring)


## A stone mass on the rig.
func _mass(at: Vector3, size: Vector3, colour: Color) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.roughness = 0.95
	box.material = mat
	obj.mesh = box
	obj.position = at
	_rig.add_child(obj)
	return obj


## A fissure: an unshaded bar that carries its own material, so it can be lit,
## dimmed and put out independently of the stone around it.
func _glow_bar(at: Vector3, size: Vector3, colour: Color) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = colour
	mat.emission_enabled = true
	mat.emission = colour
	mat.emission_energy_multiplier = 1.6
	box.material = mat
	obj.mesh = box
	obj.position = at
	obj.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rig.add_child(obj)
	_fissure_mats.append(mat)
	return obj


# ------------------------------------------------------------------- states ---


func _tick_idle(delta: float) -> void:
	_look_at_target(delta)
	_shift_left -= delta
	if _shift_left <= 0.0 and _target_alive() and _flat_gap(target.global_position) > SHIFT_GAP:
		# He will not come to the hunter, but he will not let them stand off
		# either: one step, announced by the floor.
		_shift_warn = SHIFT_WARN
		_shift_target = move_toward(global_position.x, target.global_position.x, SHIFT_STEP)
		_tremble = maxf(_tremble, 0.35)
		_shift_left = SHIFT_EVERY
		return
	_idle_left -= delta
	_apply_pop()
	if _idle_left <= 0.0 and _target_alive():
		_begin_attack()


func _tick_shift_warning(delta: float) -> void:
	_shift_warn = maxf(0.0, _shift_warn - delta)
	_tremble = maxf(_tremble, 0.3)
	if _shift_warn == 0.0:
		_shift_move = SHIFT_TIME


func _tick_shift_step(delta: float) -> void:
	_shift_move = maxf(0.0, _shift_move - delta)
	var t := 1.0 - _shift_move / SHIFT_TIME
	global_position.x = lerpf(global_position.x, _shift_target, clampf(delta * 6.0, 0.0, 1.0))
	_rig.position.y = sin(t * PI) * 0.16
	_tremble = maxf(_tremble, 0.22)
	if _shift_move == 0.0:
		_rig.position.y = 0.0
		_tremble = 0.45
		_pop = 0.1
		_idle_left = IDLE_AGAIN
		_shift_left = SHIFT_EVERY


func _begin_attack() -> void:
	var options: Array[StringName] = []
	if phase == 1:
		options = [&"slam", &"arm-wall"]
	else:
		options = [&"slam-plus", &"crumble-pulse", &"rubble-spawn"]
	attack_name = options[_attack_index % options.size()]
	_attack_index += 1
	_look_at_target(1.0)
	_set_state(State.TELEGRAPH)
	match attack_name:
		&"slam":
			_timer = SLAM_TELEGRAPH
		&"arm-wall":
			_timer = WALL_TELEGRAPH
		&"slam-plus":
			_timer = SLAM_PLUS_TELEGRAPH
		&"crumble-pulse":
			_timer = PULSE_TELEGRAPH
		&"rubble-spawn":
			_timer = SPAWN_TELEGRAPH
	_pop = 0.1
	_light_eyes(1.0)
	telegraph_started.emit(attack_name)


func _tick_telegraph(delta: float) -> void:
	_timer -= delta
	_look_at_target(delta)
	var span := maxf(_telegraph_span(), 0.01)
	var p := clampf(1.0 - _timer / span, 0.0, 1.0)
	# The wind-up is the fissures brightening and the body settling lower, which
	# is the only telegraph this body has room for.
	_dim_fissures(0.55 + 0.85 * p)
	_light_eyes(0.6 + 0.4 * p)
	_pop = 0.03 + 0.06 * p
	_apply_pop()
	if _timer <= 0.0:
		_fire()


func _telegraph_span() -> float:
	match attack_name:
		&"slam":
			return SLAM_TELEGRAPH
		&"arm-wall":
			return WALL_TELEGRAPH
		&"slam-plus":
			return SLAM_PLUS_TELEGRAPH
		&"crumble-pulse":
			return PULSE_TELEGRAPH
		&"rubble-spawn":
			return SPAWN_TELEGRAPH
	return 1.0


func _fire() -> void:
	attacked.emit(attack_name)
	match attack_name:
		&"slam":
			_quake(SLAM_DAMAGE, SLAM_RADIUS, SLAM_PUSH, 0.9)
			_pop = 0.18
			_set_state(State.RECOVER)
			_timer = SLAM_RECOVER
		&"arm-wall":
			_raise_wall()
			_pop = 0.12
			_set_state(State.RECOVER)
			_timer = WALL_RECOVER
		&"slam-plus":
			_quake(SLAM_PLUS_DAMAGE, SLAM_PLUS_RADIUS, SLAM_PUSH, 1.1)
			_pop = 0.2
			_set_state(State.RECOVER)
			_timer = SLAM_PLUS_RECOVER
		&"crumble-pulse":
			_quake(PULSE_DAMAGE, PULSE_RADIUS, PULSE_PUSH, 1.3)
			_pop = 0.24
			_set_state(State.RECOVER)
			_timer = PULSE_RECOVER
		&"rubble-spawn":
			_drop_fragments()
			_pop = 0.16
			_set_state(State.RECOVER)
			_timer = SPAWN_RECOVER


func _enter_phase_two() -> void:
	phase = 2
	_attack_index = 0
	# The arena quiets for one beat before the fissures surge back.
	_quiet = PHASE_QUIET
	_quiet_peak = _fissure_strength()
	_set_state(State.IDLE)
	_idle_left = IDLE_AGAIN
	_tremble = 0.6
	phase_changed.emit(2)


var _quiet_peak := 1.0


func _tick_phase_quiet(delta: float) -> void:
	_quiet = maxf(0.0, _quiet - delta)
	var t := 1.0 - _quiet / PHASE_QUIET
	if t < 0.5:
		_dim_fissures(_quiet_peak * (1.0 - t * 2.0 * 0.86))
	else:
		_dim_fissures(_quiet_peak * 0.14 + (_quiet_peak - 0.14) * (t - 0.5) * 2.0)
	if _quiet == 0.0:
		_dim_fissures(1.0)
		_light_eyes(1.0)
		_tremble = 0.25


# ------------------------------------------------------------------ attacks ---


## Shockwave: the ring runs out from his feet and the lane answers it.
func _quake(damage: float, radius: float, push: float, strength: float) -> void:
	_tremble = maxf(_tremble, strength)
	_ring_radius = radius
	_ring_time = 0.42
	_ring.visible = true
	_ring.global_position = Vector3(global_position.x, 0.1, global_position.z)
	_ring.scale = Vector3.ONE * 0.4
	if not _target_alive():
		return
	var to := target.global_position - global_position
	to.y = 0.0
	var away := to.normalized() if to.length() > 0.01 else Vector3.RIGHT
	if to.length() <= radius:
		_hit_player(damage, away * push)


## Arm Wall: five masses lifted out of the floor between him and the hunter, with
## the lane's own walls to walk around. They are solid, so the space really is
## restructured rather than painted.
func _raise_wall() -> void:
	_wall_x = global_position.x - WALL_DISTANCE
	var lane := 8.0
	var seg := 2.6
	var count := 5
	for i in count:
		var z := -lane + i * (seg + 0.35)
		if i == 0:
			z += WALL_GAP
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.name = "ArmWall%d" % i
		add_child(body)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(1.1, 2.4, seg)
		shape.shape = box
		shape.position.y = 1.2
		body.add_child(shape)
		var mesh := MeshInstance3D.new()
		var cube := BoxMesh.new()
		cube.size = Vector3(1.0, 2.4, seg - 0.1)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = PLATE
		cube.material = mat
		mesh.mesh = cube
		mesh.position.y = 1.2
		body.add_child(mesh)
		# A seam of him in every segment: it is lifted stone from his body, not
		# scenery.
		var seam := MeshInstance3D.new()
		var bar := BoxMesh.new()
		bar.size = Vector3(0.12, 1.9, 0.08)
		var seam_mat := StandardMaterial3D.new()
		seam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		seam_mat.albedo_color = FISSURE
		seam_mat.emission_enabled = true
		seam_mat.emission = FISSURE
		seam_mat.emission_energy_multiplier = 1.4
		bar.material = seam_mat
		seam.mesh = bar
		seam.position = Vector3(0.52, 1.3, 0.0)
		body.add_child(seam)
		body.global_position = Vector3(_wall_x, -2.6, z)
		_walls.append(body)
		var rise := body.create_tween()
		rise.tween_property(body, "global_position:y", 0.0, 0.32).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_tremble = maxf(_tremble, 0.28)
	# Standing in the stone as it comes up pushes the hunter back. The wall does
	# no damage: it is a hand on the chest, not a hit.
	if _target_alive():
		var to := target.global_position - global_position
		# The stone stands west of him, on the hunter's side, so the hunter is in
		# it when their x is WALL_DISTANCE behind his.
		if absf(to.x + WALL_DISTANCE) < 1.5 and absf(to.z) < 8.4:
			var away := to.normalized() if to.length() > 0.01 else Vector3.RIGHT
			_shove_player(away * WALL_PUSH)
	var fall := create_tween()
	fall.tween_interval(WALL_LIFE)
	fall.tween_callback(_fall_walls)


func _fall_walls() -> void:
	for wall in _walls:
		if is_instance_valid(wall):
			var drop := wall.create_tween()
			drop.tween_property(wall, "global_position:y", -2.8, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
			drop.tween_callback(wall.queue_free)
	_walls.clear()


## Rubble Spawn: pieces of the ruin fall on the hunter, one per beat.
func _drop_fragments() -> void:
	if not _target_alive():
		return
	var centre := target.global_position
	var offsets := [Vector3.ZERO, Vector3(1.9, 0.0, 1.5), Vector3(-1.7, 0.0, -1.4)]
	for index in SPAWN_COUNT:
		var offset: Vector3 = offsets[index % offsets.size()]
		var at := Vector3(centre.x + offset.x, 0.12, centre.z + offset.z)
		at.x = clampf(at.x, global_position.x - 14.0, global_position.x + 1.0)
		var stone := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.9, 0.9, 0.9)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = STONE
		box.material = mat
		stone.mesh = box
		stone.name = "Fragment%d" % index
		stone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		add_child(stone)
		stone.global_position = Vector3(at.x, 5.4, at.z)
		stone.rotation = Vector3(0.3 * index, 0.6 * index, 0.2 * index)
		_fragments.append(stone)
		var trip := stone.create_tween()
		trip.tween_property(stone, "global_position:y", at.y + 0.45, SPAWN_FALL * 0.82).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		trip.tween_callback(_land.bind(stone, at))
	_tremble = maxf(_tremble, 0.3)


func _land(stone: MeshInstance3D, at: Vector3) -> void:
	_tremble = maxf(_tremble, 0.4)
	if _target_alive():
		var gap := _flat_gap_between(target.global_position, at)
		if gap <= SPAWN_RADIUS:
			var away := (target.global_position - at)
			away.y = 0.0
			_hit_player(SPAWN_DAMAGE, away.normalized() * 1.6 if away.length() > 0.01 else Vector3.ZERO)
	stone.queue_free()
	_fragments.erase(stone)


func _flat_gap_between(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## A hand on the chest rather than a hit: the wall's push carries no damage.
func _shove_player(push: Vector3) -> void:
	if target == null or not _target_alive():
		return
	var health_node := target.get_node_or_null("Health") as Health
	if health_node == null or health_node.is_dead:
		return
	health_node.shove(push, self)
	shoves += 1


# --------------------------------------------------------------- presentation ---


func _look_at_target(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	var to := target.global_position - global_position
	to.y = 0.0
	if to.length() <= 0.01:
		return
	direction = to.normalized()
	# He is a wall: he does not turn on the spot, he shifts his weight toward the
	# hunter. A slow yaw of the whole mass reads as a body that has to be moved.
	var want := atan2(-direction.z, -direction.x)
	_rig.rotation.y = lerp_angle(_rig.rotation.y, clampf(want, -0.5, 0.5), clampf(delta * 2.2, 0.0, 1.0))


func _tick_tremble(delta: float) -> void:
	_tremble = maxf(0.0, _tremble - delta * 1.6)
	if _rig == null:
		return
	_rig.position.x = sin(_life * 61.0) * _tremble * 0.045


func _tick_ring(delta: float) -> void:
	if _ring_time <= 0.0:
		return
	_ring_time = maxf(0.0, _ring_time - delta)
	var t := 1.0 - _ring_time / 0.42
	var radius := maxf(0.4, _ring_radius * t)
	_ring.scale = Vector3(radius, 1.0, radius)
	if _ring_time == 0.0:
		_ring.visible = false


func _light_eyes(amount: float) -> void:
	for mat in _eye_mats:
		mat.emission_energy_multiplier = 0.4 + 2.6 * clampf(amount, 0.0, 1.0)
		mat.albedo_color = FISSURE.lerp(Color.WHITE, clampf(amount - 0.7, 0.0, 0.3))


func _dim_fissures(amount: float) -> void:
	for mat in _fissure_mats:
		mat.emission_energy_multiplier = 1.6 * clampf(amount, 0.0, 1.6)
		mat.albedo_color = FISSURE.lerp(FISSURE_DEEP, 1.0 - clampf(amount, 0.0, 1.0))


func _fissure_strength() -> float:
	if _fissure_mats.is_empty():
		return 1.0
	return clampf(_fissure_mats[0].emission_energy_multiplier / 1.6, 0.0, 1.6)


func _apply_pop() -> void:
	if _rig == null:
		return
	if _rig.position.y < 0.0:
		return
	_rig.position.y = absf(sin(_life * 0.7)) * 0.02 + _pop * 0.1


func _set_state(next: State) -> void:
	state = next
	state_time = 0.0


# ----------------------------------------------------------------- death -----


## He lowers like a building finishing a collapse. The fissures go out one at a
## time, outside in, and the deepest one holds longest. The dust settles for the
## first time in the zone.
func _on_died(_source: Node) -> void:
	if _dying:
		return
	_dying = true
	alive = false
	state = State.DEAD
	if shape:
		shape.set_deferred("disabled", true)
	_ring.visible = false
	for wall in _walls:
		if is_instance_valid(wall):
			wall.queue_free()
	_walls.clear()
	for stone in _fragments:
		if is_instance_valid(stone):
			stone.queue_free()
	_fragments.clear()
	if _dust:
		_dust.emitting = false
	# Outside in: the far seams go first, the deepest one at the centre last.
	var order := _fissures.size()
	for i in _fissures.size():
		var index := i
		var mat := _fissure_mats[index]
		var wait := 0.18 * float(index)
		var out := create_tween()
		out.tween_interval(wait)
		out.tween_property(mat, "emission_energy_multiplier", 0.0, 0.5)
		out.parallel().tween_property(mat, "albedo_color", Color("2b241f"), 0.5)
	for mat in _eye_mats:
		var out := create_tween()
		out.tween_interval(0.18 * float(order))
		out.tween_property(mat, "emission_energy_multiplier", 0.0, 0.7)
	# The mass settles: it does not fall, it stops holding itself up.
	var settle := create_tween()
	settle.tween_interval(0.3)
	settle.tween_property(_rig, "position:y", -1.35, 2.6).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	settle.parallel().tween_property(_rig, "rotation:z", 0.05, 2.6)


func dismiss() -> void:
	_restore_speed()
	alive = false
	state = State.DEAD
	_dying = true
	if _ring:
		_ring.visible = false
	if _rig:
		_rig.visible = false
	if shape:
		shape.set_deferred("disabled", true)
	for wall in _walls:
		if is_instance_valid(wall):
			wall.queue_free()
	_walls.clear()
