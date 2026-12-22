extends "res://city.gd"

## The Thunder Spire: the storm that grew a home. Nobody built it — gate energy
## bled into a high ridge, found the weather, and the two of them solidified into
## fused stone and compressed charge. No rooms, no floors a human would recognise,
## just vertical mass, open platforms and a sound that has never once been quiet.
##
## From `huntix-legacy/docs/zones/THUNDER-SPIRE.md`: crystalline outgrowths along
## the lane edges, electric blue and humming, structural rather than decorative;
## scorched circles where the wolf rested through storms; paw prints pressed into
## solidified lightning-stone; and no human remnants at all.
##
## The layout is data: `res://zones/thunder-spire.layout.json`.

## Palette, from the zone sheet in the legacy doc.
const EARTH := "2a3444"
const EARTH_DARK := "1a2230"
const STONE := "3d4a5e"
const STONE_DARK := "1e2836"
const FISSURE := "cfeaff"
const FISSURE_DEEP := "5fa8e8"
const SHUTTER := "2a2f36"
const WORK_LIGHT := "eaf4ff"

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

## The shards the void holds up, so they can drift without a floor under them.
var debris: Array = []
## The silver cracks in the floor, so a burst of his light can run through them.
var cracks: Array = []
## Seconds the void has been drifting, for the shards' slow breathing.
var _void_time := 0.0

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
const TUNNEL_PITCH := 20.0
const LENS_FRAME := 12.4
var env: Environment
## The ambient lightning: a full-scene brightness spike every 8 to 15 seconds,
## instant and gone. The brief calls for it by name.
var _flash := 0.0
var _next_flash := 6.0
const AMBIENT_BASE := 0.9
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
	env = Environment.new()
	# "The dark itself learned to move here." The void is the light source's
	# opposite: almost nothing in the air, and what is there is cold and blue, so
	# Kibad's white-gold reads as the only warm thing in the zone.
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("0d1626")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("4a6a8a")
	env.ambient_light_energy = 0.9
	env.fog_enabled = true
	env.fog_light_color = Color("16243a")
	env.fog_light_energy = 0.5
	env.fog_density = 0.022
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
	layout = ZoneLayout.load_spec("thunder-spire")
	sections = ZoneLayout.sections(layout)
	_build_tunnel()
	_build_portals()
	_build_backdrop_layer()
	_build_void()
	_build_light()
	$Stage.finished.connect(_on_run_finished)
	contact_shadow()
	add_child(dust)

func _build_tunnel() -> void:
	# There is no tunnel here either. The Spire is vertical mass and open platforms:
	# the hunter climbs a run of fused ledges with the storm over him and nothing
	# holding them up, and the structure he walks between is taller than the frame.
	#
	# The collision is one continuous band: the ledges are the picture, the band is
	# the ground, and the seams between them are where the charge fused them.
	for section in sections:
		var body := StaticBody3D.new()
		body.name = "Floor_%s" % section.name
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		# The south edge is the stage's, not the section's: Stage._set_block lets the
		# hunter reach 18.1 in the first chamber, so a collider that stops at the
		# section's own south leaves him standing inside the stone past it.
		var south_edge := maxf(float(section.south), 19.0)
		box.size = Vector3(section.x1 - section.x0, 0.4, south_edge - float(section.north) + 2.4)
		shape.shape = box
		body.add_child(shape)
		body.position = Vector3((section.x0 + section.x1) * 0.5, section.threshold - 0.2,
			(float(section.north) + south_edge) * 0.5)
		add_child(body)
	# The ledges: separate plates of fused stone, each one its own piece, with a
	# seam of charge between them. They are what the storm built, so they are not
	# square and they are not the same size.
	var x := -18.0
	while x < 126.0:
		var width := rng.randf_range(4.0, 9.0)
		# Deep enough to cover the whole band the stage lets the hunter reach.
		var depth := 24.5
		var z := 6.25
		var ledge = block(Vector3(x + width * 0.5, -0.14, z), Vector3(width, 0.3, depth), EARTH)
		ledge.rotation.y = rng.randf_range(-0.04, 0.04)
		# The seam: the charge that fused this plate to the next one.
		block(Vector3(x + width + 0.12, 0.03, z), Vector3(0.07, 0.03, depth * 0.35), FISSURE_DEEP, true)
		x += width + 0.24
	# The underside: the ledges are thick, and their edges are broken where the
	# storm tore them, so the run reads as mass rather than as a floor.
	for i in 80:
		var side := -1.0 if i % 2 == 0 else 1.0
		var bx := rng.randf_range(-18.0, 126.0)
		var bz := 6.25 + side * rng.randf_range(11.2, 12.4)
		var drop := rng.randf_range(0.8, 5.0)
		var tooth = block(Vector3(bx, -0.3 - drop * 0.5, bz),
			Vector3(rng.randf_range(0.8, 3.0), drop, rng.randf_range(0.6, 1.8)), STONE_DARK)
		tooth.rotation.z = rng.randf_range(-0.1, 0.1)
	# The one thing in the zone that is not stone, charge or storm: a tuft of
	# grey-brown fur caught in a split in the rock near the entrance. Natural
	# colour, not electric, not blue-white — just an animal's fur, from before the
	# Spire was this tall.
	block(Vector3(-12.4, 0.9, -5.2), Vector3(0.5, 1.8, 0.4), STONE_DARK)
	for i in 7:
		var fur = block(Vector3(-12.4 + rng.randf_range(-0.16, 0.16), 1.5 + rng.randf_range(-0.1, 0.1),
			-5.0 + rng.randf_range(-0.08, 0.08)),
			Vector3(rng.randf_range(0.03, 0.07), rng.randf_range(0.12, 0.3), rng.randf_range(0.03, 0.06)),
			"6b5a48", true)
		fur.rotation.z = rng.randf_range(-0.5, 0.5)
		fur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The lane: worn flat where everything walks.
	var path = block(Vector3(54.0, 0.02, 1.4), Vector3(146.0, 0.02, 3.6), "22262c")
	path.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The Spire's own mass, standing in the middle distance on both sides: fused
	# columns that go up past the top of the frame. They stay outside the walkable
	# band, so nothing here is something the hunter can walk through.
	for i in 26:
		var side := -1.0 if i % 2 == 0 else 1.0
		var cx := rng.randf_range(-18.0, 126.0)
		var cz := -6.2 - rng.randf_range(0.0, 9.0) if side < 0.0 else 19.0 + rng.randf_range(0.0, 7.0)
		var h := rng.randf_range(9.0, 22.0)
		var depth := rng.randf_range(1.2, 3.2)
		var col = block(Vector3(cx, h * 0.5 - 0.4, cz),
			Vector3(rng.randf_range(1.2, 3.2), h, depth), STONE_DARK)
		col.rotation.z = rng.randf_range(-0.05, 0.05)
		if i % 3 == 0:
			var spur = block(Vector3(cx + rng.randf_range(-1.2, 1.2), h * 0.7, cz),
				Vector3(rng.randf_range(0.6, 1.4), h * 0.45, rng.randf_range(0.6, 1.4)), STONE)
			spur.rotation.z = rng.randf_range(-0.2, 0.2)
		# Lit windows: the towers in the art are dark mass with cold blue light in
		# them, and that light is the only thing that says anyone ever built here.
		for w in rng.randi_range(1, 4):
			var wy := rng.randf_range(1.5, h - 1.5)
			# Just outside the column's own face, whatever depth it drew: a fixed
			# offset buries the window inside anything deeper than 1.28.
			var face := depth * 0.5 + 0.05
			var win: MeshInstance3D = block(Vector3(cx + rng.randf_range(-0.4, 0.4), wy,
				cz + (face if side < 0.0 else -face)),
				Vector3(rng.randf_range(0.18, 0.4), rng.randf_range(0.4, 0.9), 0.04), FISSURE, true)
			win.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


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
	# Sized from both axes, not just the height: the paintings are wide and the
	# lane is long, so a frame that fits vertically can still run off the right
	# edge of the texture by the arena.
	var view := get_viewport().get_visible_rect().size
	var visible_w := visible_h * (float(view.x) / maxf(float(view.y), 1.0))
	var tex_h := float(maxi(backdrop_layer.texture.get_height(), 1))
	var tex_w := float(maxi(backdrop_layer.texture.get_width(), 1))
	backdrop_layer.pixel_size = maxf(maxf(visible_h * 1.15 / tex_h, visible_w * 1.15 / tex_w), 0.001)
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
	# The arena's east boundary is the stage's, not the zone's: winning has to
	# release the hunter as well, or the portal sits past where he can walk.
	if hunter:
		hunter.set("exit_open", true)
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
	var state := get_node_or_null("GameState")
	if state == null:
		state = get_node_or_null("/root/GameState")
	if state != null and state.has_method("quit_to_title"):
		state.quit_to_title()


## The storm the lane runs through. Nothing here was built: the charge solidified
## where it wanted to, so the shape of the place is crystal and fused stone rather
## than architecture. What gives it depth is the outgrowths standing along the
## lane edges and the spires behind them, all of it still humming.
func _build_void() -> void:
	# Crystalline outgrowths. They are structural, not decoration: gate energy and
	# storm charge compressed into jutting blue crystal along the edges of the
	# walkable band, leaning in over it. They hum rather than drift.
	for i in 46:
		# Out of the hunter's reach on both sides: north of the walkable band on
		# one side, south of the widest arena limit on the other, so a structural
		# outgrowth is never something he can walk through.
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := rng.randf_range(-18.0, -13.0) if side < 0.0 else rng.randf_range(19.5, 23.0)
		var at := Vector3(rng.randf_range(-16.0, 128.0), rng.randf_range(0.6, 3.4), z)
		# The near side is silhouette only: dark stone between the lens and the
		# fight, never a lit crystal in the middle of the frame.
		var size := Vector3(rng.randf_range(0.3, 0.8), rng.randf_range(0.9, 2.6),
			rng.randf_range(0.3, 0.8)) if side < 0.0 else Vector3(rng.randf_range(0.3, 0.7),
			rng.randf_range(0.9, 2.4), rng.randf_range(0.3, 0.7))
		var crystal: MeshInstance3D = block(at, size, FISSURE_DEEP, true) if side < 0.0 			else block(at, size, STONE_DARK, true)
		crystal.name = "Crystal%d" % i
		crystal.rotation = Vector3(rng.randf_range(-0.28, 0.28), rng.randf_range(0.0, TAU),
			side * rng.randf_range(0.12, 0.42))
		crystal.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		debris.append({"node": crystal, "base": at, "phase": rng.randf_range(0.0, TAU)})
	# The Spire itself, far back and out of reach: vertical mass, jagged, taller
	# than anything the hunter can see the top of.
	for i in 7:
		var x := -10.0 + i * 20.0
		var z := rng.randf_range(-26.0, -18.0)
		var h := rng.randf_range(9.0, 17.0)
		var trunk: MeshInstance3D = block(Vector3(x, h * 0.5, z), Vector3(2.2, h, 2.2), STONE_DARK)
		trunk.rotation.z = rng.randf_range(-0.06, 0.06)
		var spur: MeshInstance3D = block(Vector3(x + 1.6, h * 0.72, z + 0.4),
			Vector3(1.1, h * 0.5, 1.1), STONE)
		spur.rotation.z = rng.randf_range(-0.22, 0.22)
		spur.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Scorched circles: where the wolf rested through storms, the lightning struck
	# around it and never at it. The stone is blacker there, and still warm.
	for i in 5:
		var x := 4.0 + i * 26.0
		var ring: MeshInstance3D = block(Vector3(x, 0.02, rng.randf_range(-1.0, 3.0)),
			Vector3(rng.randf_range(3.2, 4.6), 0.02, rng.randf_range(2.6, 3.8)), "14161a")
		ring.name = "Scorch%d" % i
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Paw prints pressed into the solidified stone, larger than the wolf that made
	# them is now: it has been here longer than the Spire has been this tall.
	for i in 14:
		var x := rng.randf_range(-8.0, 124.0)
		var z := rng.randf_range(-4.0, 8.0)
		var paw: MeshInstance3D = block(Vector3(x, 0.025, z), Vector3(0.34, 0.02, 0.26), "171a1f")
		paw.name = "Paw%d" % i
		paw.rotation.y = rng.randf_range(-0.6, 0.6)
		paw.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Lightning scars: thin lines in the stone where the charge ran through it,
	# bright enough to read as light under the surface rather than paint on it.
	for i in 26:
		var x := rng.randf_range(-16.0, 128.0)
		var z := rng.randf_range(-6.0, 12.0)
		var length := rng.randf_range(1.4, 5.5)
		var crack = block(Vector3(x, 0.03, z), Vector3(length, 0.02, 0.09), FISSURE, true)
		crack.name = "Crack%d" % i
		crack.rotation.y = rng.randf_range(-0.5, 0.5)
		crack.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cracks.append(crack)


## The lightning. The brief asks for a random full-scene brightness spike every
## 8 to 15 seconds, instant and gone: the zone is lit by the storm, not by a sun.
func _storm_flash(dt: float) -> void:
	if env == null:
		return
	_next_flash -= dt
	if _next_flash <= 0.0:
		_flash = 0.14
		_next_flash = rng.randf_range(8.0, 15.0)
	if _flash > 0.0:
		_flash -= dt
		env.ambient_light_energy = AMBIENT_BASE + 2.8
		env.ambient_light_color = Color("dceeff")
	else:
		env.ambient_light_energy = AMBIENT_BASE
		env.ambient_light_color = Color("4a6a8a")


## The shards breathe, slowly, and lean a little toward the middle of the zone.
func _drift_debris(dt: float) -> void:
	if debris.is_empty():
		return
	for item in debris:
		var node: MeshInstance3D = item["node"]
		if not is_instance_valid(node):
			continue
		var base: Vector3 = item["base"]
		var phase: float = item["phase"]
		node.position = base + Vector3(0.0, sin(_void_time * 0.6 + phase) * 0.18, 0.0)


func _build_light() -> void:
	var crown = block(Vector3(30.0, 7.1, 0.0), Vector3(1.1, 0.5, 0.6), FISSURE_DEEP, true)
	crown.rotation.z = 0.04
	block(Vector3(30.0, 6.9, 0.0), Vector3(0.9, 0.16, 0.44), WORK_LIGHT, true)
	work_light = OmniLight3D.new()
	work_light.position = Vector3(30.0, 6.6, 0.0)
	work_light.light_color = Color("cfe0f2")
	work_light.light_energy = 2.1
	work_light.omni_range = 16.0
	work_light.omni_attenuation = 1.4
	add_child(work_light)
	# The Shadow Core has no walls to catch a seam glow and no fire: what light
	# there is comes up out of the cracks. Cold pools spaced down the lane, wide
	# enough to walk through and short enough that the dark stays between them.
	for i in 6:
		var pool := OmniLight3D.new()
		pool.position = Vector3(-6.0 + i * 24.0, 1.1, 0.6)
		pool.light_color = Color("9fb4e8")
		pool.light_energy = 5.2
		pool.omni_range = 13.0
		pool.omni_attenuation = 1.5
		add_child(pool)
	# A broad fill down the length of the run: the ledges have to read as stone
	# rather than as a black band with bright seams on it.
	for i in 6:
		var fill := OmniLight3D.new()
		fill.position = Vector3(-8.0 + i * 26.0, 3.6, 2.0)
		fill.light_color = Color("9fb0c8")
		fill.light_energy = 3.6
		fill.omni_range = 30.0
		fill.omni_attenuation = 1.0
		add_child(fill)
	# A high, wide wash so the slabs read as stone rather than as holes in the
	# frame. It is deliberately weak: the void has to stay darker than the floor.
	for i in 4:
		var wash := OmniLight3D.new()
		wash.position = Vector3(4.0 + i * 34.0, 9.0, 2.0)
		wash.light_color = Color("b9c6e6")
		wash.light_energy = 2.4
		wash.omni_range = 26.0
		wash.omni_attenuation = 1.1
		add_child(wash)
	# The mouth of the run is where the ridge opens onto the storm, so the first
	# stretch is lit by the sky rather than by anything anyone left behind.
	block(Vector3(-13.0, 3.5, -9.4), Vector3(0.5, 0.2, 0.5), STONE_DARK)
	block(Vector3(-13.0, 3.2, -9.2), Vector3(0.9, 0.16, 0.5), STONE)
	block(Vector3(-13.0, 3.1, -9.1), Vector3(0.7, 0.05, 0.4), WORK_LIGHT, true)
	var mouth := OmniLight3D.new()
	mouth.name = "MouthLamp"
	mouth.light_color = Color("cdd8f0")
	mouth.light_energy = 2.6
	mouth.omni_range = 13.0
	mouth.omni_attenuation = 1.6
	mouth.position = Vector3(-12.6, 2.9, -7.6)
	add_child(mouth)
	# No torches. The Spire has no human remnants at all: no tools, no bodies, no
	# brackets on the wall. What lights it is the charge itself, standing in the
	# crystal that grew out of the stone, so the pools are where the Spire is
	# brightest rather than where somebody hung a lamp.
	var glow_gap := float(layout.get("lights", {}).get("torch_spacing", 15.5))
	var glow_h := float(layout.get("lights", {}).get("torch_height", 2.55))
	for section in sections:
		var wall := float(section.north)
		var gy: float = glow_h + float(section.threshold)
		var s_x := float(section.x0) + 6.0
		while s_x < float(section.x1) - 3.0:
			var i := torches.size()
			var gx := s_x
			var cluster := MeshInstance3D.new()
			var shard_mesh := BoxMesh.new()
			shard_mesh.size = Vector3(0.34, 1.5, 0.34)
			var shard_mat := StandardMaterial3D.new()
			shard_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			shard_mat.albedo_color = Color("bfe4ff")
			shard_mesh.material = shard_mat
			cluster.mesh = shard_mesh
			cluster.position = Vector3(gx, gy, wall + 0.5)
			cluster.rotation = Vector3(0.18, 0.6 * float(i % 3), 0.12)
			cluster.name = "ChargeCrystal%d" % i
			cluster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(cluster)
			var glow := OmniLight3D.new()
			glow.name = "Charge%d" % i
			glow.position = Vector3(gx, gy + 0.4, wall + 0.9)
			glow.light_color = Color("9fd0ff")
			glow.light_energy = 3.0
			glow.omni_range = 11.5
			glow.omni_attenuation = 1.6
			add_child(glow)
			torches.append({"light": glow, "flame": cluster, "seed": 1.7 * i})
			s_x += glow_gap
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
	_void_time += dt
	_drift_debris(dt)
	_storm_flash(dt)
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
