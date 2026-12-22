extends "res://city.gd"

## The Shadow Core: the leftover space between dimensional edges, where the gate
## energy that never resolved pooled and stayed. Not a cave and not a chamber —
## a void with a lane through it, edges that never resolve, and a light in the
## middle of it that the dark has learned to orbit.
##
## From `huntix-legacy/docs/zones/SHADOW-CORE.md`: floating debris that orients
## toward Kibad, shadow tendrils at the edge of vision, silver cracks in the floor
## that brighten when he burns, and broken arches floating in the background so
## the void reads as a place that swallowed a world rather than as emptiness.
##
## The layout is data: `res://zones/shadow-core.layout.json`.

## Palette, from the zone sheet in the legacy doc.
const EARTH := "2e2742"
const EARTH_DARK := "1a1428"
const STONE := "443a5e"
const STONE_DARK := "241c36"
const FISSURE := "e6dcff"
const FISSURE_DEEP := "a98ce0"
const SHUTTER := "26211d"
const WORK_LIGHT := "f4eeff"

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
## The shadow tendrils: thin black shapes at the edge of vision. They are not solid
## enough to block anything, and they lean toward whatever is bright.
var shade_tendrils: Array = []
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
const TUNNEL_PITCH := 18.0
const LENS_FRAME := 13.2
var env: Environment
## The ambient lightning: a full-scene brightness spike, instant and gone. The
## zone art is lit by it, so it is not decoration — it is how the place is seen.
var _flash := 0.0
var _next_flash := 6.0
const AMBIENT_BASE := 0.95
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
	env.background_color = Color("1a0f2e")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("6a4a8a")
	env.ambient_light_energy = 0.95
	env.fog_enabled = true
	env.fog_light_color = Color("2a1a3e")
	env.fog_light_energy = 0.5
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
	layout = ZoneLayout.load_spec("shadow-core")
	sections = ZoneLayout.sections(layout)
	_build_tunnel()
	_build_portals()
	_build_backdrop_layer()
	_build_void()
	_build_light()
	$Stage.finished.connect(_on_run_finished)
	contact_shadow()

func _build_tunnel() -> void:
	# There is no tunnel here and no room. The Shadow Core is the space between
	# dimensional edges: a ribbon of stone that holds itself up over nothing, with
	# the void already past both of its edges. Nothing stands on either side of it,
	# because there is no either side.
	#
	# The collision is one continuous band even though the stone is not: the hunter
	# has to be able to run the whole lane, and it is the broken edge that sells the
	# drop, not a hole he can fall through.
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
	# The ribbon: one run of stone from the threshold to the arena, narrow enough
	# that both of its edges are always in frame.
	# It spans the whole band the stage lets the hunter reach — 18.1 in the first
	# chamber, 17.5 in the arena — because a floor that stops short of the bounds
	# leaves him standing on nothing.
	var ribbon = block(Vector3(54.0, -0.16, 6.25), Vector3(148.0, 0.32, 24.5), EARTH)
	ribbon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Its underside: broken teeth hanging below the edges, so the ribbon reads as
	# something torn out of a world rather than as a floor with a black skirt.
	for i in 90:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := rng.randf_range(-18.0, 126.0)
		var z := 6.25 + side * rng.randf_range(11.2, 12.4)
		var drop := rng.randf_range(0.6, 4.2)
		var tooth = block(Vector3(x, -0.32 - drop * 0.5, z),
			Vector3(rng.randf_range(0.6, 2.6), drop, rng.randf_range(0.5, 1.6)), EARTH_DARK)
		tooth.rotation.z = rng.randf_range(-0.08, 0.08)
	# The edges themselves: chunks taken out of the line, so it is never straight.
	for i in 60:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := rng.randf_range(-18.0, 126.0)
		var z := 6.25 + side * rng.randf_range(11.4, 12.3)
		var chip = block(Vector3(x, 0.02, z), Vector3(rng.randf_range(0.8, 3.0), 0.06, rng.randf_range(0.4, 1.2)), "0a0910")
		chip.rotation.y = rng.randf_range(-0.3, 0.3)
	# The north edge is the drop. It is broken rather than cut, so the eye can see
	# where the stone stops and the void starts.
	for i in 70:
		var x := rng.randf_range(-18.0, 126.0)
		var z := -6.0 - rng.randf_range(0.0, 1.1)
		var bite = block(Vector3(x, 0.0, z), Vector3(rng.randf_range(0.7, 2.8), 0.34, rng.randf_range(0.5, 1.4)), EARTH_DARK)
		bite.rotation.y = rng.randf_range(-0.25, 0.25)
	# The lane: worn flat where everything walks, and the only part of the ribbon
	# that is not random.
	var path = block(Vector3(54.0, 0.02, 1.4), Vector3(146.0, 0.02, 3.6), "1d1b26")
	path.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Grit kicked to the edges of the path, so the worn line has a border.
	for i in 120:
		var side := -1.0 if i % 2 == 0 else 1.0
		var grit := Vector3(rng.randf_range(-18.0, 126.0), 0.05, 1.4 + side * rng.randf_range(1.8, 3.0))
		block(grit, Vector3(rng.randf_range(0.14, 0.5), 0.05, rng.randf_range(0.12, 0.42)), "15131c")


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


## The ordinary things seven workers left behind. Placed where a player walking
## the zone passes them, never labelled.
## The void the lane runs through. Nothing here is a wall: the edges of the lane
## are swallowed, and what gives the place depth is what floats in it — shards
## held up by nothing, broken arches from a world it swallowed, and the silver
## cracks in the floor that run with light when Kibad burns.
func _build_void() -> void:
	# From the zone doc: "The edges of the lane are swallowed by void, then given
	# just enough detail to suggest depth without ever resolving into it." So the
	# void is built in layers that never quite close: debris close in, lost
	# architecture further back, and the dark past both of them.
	#
	# Floating debris. Three kinds, because the doc names three: rock shards,
	# broken platform fragments and gate-energy splinters. None of them drift at
	# random — they lean toward Kibad, which is what makes the void feel aware.
	for i in 70:
		var at := Vector3(rng.randf_range(-16.0, 128.0), rng.randf_range(1.2, 9.5),
			rng.randf_range(-13.0, 9.0))
		var kind := i % 3
		var size: Vector3
		var paint: String
		if kind == 0:
			size = Vector3(rng.randf_range(0.4, 1.6), rng.randf_range(0.3, 1.2), rng.randf_range(0.4, 1.4))
			paint = STONE
		elif kind == 1:
			size = Vector3(rng.randf_range(1.6, 3.4), rng.randf_range(0.18, 0.4), rng.randf_range(1.2, 2.6))
			paint = EARTH
		else:
			size = Vector3(rng.randf_range(0.12, 0.3), rng.randf_range(0.8, 2.6), rng.randf_range(0.12, 0.3))
			paint = FISSURE_DEEP
		var shard: MeshInstance3D = block(at, size, paint, kind == 2)
		shard.name = "Debris%d" % i
		shard.rotation = Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(0.0, TAU),
			rng.randf_range(-0.4, 0.4))
		shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		debris.append({"node": shard, "base": at, "phase": rng.randf_range(0.0, TAU)})
	# Lost architecture: broken arches and platform remnants, further back and out
	# of reach. They are not functional, only symbolic — they are what makes the
	# void read as a place that swallowed a world rather than as emptiness.
	for i in 7:
		var x := -10.0 + i * 20.0
		var z := rng.randf_range(-17.0, -9.0)
		var h := rng.randf_range(5.0, 10.0)
		block(Vector3(x, h * 0.5, z), Vector3(1.1, h, 1.1), STONE_DARK)
		block(Vector3(x + 5.4, h * 0.5, z), Vector3(1.1, h, 1.1), STONE_DARK)
		var span: MeshInstance3D = block(Vector3(x + 2.7, h, z), Vector3(6.5, 0.9, 1.2), STONE)
		span.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# The platform the arch used to stand on, still hanging under it.
		var remnant: MeshInstance3D = block(Vector3(x + 2.7, h * 0.5 - 1.2, z + 0.6),
			Vector3(rng.randf_range(4.0, 7.0), 0.4, rng.randf_range(2.4, 4.0)), EARTH_DARK)
		remnant.rotation.z = rng.randf_range(-0.12, 0.12)
		remnant.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Distant walls: the doc puts silver cracks in the floor *and* the distant
	# walls, so there are wall fragments out there to carry them. They are far
	# enough back that they never resolve into a room.
	for i in 9:
		var x := -14.0 + i * 16.0
		var z := rng.randf_range(-30.0, -22.0)
		var h := rng.randf_range(7.0, 14.0)
		var wall: MeshInstance3D = block(Vector3(x, h * 0.5, z),
			Vector3(rng.randf_range(5.0, 9.0), h, 0.6), STONE_DARK)
		wall.rotation.y = rng.randf_range(-0.2, 0.2)
		wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for j in 3:
			var seam: MeshInstance3D = block(
				Vector3(x + rng.randf_range(-2.0, 2.0), rng.randf_range(1.0, h - 1.0), z + 0.34),
				Vector3(rng.randf_range(0.6, 2.4), 0.06, 0.02), FISSURE, true)
			seam.rotation.z = rng.randf_range(-0.9, 0.9)
			seam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The silver cracks: thin lines in the floor, bright enough to read as light
	# under the stone rather than as paint on it.
	for i in 20:
		var x := rng.randf_range(-16.0, 128.0)
		var z := rng.randf_range(-6.0, 12.0)
		var length := rng.randf_range(1.2, 4.0)
		var crack = block(Vector3(x, 0.08, z), Vector3(length, 0.02, 0.07), FISSURE_DEEP, true)
		crack.name = "Crack%d" % i
		crack.rotation.y = rng.randf_range(-0.5, 0.5)
		crack.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		cracks.append(crack)
	# Shadow tendrils: thin black shapes at the edge of vision. They are not solid
	# enough to block movement, so they carry no collider — they are there to be
	# caught out of the corner of the eye and then not be there.
	for i in 34:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := rng.randf_range(-16.0, 128.0)
		var z := 6.25 + side * rng.randf_range(9.0, 13.0)
		var h := rng.randf_range(2.4, 7.5)
		var tendril: MeshInstance3D = block(Vector3(x, h * 0.5, z),
			Vector3(rng.randf_range(0.08, 0.22), h, rng.randf_range(0.08, 0.22)), "07060b")
		tendril.name = "Tendril%d" % i
		tendril.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		shade_tendrils.append({"node": tendril, "base": tendril.position,
			"phase": rng.randf_range(0.0, TAU), "lean": side})


## The lightning. One spike of white across the whole void, then gone: the art
## has the sky split open every few seconds and the zone is lit by that, not by
## a sun.
func _storm_flash(dt: float) -> void:
	if env == null:
		return
	_next_flash -= dt
	if _next_flash <= 0.0:
		_flash = 0.14
		_next_flash = rng.randf_range(8.0, 15.0)
	if _flash > 0.0:
		_flash -= dt
		env.ambient_light_energy = AMBIENT_BASE + 2.6
		env.ambient_light_color = Color("e8e0ff")
	else:
		env.ambient_light_energy = AMBIENT_BASE
		env.ambient_light_color = Color("6a4a8a")


## The tendrils sway, and lean toward whatever is bright. They are the dark
## reacting to the light, which is the whole idea of the zone.
func _sway_tendrils(dt: float) -> void:
	if shade_tendrils.is_empty():
		return
	for item in shade_tendrils:
		var node: MeshInstance3D = item["node"]
		if not is_instance_valid(node):
			continue
		var base: Vector3 = item["base"]
		var phase: float = item["phase"]
		var lean: float = item["lean"]
		node.position = base + Vector3(sin(_void_time * 0.7 + phase) * 0.35, 0.0, 0.0)
		node.rotation.z = lean * (0.12 + sin(_void_time * 0.9 + phase) * 0.1)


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
	# No torches, no lamps, no work light. There is nothing here to hang one on and
	# nobody left to hang it: the light is the cracks in the ribbon, and the cold
	# wash of the void above it.
	for i in 8:
		var pool := OmniLight3D.new()
		pool.position = Vector3(-14.0 + i * 18.0, 0.9, 1.2)
		pool.light_color = Color("9fb4e8")
		pool.light_energy = 7.0
		pool.omni_range = 16.0
		pool.omni_attenuation = 1.5
		add_child(pool)
	for i in 5:
		var wash := OmniLight3D.new()
		wash.position = Vector3(0.0 + i * 30.0, 10.0, 2.0)
		wash.light_color = Color("b9c6e6")
		wash.light_energy = 2.2
		wash.omni_range = 30.0
		wash.omni_attenuation = 1.1
		add_child(wash)
	# A broad, weak fill down the length of the ribbon: without it the stone is a
	# black band with bright lines on it rather than a floor.
	for i in 6:
		var fill := OmniLight3D.new()
		fill.position = Vector3(-8.0 + i * 26.0, 3.4, 2.0)
		fill.light_color = Color("8fa2c8")
		fill.light_energy = 3.2
		fill.omni_range = 30.0
		fill.omni_attenuation = 1.0
		add_child(fill)
	# The far end is lighter than the near end: the arena is where the light in the
	# middle of the zone stands, and the lane runs toward it.
	var far := OmniLight3D.new()
	far.position = Vector3(120.0, 4.0, 0.0)
	far.light_color = Color("cfd8f2")
	far.light_energy = 3.4
	far.omni_range = 26.0
	far.omni_attenuation = 1.2
	add_child(far)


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
	_sway_tendrils(dt)
	_storm_flash(dt)
	_sway_tendrils(dt)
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
