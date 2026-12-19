extends "res://city.gd"

## The Ruin Den: a collapse site the city was built over and never knew about.
## It keeps City Breach's camera, arrival framing and hit feedback — the fight is
## the same fight — and replaces its street with a tunnel of packed earth, red-gold
## fissures and almost no light.
##
## The design comes from `huntix-legacy/docs/zones/RUIN-DEN.md`, kept as written:
## dark grey and deep brown, red-gold fissures as the only real light, one cold
## work light that flickers, dust that never settles, and the ordinary things
## seven workers left behind — hard hats, a drill still in the wall, a work order
## on a clipboard, a sealed thermos, boot prints that only go one way. None of
## them are called out; they are there to be found.
##
## Chambers 1 to 3 and the boss chamber are `ruin_crossings.gd`, which also owns
## the doors between them.

## Palette, from the zone sheet in the legacy doc.
const EARTH := "2a2420"
const EARTH_DARK := "1c1815"
const STONE := "403a33"
const STONE_DARK := "2c2723"
const FISSURE := "ff7a3c"
const FISSURE_DEEP := "d94b1e"
const SHUTTER := "26211d"
const WORK_LIGHT := "dbe6f0"

## The layout comes from the zone's own spec, so the shape of the place is data:
## `res://zones/ruin-den.layout.json`. Everything in this file is placed against
## that layout rather than defining it.
const ZoneLayout = preload("res://zone_layout.gd")
const World = preload("res://world_state.gd")
var layout: Dictionary = {}
var sections: Array = []


## The section a point belongs to.
func section_at(x: float) -> Dictionary:
	for section in sections:
		if x >= float(section.x0) and x < float(section.x1):
			return section
	return sections[sections.size() - 1] if sections.size() > 0 else {}

var dust: CPUParticles3D
var work_light: OmniLight3D
## True while a scripted shot owns the camera, so the follow does not fight it.
var hold_camera := false
## The wall torches, so their flames can move and their light can breathe.
var torches: Array = []
## The way in and the way out. A run starts at a portal and ends at one; the second
## stays dark until the thing that holds the zone is dead.
var entry_portal: Node3D
var exit_portal: Node3D
var exit_open := false
var leaving := false
## The shared rig is orthographic: nothing converges and nothing near is bigger, so
## the tunnel's layers read as stacked cut-outs. This zone frames the same size in
## perspective instead — same pitch, same framing height, real depth — and the
## distance is derived from that height so the size the rig asks for is preserved.
const TUNNEL_FOV := 32.0
const TUNNEL_PITCH := 24.0
const LENS_FRAME := 10.6
var _flicker := 0.0
var _flicker_seed := 3.7


func _ready() -> void:
	# Same wiring as City Breach: the boss frames the camera, the hunter's boots
	# and hits feed the world's own feedback.
	$Stage.boss_started.connect(_frame_entrance)
	hunter.ground_contact.connect(surface_contact)
	hunter.get_node("Attack").hit_landed.connect(impact_fx)
	rng.seed = 41
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = TUNNEL_FOV
	var env := Environment.new()
	# "Almost no ambient light. Red-gold from fissures is the primary source."
	# The little that is here is cold, so the tunnel reads blue-grey and the
	# fissures are the only warm thing in frame.
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0a0908")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("4a5064")
	env.ambient_light_energy = 0.42
	env.fog_enabled = true
	env.fog_light_color = Color("241d1a")
	env.fog_light_energy = 0.7
	env.fog_density = 0.03
	# Post. The project runs the Compatibility renderer on desktop and mobile. Glow's
	# intensity and bloom, SSAO, tonemapping and the colour grade all render there;
	# glow strength and the glow blend mode are Forward+ only and are left out
	# rather than set and silently ignored.
	env.ssao_enabled = true
	env.ssao_radius = 1.8
	env.ssao_intensity = 2.6
	env.glow_enabled = true
	env.glow_intensity = 1.0
	env.glow_bloom = 0.14
	env.glow_hdr_threshold = 0.82
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.34
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.06
	env.adjustment_contrast = 1.02
	camera.environment = env
	layout = ZoneLayout.load_spec("ruin-den")
	sections = ZoneLayout.sections(layout)
	_build_tunnel()
	_build_portals()
	_build_backdrop_layer()
	$Stage.finished.connect(_on_run_finished)
	add_child(preload("res://ruin_crossings.gd").new())
	contact_shadow()
	add_child(dust)

func _build_tunnel() -> void:
	# One continuous floor of packed earth, from the shaft mouth to the chamber
	# where the far wall stops being a wall.
	# The slab reaches past SOUTH, which runs to 18.1 in the first chamber: the
	# hunter and the shot that spawns behind him both stand on that floor.
	# The shell is the layout's: one floor, one wall line and one roof per section.
	ZoneLayout.shell(layout, block, {"earth": EARTH, "earth_dark": EARTH_DARK, "stone": STONE})
	# ...and so is the ground he stands on. One collider per section at that
	# section's own level, so a step down into the wet stretch is a step and not a
	# hunter standing above his own feet.
	for section in sections:
		var body := StaticBody3D.new()
		body.name = "Floor_%s" % section.name
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(section.x1 - section.x0, 0.4, section.south - section.north + 2.4)
		shape.shape = box
		body.add_child(shape)
		body.position = Vector3((section.x0 + section.x1) * 0.5, section.threshold - 0.2,
			(section.north + section.south) * 0.5)
		add_child(body)
	# Cracked stone plates on top, so the floor is not one flat colour.
	for i in 70:
		var at := Vector3(rng.randf_range(-17.5, 125.5), 0.004, rng.randf_range(-9.4, 17.4))
		var plate = block(at, Vector3(rng.randf_range(1.2, 2.8), 0.012, rng.randf_range(0.9, 2.2)), "332d26")
		plate.rotation.y = rng.randf_range(-0.4, 0.4)
	# Red-gold fissures running like veins through the floor: the zone's only
	# real light, and the thing the boss is made of.
	for i in 14:
		var x := rng.randf_range(-16.0, 124.0)
		var z := rng.randf_range(-8.0, 16.0)
		var run := rng.randf_range(3.0, 11.0)
		for step in int(run / 0.9):
			var wobble := rng.randf_range(-0.16, 0.16)
			var strip = block(Vector3(x + step * 0.9, 0.035, z + wobble),
				Vector3(1.02, 0.012, rng.randf_range(0.05, 0.11)),
				FISSURE if step % 5 else FISSURE_DEEP, true)
			strip.rotation.y = rng.randf_range(-0.12, 0.12)
	# The lane itself: a worn, flatter path where everything walks, with grit
	# kicked to its edges. It is the only part of the floor that is not random.
	var path = block(Vector3(54, 0.03, 1.4), Vector3(146, 0.02, 3.6), "241e19")
	path.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 120:
		var side := -1.0 if i % 2 == 0 else 1.0
		var grit := Vector3(rng.randf_range(-18.0, 126.0), 0.05, 1.4 + side * rng.randf_range(1.8, 3.0))
		block(grit, Vector3(rng.randf_range(0.14, 0.5), 0.05, rng.randf_range(0.12, 0.42)), "1b1713")
	# Midground: broken columns standing in the lane's shoulders, close enough to
	# pass between the camera and the wall. This is what makes the tunnel have a
	# middle distance instead of a floor and a backdrop. They stay behind z -4.1,
	# the hunter's own north limit, so no one walks through a column.
	for i in 40:
		var at := Vector3(rng.randf_range(-18.0, 126.0), 0.0, rng.randf_range(-7.0, -4.7))
		var tall := rng.randf_range(1.4, 5.2)
		block(Vector3(at.x, tall * 0.5, at.z), Vector3(rng.randf_range(0.5, 1.1), tall, rng.randf_range(0.5, 1.1)), STONE_DARK)
		if i % 4 == 0:
			var cap: MeshInstance3D = block(Vector3(at.x, tall + 0.18, at.z), Vector3(1.3, 0.3, 1.3), EARTH)
			cap.rotation.y = rng.randf_range(0.0, TAU)
	# Foreground: the shoulder nearest the camera, low and ragged, which gives the
	# frame a near edge to look past.
	for i in 54:
		var near := Vector3(rng.randf_range(-18.0, 126.0), 0.0, rng.randf_range(11.6, 16.4))
		var size := Vector3(rng.randf_range(0.7, 2.4), rng.randf_range(0.22, 0.66), rng.randf_range(0.6, 1.8))
		var rock = block(Vector3(near.x, size.y * 0.5 - 0.05, near.z), size, "191512")
		rock.rotation.y = rng.randf_range(0.0, TAU)
		rock.rotation.x = rng.randf_range(-0.12, 0.12)
	# Near silhouettes: the things the camera passes. Standing beams and hanging
	# stone between the lens and the fight, so the tunnel keeps crossing in front of
	# the hunter instead of lying flat behind him. Big and sparse: one of these takes
	# a third of the frame as it goes by, and then there is tunnel again.
	for i in 9:
		var sx := -12.0 + i * 16.0
		var stub = block(Vector3(sx, 1.9, 15.6 + float(i % 3) * 0.4),
			Vector3(1.5 + float(i % 3) * 0.5, 3.8 + float(i % 4) * 0.3, 1.1), "120f0c")
		stub.rotation.z = 0.05 * float(i % 3)
		var cap = block(Vector3(sx + 0.2, 4.1 + float(i % 4) * 0.3, 15.6),
			Vector3(1.9, 0.5, 1.3), "0d0b09")
		cap.rotation.z = 0.03 * float(i % 2)
	# Hanging from the roof into the top of frame: cable bundles, a stalled pipe and
	# timber, close enough that they pass over the hunter's head as he runs.
	for i in 8:
		var hx := -10.0 + i * 17.0
		var drop: MeshInstance3D = block(Vector3(hx, 7.4 - float(i % 3) * 0.4, 10.6 + float(i % 2) * 0.8),
			Vector3(0.16, 2.6, 0.16), "141110")
		drop.name = "Hanging%d" % i
		if i % 3 == 0:
			var pipe = block(Vector3(hx + 0.5, 6.6, 10.4), Vector3(0.34, 0.34, 2.2), "3a332b")
			pipe.rotation.x = 0.12
		if i % 4 == 1:
			block(Vector3(hx - 0.6, 6.9, 10.2), Vector3(1.6, 0.14, 0.2), "3a2f24")
	# The roof itself, close to the camera, so the top of the frame is ceiling and
	# not void.
	block(Vector3(54.0, 9.2, 10.5), Vector3(150.0, 0.5, 7.0), "0c0a08")
	block(Vector3(54.0, 8.6, 8.0), Vector3(150.0, 0.4, 0.6), "100d0a")
	# North wall of the tunnel: panels at slightly different depths rather than one
	# plane, so the light has something to catch and the side of the tunnel recedes.
	var panel := 0
	var x := -19.0
	while x < 127.0:
		var wide := 5.4 + rng.randf_range(-1.6, 2.4)
		var wall_line := float(section_at(x + wide * 0.5).north)
		var depth := wall_line - rng.randf_range(0.2, 1.3)
		block(Vector3(x + wide * 0.5, 4.2, depth), Vector3(wide - 0.12, 8.4, 0.7), SHUTTER)
		# A recess between panels: the wall's own shadow line.
		block(Vector3(x + wide, 4.2, depth - 0.35), Vector3(0.16, 8.4, 0.5), "100d0b")
		if panel % 3 == 0:
			block(Vector3(x + wide * 0.5, 0.5, depth + 0.5), Vector3(wide - 0.6, 1.0, 0.5), EARTH_DARK)
			block(Vector3(x + wide * 0.5, 2.1, depth + 0.42), Vector3(wide * 0.4, 0.12, 0.2), "241d18")
		x += wide
		panel += 1
	# The wall gives onto the lane with a skirting of fallen stone, so the join
	# between wall and floor is not a straight line.
	for i in 60:
		var at := Vector3(rng.randf_range(-18.0, 126.0), 0.12, rng.randf_range(-9.6, -7.2))
		block(at, Vector3(rng.randf_range(0.5, 1.6), rng.randf_range(0.18, 0.62), rng.randf_range(0.4, 1.1)), STONE)
	# The roof stays out of frame: the camera looks into the tunnel from the
	# south, so a ceiling slab would fill the top of the screen. What reads as a
	# roof is the dark above the wall and the beams hanging off it.
	for i in 40:
		var beam_x := -16.0 + i * 3.6
		block(Vector3(beam_x, 6.2, -8.6), Vector3(0.34, 1.2, 4.2), STONE)
		block(Vector3(beam_x, 6.9, -9.6), Vector3(0.5, 1.4, 1.0), EARTH_DARK)
	for i in 26:
		block(Vector3(-16.0 + i * 5.6, 7.4, -10.6), Vector3(5.4, 0.4, 1.6), EARTH_DARK)
	# Rusted conduit along the north wall, with the brackets that held it.
	for i in 60:
		var cx := -17.0 + i * 2.4
		block(Vector3(cx, 3.1, -9.9), Vector3(2.4, 0.16, 0.16), "5d4a38")
		if i % 4 == 0:
			block(Vector3(cx, 3.1, -9.66), Vector3(0.12, 0.42, 0.3), "3d3228")
	# The shaft the hunters come down through, above the entrance.
	block(Vector3(-14.0, 7.2, 1.0), Vector3(3.6, 1.4, 3.6), SHUTTER)
	block(Vector3(-14.0, 8.1, 1.0), Vector3(2.6, 0.9, 2.6), "0d0b0a", true)
	for i in 6:
		block(Vector3(-15.4 + i * 0.55, 6.4, -0.5), Vector3(0.18, 2.4, 0.18), STONE)
	# Far red glow: the depth the fight keeps pushing into.
	var glow = block(Vector3(126.0, 3.0, 0.0), Vector3(0.4, 5.0, 20.0), FISSURE_DEEP, true)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_build_landmarks()
	_build_history()
	_build_light()

## The painted backdrop, if the zone has one. Art comes from Flow, so the zone
## never invents it: the spec names the file, and until that file is in the project
## the zone simply has no backdrop — which is honest about what is missing rather
## than filling the frame with generated stand-ins.
var backdrop_layer: Sprite3D


func _build_backdrop_layer() -> void:
	var spec: Dictionary = layout.get("backdrop", {})
	if spec.is_empty():
		return
	var path := str(spec.get("texture", ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return
	backdrop_layer = Sprite3D.new()
	backdrop_layer.name = "Backdrop"
	backdrop_layer.texture = load(path)
	backdrop_layer.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	backdrop_layer.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(backdrop_layer)
	_sync_backdrop()


## Sized for the perspective lens: the painted plane is put at the spec's depth and
## scaled to fill the frame there, with the spec's own parallax factor.
func _sync_backdrop() -> void:
	if backdrop_layer == null:
		return
	var spec: Dictionary = layout.get("backdrop", {})
	var plane_z := float(spec.get("plane_z", -52.0))
	var parallax := float(spec.get("parallax", 0.12))
	var fwd := -camera.global_transform.basis.z
	var travel := (plane_z - camera.position.z) / minf(fwd.z, -0.001)
	var horizon := camera.position + fwd * travel
	var visible_h := 2.0 * absf(travel) * tan(deg_to_rad(TUNNEL_FOV) * 0.5)
	var tex_h := float(maxi(backdrop_layer.texture.get_height(), 1))
	backdrop_layer.pixel_size = maxf(visible_h * 1.15 / tex_h, 0.001)
	backdrop_layer.position = Vector3(camera.position.x * parallax, horizon.y, plane_z)


## A portal: a ring of stone with the world's light inside it. The entrance is
## open because the hunter came through it; the exit is shut until the zone is
## cleared, and then it is the only way out that matters.
func _portal(at: Vector3, open: bool) -> Node3D:
	var root := Node3D.new()
	root.position = at
	add_child(root)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.05
	torus.outer_radius = 1.55
	torus.rings = 20
	torus.ring_segments = 10
	var stone := StandardMaterial3D.new()
	stone.albedo_color = Color("3a332b")
	stone.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	stone.rim_enabled = true
	stone.rim = 0.5
	torus.material = stone
	ring.mesh = torus
	ring.name = "Ring"
	root.add_child(ring)
	var face := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.04
	disc.radial_segments = 24
	var veil := StandardMaterial3D.new()
	veil.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	veil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	veil.cull_mode = BaseMaterial3D.CULL_DISABLED
	veil.albedo_color = Color(0.24, 0.13, 0.33, 0.5) if open else Color(0.06, 0.05, 0.06, 0.26)
	disc.material = veil
	face.mesh = disc
	face.rotation.x = PI * 0.5
	face.name = "Veil"
	root.add_child(face)
	var glow := OmniLight3D.new()
	glow.name = "Glow"
	glow.light_color = Color("b07ae0") if open else Color("3a3138")
	glow.light_energy = 2.4 if open else 0.25
	glow.omni_range = 7.5
	glow.omni_attenuation = 1.8
	glow.position = Vector3(0, 0, 0.6)
	root.add_child(glow)
	return root


func _build_portals() -> void:
	var first: Dictionary = sections[0]
	var last: Dictionary = sections[sections.size() - 1]
	entry_portal = _portal(Vector3(float(first.x0) + 6.0, 1.5, 1.2), true)
	entry_portal.name = "EntryPortal"
	exit_portal = _portal(Vector3(float(last.x1) - 5.0, 1.5, 0.0), false)
	exit_portal.name = "ExitPortal"


## The zone is cleared: the way out opens.
func _on_run_finished(won: bool) -> void:
	if not won or exit_open:
		return
	exit_open = true
	for child in exit_portal.get_children():
		if child is OmniLight3D:
			(child as OmniLight3D).light_energy = 2.6
			(child as OmniLight3D).light_color = Color("b07ae0")
		elif child is MeshInstance3D and child.name == "Veil":
			var mat := ((child as MeshInstance3D).mesh as CylinderMesh).material as StandardMaterial3D
			mat.albedo_color = Color(0.42, 0.24, 0.55, 0.55)


## Walk into the open portal and the run is over: the zone is recorded as cleared,
## which is what the world remembers of it.
func _leave_through_portal() -> void:
	if leaving:
		return
	leaving = true
	World.record_clear($Stage.zone)
	var state := get_node_or_null("/root/GameState")
	if state != null and state.has_method("quit_to_title"):
		state.quit_to_title()


## The ordinary things seven workers left behind. Placed where a player walking
## the zone passes them, never labelled.
func _build_landmarks() -> void:
	# The work order, on the right-hand wall at the entrance: readable if you stop.
	var wall_x := -8.6
	var clipboard = block(Vector3(wall_x, 1.62, -9.4), Vector3(0.34, 0.44, 0.04), "e5e3d2")
	clipboard.name = "WorkOrder"
	clipboard.rotation.z = 0.16
	block(Vector3(wall_x, 1.86, -9.38), Vector3(0.16, 0.06, 0.06), "2b2823")
	var words := Label3D.new()
	words.text = "WORK ORDER 07:00\nCREW 07\nUTILITY RUN 14-B"
	words.font_size = 24
	words.pixel_size = 0.0022
	words.position = Vector3(wall_x, 1.62, -9.33)
	words.modulate = Color("2a2622")
	words.outline_size = 0
	add_child(words)
	# Three hard hats, standard issue, one cracked across the crown.
	for i in 3:
		var at := Vector3(-11.6 + i * 9.4, 0.06, 4.2 - i * 1.5)
		_hat(at, i == 1)
	# The drill, bit still inside the wall.
	var drill_x := 21.0
	var body = block(Vector3(drill_x, 0.72, -8.9), Vector3(0.42, 0.36, 0.62), "6b5a46")
	body.name = "Drill"
	body.rotation.z = -0.12
	block(Vector3(drill_x + 0.02, 1.02, -8.9), Vector3(0.3, 0.22, 0.3), "8a7355")
	var bit = block(Vector3(drill_x, 0.7, -9.6), Vector3(0.1, 0.1, 0.9), "b8b2a4")
	bit.rotation.x = 0.06
	block(Vector3(drill_x + 0.4, 0.62, -8.62), Vector3(0.08, 0.5, 0.08), "4a4038")
	# The spoil the bit threw back before the wall closed on it.
	for i in 7:
		var spoil := Vector3(drill_x + rng.randf_range(-1.6, 1.8), 0.09, rng.randf_range(-8.6, -6.4))
		var chip = block(spoil, Vector3(rng.randf_range(0.2, 0.6), rng.randf_range(0.14, 0.3), rng.randf_range(0.2, 0.5)), STONE)
		chip.rotation.y = rng.randf_range(0.0, TAU)
	# The thermos on a shelf of stone that was not there before.
	block(Vector3(45.0, 0.62, -7.4), Vector3(1.1, 0.2, 0.7), STONE)
	block(Vector3(45.0, 0.86, -7.4), Vector3(0.16, 0.3, 0.16), "7d8b7a").name = "Thermos"
	block(Vector3(45.0, 1.02, -7.4), Vector3(0.13, 0.05, 0.13), "c9cbb8")
	# Boot prints going in. None coming back.
	for i in 11:
		var print_at := Vector3(-12.0 + i * 1.05, 0.025, 2.2 - i * 0.28)
		var mark = block(print_at, Vector3(0.22, 0.012, 0.4), "3a3228")
		mark.name = "BootPrint%d" % i
		mark.rotation.y = 0.12 * (-1 if i % 2 else 1)

## The history of the collapse, built into the tunnel so the place has a past
## rather than a set of props. All of it is out of the legacy sheets, which say the
## cavity was there for generations, that a crew cut into it, that some died in the
## first breach, some in the sealing attempts and some in the years after, that the
## site was sealed at surface level and the project rerouted, and that nobody above
## thought about it again.
##
## Read west to east, the tunnel is that history in order: a working utility run,
## the plug they poured and gave up on, and then stone no tool has touched since.
func _build_history() -> void:
	# ------------------------------------------------------------------ age one
	# The run as it was before the collapse: brick coursing, hangers, a junction
	# box, and the access door the crew came through.
	for row in 7:
		var y := 0.34 + row * 0.36
		var offset := 0.0 if row % 2 == 0 else 0.46
		var x := -18.0 + offset
		while x < 20.0:
			var brick = block(Vector3(x, y, -10.35), Vector3(0.92, 0.3, 0.18), "5a4034" if row % 3 else "63483a")
			brick.rotation.y = rng.randf_range(-0.02, 0.02)
			x += 0.95
	# The run's conduit, still hanging off the coursing.
	block(Vector3(3.0, 2.9, -10.1), Vector3(38.0, 0.14, 0.14), "5d4a38")
	for i in 9:
		block(Vector3(-14.0 + i * 4.2, 2.9, -10.0), Vector3(0.1, 0.4, 0.26), "3d3228")
	# A junction box with its door hanging open on one hinge.
	var jb = block(Vector3(6.0, 2.5, -10.05), Vector3(0.62, 0.8, 0.3), "55574e")
	jb.name = "JunctionBox"
	block(Vector3(6.0, 2.5, -9.86), Vector3(0.56, 0.72, 0.04), "2a2c26")
	var door_panel = block(Vector3(6.44, 2.4, -9.72), Vector3(0.06, 0.74, 0.5), "4a4c44")
	door_panel.rotation.z = 0.34
	# A cable tray over the conduit, carrying the run's bundles, with droppers
	# down into the boxes: this stretch was a working installation, not a ruin.
	block(Vector3(2.0, 3.62, -10.0), Vector3(40.0, 0.1, 0.6), "4a4c44")
	for i in 10:
		block(Vector3(-16.0 + i * 4.0, 3.36, -9.92), Vector3(0.08, 0.5, 0.08), "3d3228")
	for i in 4:
		block(Vector3(2.0, 3.7, -10.12 + i * 0.12), Vector3(38.0, 0.07, 0.07), "2b2a26")
	# Two service tubes over the run, one still working. A place that was powered
	# looks different from a place that was not, and this is the difference.
	for i in 2:
		var tube_x := 1.5 + i * 14.0
		block(Vector3(tube_x, 5.5, -9.7), Vector3(2.4, 0.16, 0.34), "1a1714")
		block(Vector3(tube_x, 5.36, -9.68), Vector3(2.2, 0.1, 0.26), "dbe6f0", true)
		if i == 0:
			var run_light := OmniLight3D.new()
			run_light.name = "RunLight"
			run_light.light_color = Color("d3e2f2")
			run_light.light_energy = 1.5
			run_light.omni_range = 8.5
			run_light.omni_attenuation = 1.8
			run_light.position = Vector3(tube_x, 4.9, -8.4)
			add_child(run_light)
		else:
			# The second one is dead and hanging by one end: the run stopped being
			# maintained long before the collapse finished it.
			block(Vector3(tube_x + 0.7, 5.5, -9.7), Vector3(1.0, 0.14, 0.3), "14110f")
	# The board's own kit: a fire point by the door and the numbers over the box.
	block(Vector3(11.2, 1.4, -9.86), Vector3(0.3, 0.6, 0.24), "7a2f24")
	block(Vector3(11.2, 1.72, -9.8), Vector3(0.22, 0.12, 0.18), "141210")
	var point := Label3D.new()
	point.text = "14-B"
	point.font_size = 28
	point.pixel_size = 0.0026
	point.position = Vector3(6.0, 3.16, -9.84)
	point.modulate = Color("cfd4c4")
	point.outline_size = 0
	add_child(point)
	# The access door, warped open and never closed again.
	for side in [-1.0, 1.0]:
		block(Vector3(14.0, 1.3, -10.0 + side * 0.86), Vector3(0.16, 2.6, 0.14), "3a3c34")
	var leaf = block(Vector3(13.72, 1.3, -9.1), Vector3(0.1, 2.4, 1.6), "45473e")
	leaf.name = "AccessDoor"
	leaf.rotation.y = 0.42
	# ------------------------------------------------------------- age two: the seal
	# They poured a plug across the tunnel and stopped halfway up.
	var plug := Node3D.new()
	plug.name = "SealingPlug"
	add_child(plug)
	# Two masses and a lintel over the gap between them. It is a plug they got most
	# of the way across and then left: the north side is poured to the roof, the
	# south side is only waist high, and the lane passes through the opening they
	# were still closing when the ground answered. A wall across the walk would be
	# one the hunter walked through, which is worse than one he walks past.
	block_mesh(plug, Vector3(28.0, 1.9, -5.5), Vector3(2.2, 3.8, 9.0), "575247")
	block_mesh(plug, Vector3(28.0, 0.75, 7.5), Vector3(2.2, 1.5, 5.0), "575247")
	block_mesh(plug, Vector3(28.0, 3.45, 2.0), Vector3(2.2, 1.1, 6.0), "575247")
	block_mesh(plug, Vector3(28.0, 3.86, -5.5), Vector3(2.4, 0.24, 9.2), "635e52")
	block_mesh(plug, Vector3(28.0, 1.56, 7.5), Vector3(2.4, 0.2, 5.1), "635e52")
	# Formwork boards still nailed to the face, and the gap they never closed.
	for i in 6:
		var board_z := -9.0 + i * 2.6
		if board_z > -1.6 and board_z < 4.4:
			continue
		var plank = block_mesh(plug, Vector3(26.82, 0.5 + (i % 5) * 0.62, board_z),
			Vector3(0.12, 0.5, 2.4), "4a3f31")
		plank.rotation.x = rng.randf_range(-0.03, 0.03)
	for i in 3:
		block_mesh(plug, Vector3(26.8, 4.2 + i * 0.34, -5.5), Vector3(0.16, 0.3, 8.0 - i * 1.4), "3a3228")
	# Hard-set bags of cement, slumped where they were dropped.
	for i in 4:
		var bag_at := Vector3(25.4 + i * 0.7, 0.16, 4.4 - i * 0.9)
		var bag = block(bag_at, Vector3(0.72, 0.32, 0.44), "6f6552")
		bag.rotation.y = rng.randf_range(0.2, 0.9)
		bag.name = "CementBag%d" % i
	# The debris field. The plug is a wall across the tunnel, but walking east the
	# camera looks north: whatever stands on the wall reads at the edge of frame.
	# What the player meets is the ground in front of it — planks off the formwork,
	# spilled bags, the barrows they were moving — laid where he walks, not beside
	# him.
	for i in 5:
		var plank_at := Vector3(24.2 + i * 0.72, 0.09, 1.6 + (i % 3) * 0.85)
		var board = block(plank_at, Vector3(1.9, 0.07, 0.42), "4a3f31")
		board.rotation.y = 0.35 * (i % 2) - 0.1
	for i in 3:
		var lump = block(Vector3(25.1 + i * 0.62, 0.14, 3.4 - i * 0.5),
			Vector3(0.7, 0.28, 0.42), "6f6552")
		lump.rotation.y = 0.4 + i * 0.3
		lump.name = "LaneCementBag%d" % i
	# A barrow on its side, wheel still on.
	var barrow = block(Vector3(26.2, 0.34, 2.4), Vector3(1.2, 0.5, 0.7), "5d5a4e")
	barrow.rotation.z = 0.9
	barrow.rotation.y = 0.4
	barrow.name = "Barrow"
	block(Vector3(26.9, 0.22, 2.2), Vector3(0.36, 0.36, 0.12), "2b2a26")
	# The mix they were pouring when they stopped, set in the barrow's tray.
	block(Vector3(25.9, 0.42, 2.5), Vector3(0.8, 0.12, 0.5), "7b776c")
	# A scaffold, a plank, and the hand pump the last shift left on it.
	for side in [-1.0, 0.0, 1.0]:
		block(Vector3(23.6 + side * 0.8, 1.5, -3.2 + side * 2.4), Vector3(0.12, 3.0, 0.12), "4c4238")
	block(Vector3(23.6, 2.1, -1.0), Vector3(2.0, 0.1, 3.4), "5a4c3c")
	var pump = block(Vector3(23.4, 2.5, -1.2), Vector3(0.5, 0.7, 0.4), "3f3a32")
	pump.name = "HandPump"
	block(Vector3(23.4, 3.1, -1.2), Vector3(0.1, 0.6, 0.1), "2f2b25")
	# The lamp the sealing shift hung on the scaffold and never came back for. It
	# is the only light in this stretch of tunnel, and it is still working.
	var seal_lamp := OmniLight3D.new()
	seal_lamp.name = "SealLamp"
	seal_lamp.light_color = Color("ffd9a8")
	seal_lamp.light_energy = 3.4
	seal_lamp.omni_range = 9.5
	seal_lamp.omni_attenuation = 1.7
	seal_lamp.position = Vector3(24.6, 3.2, -1.0)
	add_child(seal_lamp)
	block(Vector3(23.6, 3.2, -1.0), Vector3(0.34, 0.24, 0.3), "2a2620")
	block(Vector3(23.6, 3.06, -1.0), Vector3(0.26, 0.06, 0.22), "ffe2b8", true)
	# The hand lamp by the access door: the crew's, dropped and still lit.
	var door_lamp := OmniLight3D.new()
	door_lamp.name = "DoorLamp"
	door_lamp.light_color = Color("ffb87a")
	door_lamp.light_energy = 1.9
	door_lamp.omni_range = 7.0
	door_lamp.omni_attenuation = 2.0
	door_lamp.position = Vector3(12.4, 0.6, -9.0)
	add_child(door_lamp)
	var torch = block(Vector3(12.2, 0.12, -8.8), Vector3(0.34, 0.2, 0.2), "3d3a33")
	torch.rotation.z = 0.5
	block(Vector3(12.2, 0.2, -8.8), Vector3(0.16, 0.06, 0.16), "ffe0ad", true)
	# Chalk, still legible on the plug: the run number they were working.
	var chalk := Label3D.new()
	chalk.text = "14-B\nSEAL 2"
	chalk.font_size = 40
	chalk.pixel_size = 0.0028
	chalk.position = Vector3(26.7, 2.7, 2.2)
	chalk.rotation.y = -PI * 0.5
	chalk.modulate = Color("d9d2bd")
	add_child(chalk)
	# --------------------------------------------------- age three: the years after
	# Mineral seepage under the seeping cracks: water came through long before
	# anything else did, and it is still coming through.
	for i in 26:
		var stain_x := rng.randf_range(30.0, 124.0)
		var stain_len := rng.randf_range(0.5, 2.6)
		var stain = block(Vector3(stain_x, 1.6 - stain_len * 0.5, -10.2),
			Vector3(rng.randf_range(0.12, 0.4), stain_len, 0.06), "8a7c6b")
		stain.rotation.z = rng.randf_range(-0.04, 0.04)
	for i in 18:
		var drift_at := Vector3(rng.randf_range(-16.0, 124.0), 0.12, rng.randf_range(-9.4, -8.2))
		var drift = block(drift_at, Vector3(rng.randf_range(1.4, 3.6), rng.randf_range(0.14, 0.3), rng.randf_range(0.5, 1.1)), "252119")
		drift.rotation.y = rng.randf_range(-0.2, 0.2)
	# The ladder up the shaft, rusted and short of the top.
	for i in 7:
		block(Vector3(-13.4, 1.0 + i * 0.46, 0.2), Vector3(0.12, 0.06, 0.5), "4a3a2c")
	for side in [-1.0, 1.0]:
		block(Vector3(-13.4, 2.4, 0.2 + side * 0.26), Vector3(0.1, 3.0, 0.1), "3c2f24")
	# ------------------------------------------------- the second set of prints
	# The crew's own tracks now carry on to the drill. A second line comes in
	# after them, stops short and turns back out: the ones who came to get them.
	for i in 21:
		var crew_at := Vector3(-1.2 + i * 1.05, 0.03, 1.4 - i * 0.16)
		var crew_print = block(crew_at, Vector3(0.22, 0.012, 0.4), "3a3228")
		crew_print.name = "CrewPrint%d" % i
		crew_print.rotation.y = 0.1 * (-1 if i % 2 else 1)
	var rescue := Node3D.new()
	rescue.name = "RescuePrints"
	add_child(rescue)
	for i in 13:
		var res_at := Vector3(-11.4 + i * 0.92, 0.035, 5.4 - i * 0.1)
		var res_print = block_mesh(rescue, res_at, Vector3(0.2, 0.012, 0.36), "443a2e")
		res_print.name = "RescuePrint%d" % i
		res_print.rotation.y = 0.16 * (-1 if i % 2 else 1)
	# The lamp the rescue party carried in and dropped when the tunnel took them.
	# It is why their tracks are the only ones a player can read at this end.
	var rescue_lamp := OmniLight3D.new()
	rescue_lamp.name = "RescueLamp"
	rescue_lamp.light_color = Color("ffd0a0")
	rescue_lamp.light_energy = 1.7
	rescue_lamp.omni_range = 6.4
	rescue_lamp.omni_attenuation = 2.0
	rescue_lamp.position = Vector3(-2.4, 0.5, 4.8)
	add_child(rescue_lamp)
	var dropped = block(Vector3(-2.6, 0.1, 5.0), Vector3(0.3, 0.18, 0.2), "3d3a33")
	dropped.rotation.z = 0.62
	dropped.name = "RescueTorch"
	block(Vector3(-2.5, 0.18, 4.9), Vector3(0.14, 0.05, 0.14), "ffe0ad", true)
	# Two more helmets beside the rescue line's end: theirs, not the crew's, and
	# never collected.
	for i in 2:
		var hat_at := Vector3(-0.6 + i * 1.4, 0.06, 4.9 - i * 0.7)
		_hat(hat_at, i == 1, "RescueHat")
	# ------------------------------------------------------ the city, unaware
	# One hairline crack in the roof, and a cold slice of daylight that has been
	# falling into the dark for decades.
	var crack := Node3D.new()
	crack.name = "DaylightCrack"
	add_child(crack)
	block_mesh(crack, Vector3(64.0, 8.4, -8.6), Vector3(0.5, 0.1, 3.4), "0a0908")
	# The shaft itself. This renderer has no volumetric fog, so the light is built
	# as three nested frustums: wide and faint at the outside, narrow and brighter
	# in the core, tapering as they fall. Overlapping alphas are kept low so the
	# sorting never reads as a pane of glass.
	for i in 3:
		var shaft_mat := StandardMaterial3D.new()
		shaft_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		shaft_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		shaft_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		shaft_mat.albedo_color = Color(0.62, 0.72, 0.82, 0.09 - 0.026 * i)
		var beam := MeshInstance3D.new()
		beam.name = "DaylightShaft%d" % i
		var cone := CylinderMesh.new()
		cone.top_radius = 0.18 + 0.16 * i
		cone.bottom_radius = 0.55 + 0.42 * i
		cone.height = 8.2
		cone.radial_segments = 10
		cone.rings = 1
		cone.material = shaft_mat
		beam.mesh = cone
		beam.position = Vector3(64.0, 4.2, -8.4)
		beam.rotation.x = 0.06
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		crack.add_child(beam)
	var day := OmniLight3D.new()
	day.light_color = Color("a9c3d8")
	day.light_energy = 1.1
	day.omni_range = 6.0
	day.omni_attenuation = 2.0
	day.position = Vector3(64.0, 0.6, -7.0)
	crack.add_child(day)
	# A floor drain still working: the city's water has to go somewhere.
	var drain := Node3D.new()
	drain.name = "Drain"
	add_child(drain)
	block_mesh(drain, Vector3(86.0, 0.04, -6.2), Vector3(1.2, 0.06, 1.2), "2b2c28")
	for i in 5:
		block_mesh(drain, Vector3(86.0, 0.09, -6.7 + i * 0.25), Vector3(1.0, 0.04, 0.06), "141511")
	var puddle = block_mesh(drain, Vector3(86.0, 0.02, -5.4), Vector3(1.9, 0.02, 1.1), "1d2429")
	puddle.name = "DrainPuddle"
	var drip := CPUParticles3D.new()
	drip.name = "Drip"
	drip.amount = 6
	drip.lifetime = 1.4
	drip.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	drip.emission_sphere_radius = 0.12
	drip.position = Vector3(86.0, 4.4, -6.2)
	drip.direction = Vector3(0.0, -1.0, 0.0)
	drip.spread = 2.0
	drip.gravity = Vector3(0.0, -9.8, 0.0)
	drip.initial_velocity_min = 0.1
	drip.initial_velocity_max = 0.4
	drip.scale_amount_min = 0.3
	drip.scale_amount_max = 0.6
	drip.use_fixed_seed = true
	drip.seed = 11
	var drop := QuadMesh.new()
	drop.size = Vector2(0.05, 0.16)
	var drop_mat := StandardMaterial3D.new()
	drop_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	drop_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	drop_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	drop_mat.albedo_color = Color(0.55, 0.68, 0.78, 0.5)
	drop.material = drop_mat
	drip.mesh = drop
	drip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	drain.add_child(drip)
	# The water comes down a shaft from the street, and a little of the street's
	# light comes with it. Without it the grate is a shape in the dark.
	var shaft := OmniLight3D.new()
	shaft.name = "DrainShaft"
	shaft.light_color = Color("9fb8cc")
	shaft.light_energy = 1.3
	shaft.omni_range = 5.6
	shaft.omni_attenuation = 1.9
	shaft.position = Vector3(86.0, 3.4, -6.2)
	drain.add_child(shaft)


## A hard hat: brim and crown. `cracked` splits the crown with a dark line.
func _hat(at: Vector3, cracked: bool, prefix := "HardHat") -> void:
	var brim := CylinderMesh.new()
	brim.top_radius = 0.29
	brim.bottom_radius = 0.32
	brim.height = 0.04
	var brim_node := MeshInstance3D.new()
	brim_node.mesh = brim
	brim_node.material_override = _paint("c8a63c")
	add_child(brim_node)
	brim_node.name = prefix + "Brim" if not cracked else prefix + "BrimCracked"
	brim_node.position = at
	brim_node.rotation.y = rng.randf_range(0.0, TAU)
	var crown := SphereMesh.new()
	crown.radius = 0.22
	crown.height = 0.3
	var crown_node := MeshInstance3D.new()
	crown_node.mesh = crown
	crown_node.material_override = _paint("d8b747")
	add_child(crown_node)
	crown_node.name = prefix + "Crown"
	crown_node.position = at + Vector3.UP * 0.13
	crown_node.scale = Vector3(1.0, 0.62, 1.0)
	crown_node.rotation.y = brim_node.rotation.y
	if cracked:
		block(at + Vector3(0.0, 0.2, 0.0), Vector3(0.42, 0.016, 0.05), EARTH_DARK)

## One cold work light on the ceiling, flickering: the only thing here that was
## installed by people and still works.
func _build_light() -> void:
	block(Vector3(30.0, 7.4, 0.0), Vector3(0.5, 0.3, 0.5), "1a1714")
	var housing = block(Vector3(30.0, 7.1, 0.0), Vector3(1.1, 0.18, 0.6), STONE)
	housing.rotation.z = 0.04
	block(Vector3(30.0, 7.0, 0.0), Vector3(0.9, 0.05, 0.44), WORK_LIGHT, true)
	work_light = OmniLight3D.new()
	work_light.position = Vector3(30.0, 6.6, 0.0)
	work_light.light_color = Color("cfe0f2")
	work_light.light_energy = 2.1
	work_light.omni_range = 16.0
	work_light.omni_attenuation = 1.4
	add_child(work_light)
	# One red-gold pool per chamber, from the fissures: with the ambient this low
	# they are the difference between a tunnel and a black screen.
	# Three tight pools rather than five floods: light that stops well short of the
	# next chamber is what gives the tunnel dark between places.
	for i in 3:
		var fill := OmniLight3D.new()
		fill.position = Vector3(6.0 + i * 46.0, 0.9, 1.0)
		fill.light_color = Color("ff7a3a")
		fill.light_energy = 8.4
		fill.omni_range = 8.6
		fill.omni_attenuation = 2.4
		add_child(fill)
	# A dim seam glow along the wall, so the panels read as stone and not a void.
	for i in 8:
		var seam := OmniLight3D.new()
		seam.position = Vector3(-14.0 + i * 18.0, 0.8, -8.4)
		seam.light_color = Color("e35c22")
		seam.light_energy = 3.1
		seam.omni_range = 10.0
		seam.omni_attenuation = 2.2
		add_child(seam)
	# The mouth of the run is the one place with city light in it: the entrance
	# they cut still opens onto the surface, and the lamp over it was never taken
	# down. Without it the first stretch reads as a black screen.
	block(Vector3(-13.0, 3.5, -9.4), Vector3(0.5, 0.2, 0.5), "1a1714")
	block(Vector3(-13.0, 3.2, -9.2), Vector3(0.9, 0.16, 0.5), STONE)
	block(Vector3(-13.0, 3.1, -9.1), Vector3(0.7, 0.05, 0.4), "ffe6c2", true)
	var mouth := OmniLight3D.new()
	mouth.name = "MouthLamp"
	mouth.light_color = Color("ffe0b6")
	mouth.light_energy = 2.6
	mouth.omni_range = 13.0
	mouth.omni_attenuation = 1.6
	mouth.position = Vector3(-12.6, 2.9, -7.6)
	add_child(mouth)
	# Torches on the wall. A place people worked and then stopped working is lit by
	# what they left burning: iron brackets every dozen paces, each with a flame and
	# its own smoke mark above it. This is the zone's light rather than a cheat — the
	# pools are where torches were hung, and the dark between them is what makes the
	# pools mean anything.
	var torch_gap := float(layout.get("lights", {}).get("torch_spacing", 15.5))
	var torch_h := float(layout.get("lights", {}).get("torch_height", 2.55))
	var torch_inset := float(layout.get("lights", {}).get("torch_offset_from_wall", 1.1))
	for section in sections:
		var wall := float(section.north)
		var ty: float = torch_h + float(section.threshold)
		var s_x := float(section.x0) + 6.0
		while s_x < float(section.x1) - 3.0:
			var i := torches.size()
			var tx := s_x
			var plate = block(Vector3(tx, ty, wall + 0.12), Vector3(0.5, 0.62, 0.12), "2a2620")
			plate.name = "TorchBracket%d" % i
			var arm = block(Vector3(tx, ty - 0.15, wall + torch_inset * 0.5),
				Vector3(0.14, 0.14, torch_inset * 0.6), "2a2620")
			arm.rotation.x = 0.3
			block(Vector3(tx, ty + 0.17, wall + torch_inset), Vector3(0.26, 0.1, 0.26), "6b5a2e")
			var flame := MeshInstance3D.new()
			var cone := CylinderMesh.new()
			cone.top_radius = 0.02
			cone.bottom_radius = 0.16
			cone.height = 0.44
			var flame_mat := StandardMaterial3D.new()
			flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			flame_mat.albedo_color = Color("ffb057")
			cone.material = flame_mat
			flame.mesh = cone
			flame.position = Vector3(tx, ty + 0.43, wall + torch_inset)
			flame.name = "TorchFlame%d" % i
			flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(flame)
			var torch := OmniLight3D.new()
			torch.name = "Torch%d" % i
			torch.position = Vector3(tx, ty + 0.45, wall + torch_inset)
			torch.light_color = Color("ff9a3c")
			torch.light_energy = 3.4
			torch.omni_range = 10.5
			torch.omni_attenuation = 1.7
			add_child(torch)
			torches.append({"light": torch, "flame": flame, "seed": 1.7 * i})
			block(Vector3(tx, ty + 1.85, wall - 0.05), Vector3(0.7, 2.4, 0.06), "17140f")
			s_x += torch_gap
	dust = CPUParticles3D.new()
	dust.name = "Dust"
	dust.amount = 20
	dust.lifetime = 9.0
	dust.preprocess = 9.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(72.0, 3.2, 10.0)
	dust.position = Vector3(54.0, 1.6, 0.0)
	dust.direction = Vector3(0.4, 1.0, 0.0)
	dust.spread = 180.0
	dust.gravity = Vector3(-0.02, 0.03, 0.0)
	dust.initial_velocity_min = 0.03
	dust.initial_velocity_max = 0.16
	dust.scale_amount_min = 0.4
	dust.scale_amount_max = 1.4
	dust.use_fixed_seed = true
	dust.seed = 29
	var mote := QuadMesh.new()
	mote.size = Vector2(0.07, 0.07)
	var haze := StandardMaterial3D.new()
	haze.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	haze.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	haze.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	haze.albedo_color = Color(0.72, 0.62, 0.52, 0.24)
	mote.material = haze
	dust.mesh = mote
	dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _paint(colour: String, lit := false) -> StandardMaterial3D:
	var key := colour if not lit else colour + "|lit"
	if not surfaces.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(colour)
		if lit:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		else:
			_grain(mat, colour)
		surfaces[key] = mat
	return surfaces[key]


## Surface, not just colour. Every block in the zone is a box with no UVs worth
## speaking of, so the grain is triplanar and generated: a noise albedo for the
## stone's own mottling and a noise normal map so the light has something to catch
## at the edges. Cached per colour, so the whole tunnel shares a handful of
## materials rather than one per prop.
func _grain(mat: StandardMaterial3D, colour: String) -> void:
	var seed := absi(hash(colour)) % 4096
	# Bricks are laid, stone is broken, and earth is fine: the frequency says which
	# one this surface is.
	var scale := 0.55
	var strength := 0.7
	if colour == "5a4034" or colour == "63483a":
		scale = 1.5
		strength = 0.5
	elif colour == EARTH or colour == EARTH_DARK or colour == "332d26" or colour == "241e19":
		scale = 0.9
		strength = 0.35
	var noise := FastNoiseLite.new()
	noise.seed = seed
	noise.frequency = 0.045
	noise.fractal_octaves = 4
	noise.fractal_gain = 0.55
	var tint := NoiseTexture2D.new()
	tint.width = 256
	tint.height = 256
	tint.seamless = true
	tint.generate_mipmaps = true
	tint.noise = noise
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	ramp.colors = PackedColorArray([Color(0.72, 0.72, 0.72), Color(0.9, 0.9, 0.9), Color(1.0, 1.0, 1.0)])
	tint.color_ramp = ramp
	mat.albedo_texture = tint
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(scale, scale, scale)
	mat.uv1_world_triplanar = true
	mat.albedo_color = Color(colour).lightened(0.12)
	var relief := FastNoiseLite.new()
	relief.seed = seed + 7
	relief.frequency = 0.07
	relief.fractal_octaves = 3
	var normal := NoiseTexture2D.new()
	normal.width = 256
	normal.height = 256
	normal.seamless = true
	normal.as_normal_map = true
	normal.bump_strength = 5.0
	normal.noise = relief
	mat.normal_enabled = true
	mat.normal_texture = normal
	mat.normal_scale = strength
	mat.roughness = 0.82
	mat.roughness_texture = tint
	mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GRAYSCALE
	# The look the zone was supposed to have: banded light rather than a smooth
	# falloff, a rim so stone separates from the dark behind it, and an ink edge.
	# The edge is a grown, front-culled black shell in the material's next pass, so
	# it costs one extra pass and no extra nodes.
	mat.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	mat.specular_mode = BaseMaterial3D.SPECULAR_TOON
	mat.rim_enabled = true
	mat.rim = 0.4
	mat.rim_tint = 0.55
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = Color(0.02, 0.015, 0.012)
	ink.cull_mode = BaseMaterial3D.CULL_FRONT
	ink.grow = true
	ink.grow_amount = 0.035
	ink.disable_receive_shadows = true
	mat.next_pass = ink


## A box under `parent` rather than under the city, for the parts that move: the
## doors between chambers and the rubble that closes the arena.
func block_mesh(parent: Node3D, pos: Vector3, dims: Vector3, paint: String, lit := false) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = dims
	box.material = _paint(paint, lit)
	obj.mesh = box
	obj.position = pos
	parent.add_child(obj)
	return obj

## The zone's own follow. The parent frames in orthographic units; here the same
## framing is expressed as a distance behind an aim point, so the view is the size
## the rest of the game expects and the depth is the tunnel's own.
func follow_hunter(weight: float) -> void:
	var p: Vector3 = hunter.position
	shade.position = Vector3(p.x, 0.017, p.z)
	shade.scale.x = 1.0 + 0.12 * p.y
	shade.transparency = clampf(p.y * 0.38, 0, 0.72)
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.fov = TUNNEL_FOV
	if $Stage.boss_alive():
		_duel_perspective($Stage.boss.position, weight)
		return
	# The camera leads the hunter a little and settles back when he stops, so the
	# frame has somewhere to go and the world moves under him.
	var lead := clampf(hunter.velocity.x * 0.38, -2.6, 2.6)
	var focus := Vector3(p.x + lead, 2.1 + p.y * 0.32, p.z * 0.49)
	var half := LENS_FRAME * get_viewport().get_visible_rect().size.aspect() * 0.5
	var bound := maxf(0.0, 17.8 - half)
	focus.x = clampf(focus.x, -bound, 3 * Stage.BLOCK + bound)
	var distance := LENS_FRAME / (2.0 * tan(deg_to_rad(TUNNEL_FOV) * 0.5))
	camera.position = camera.position.lerp(_behind(focus, distance), weight)


## The duel frame in perspective. The shared version sizes the camera by
## orthographic height and clamps in those units; here the same two subjects are
## framed by working out the span they need and the distance that span implies, so
## the hunter and the boss stay in one shot without the empty half a converted
## orthographic frame leaves behind.
func _duel_perspective(boss_at: Vector3, weight: float) -> void:
	var p: Vector3 = hunter.position
	var aspect := get_viewport().get_visible_rect().size.aspect()
	var low := minf(p.y, boss_at.y)
	var high := maxf(p.y + 3.25, boss_at.y + 5.35)
	var span := maxf((absf(p.x - boss_at.x) + 6.0) / aspect, (high - low) / 0.73)
	var focus := Vector3((p.x + boss_at.x) * 0.5, (low + high) * 0.5, (p.z + boss_at.z) * 0.5)
	var distance := span / (2.0 * tan(deg_to_rad(TUNNEL_FOV) * 0.5))
	camera.position = camera.position.lerp(_behind(focus, distance), weight)


## The boss appearing is framed the same way, immediately rather than eased.
func _frame_entrance(boss: Boss) -> void:
	_duel_perspective(boss.position, 1.0)


## Where the camera sits to frame `focus` at the shared rig's height.
func _behind(focus: Vector3, distance: float) -> Vector3:
	return focus + Vector3(0.0, sin(deg_to_rad(TUNNEL_PITCH)), cos(deg_to_rad(TUNNEL_PITCH))) * distance


func _process(dt):
	# The wall reveal holds the camera on the far wall while Zarth stands up.
	if not hold_camera:
		follow_hunter(1 - exp(-6 * dt))
	_sync_backdrop()
	if entry_portal != null:
		(entry_portal.get_node("Ring") as Node3D).rotation.z += 0.35 * dt
	if exit_portal != null:
		(exit_portal.get_node("Ring") as Node3D).rotation.z += (0.6 if exit_open else 0.05) * dt
		if exit_open and not leaving:
			var hp: Vector3 = hunter.global_position
			var at: Vector3 = exit_portal.global_position
			if Vector2(hp.x - at.x, hp.z - at.z).length() < 2.0:
				_leave_through_portal()
	for torch in torches:
		var t: float = _flicker * 7.0 + float(torch.seed)
		var breathe := 0.82 + 0.18 * sin(t) + 0.07 * sin(t * 3.1)
		(torch.light as OmniLight3D).light_energy = 3.4 * breathe
		(torch.flame as MeshInstance3D).scale = Vector3.ONE * (0.9 + 0.16 * sin(t * 1.7))
	if work_light != null:
		_flicker += dt
		var flick := 0.72 + 0.28 * sin(_flicker * 11.0 + _flicker_seed)
		flick *= 1.0 - 0.22 * maxf(0.0, sin(_flicker * 1.7 + 2.0))
		work_light.light_energy = 2.1 * flick

## The tunnel has no skyline to keep in frame.
func _sync_skyline():
	pass

## No gate arrival shot: hunters come down a shaft into the dark.
## Out of the reveal and onto the fight. The lens is a distance here, not a size,
## so the opening wide shot is expressed as how far back it starts.
func arrival_view(t: float, shake: Vector3) -> void:
	var framing := smoothstep(0.4, 2.0, t)
	_duel_perspective($Stage.boss_entry_point(), 1.0)
	var opening := _behind(Vector3($Stage.block_x, 6.0, 0.0), LENS_FRAME * 2.1)
	camera.position = opening.lerp(camera.position, framing) + shake

func atmosphere():
	pass
