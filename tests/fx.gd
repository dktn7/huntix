extends SceneTree

# Checks the particle system: element tones, the shared shape materials, every
# form of Fx (burst, ring, aura, projectile, zone), the one-shot lifecycle, the
# looping owners and the real uses in the scene. Run headless:
#   godot --headless --fixed-fps 60 --script tests/fx.gd

var tick := 0
var missed := 0
var actor
var stage: Stage
var host: Node
var burst: CPUParticles3D
var burst_long: CPUParticles3D
var plain_burst: CPUParticles3D
var bolt_node: MeshInstance3D
var ring: MeshInstance3D
var aura: CPUParticles3D
var aura_timed: CPUParticles3D
var projectile
var zone_particles: CPUParticles3D
var zone_host: Node3D
var arcs_host: Node3D
var arcs_node: Node3D
var long_anchor: MeshInstance3D
var long_anchor_seen := false
var start_point := Vector3.ZERO
var end_point := Vector3.ZERO
var arrival := []
var signal_at := []


func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	change_scene_to_file("res://city_breach.tscn")


func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1


func children_named(parent: Node, node_name: String) -> int:
	var count := 0
	for child in parent.get_children():
		if child.name == node_name:
			count += 1
	return count


## Counts the live long bolt nodes of an arc field: tagged anchors whose mesh
## spans most of the test field (radius 1.6 m, so a bolt across it is 2.4 m or
## more in AABB length).
func long_anchors(host: Node) -> int:
	var count := 0
	if host == null:
		return count
	for child in host.get_children():
		if child.has_meta(&"anchor") and child is MeshInstance3D and child.mesh is ImmediateMesh and child.get_aabb().size.length() >= 2.4:
			count += 1
	return count


func record_arrival(at: Vector3) -> void:
	arrival.append(at)


func record_signal(at: Vector3) -> void:
	signal_at.append(at)


func check_parts() -> void:
	var ids := Elements.ids()
	verify(ids.size() == 5, "the system builds on five elements")
	for id in ids:
		var hot := Elements.hot_of(id)
		var soft := Elements.soft_of(id)
		verify(hot.get_luminance() > soft.get_luminance(), "%s is hottest at the core and softest at the edge" % id)
		verify(Elements.color_of(id).get_luminance() >= soft.get_luminance() - 0.001, "%s body tone sits between hot and soft" % id)
	verify(Elements.hot_of(&"frost") == Color.WHITE and Elements.soft_of(&"frost") == Color(0.5, 0.5, 0.5), "an unknown element still reads its tones safely")
	verify(Fx.FORMS.size() == 6 and Fx.FORMS.has(Fx.BURST) and Fx.FORMS.has(Fx.RING) and Fx.FORMS.has(Fx.AURA) and Fx.FORMS.has(Fx.PROJECTILE) and Fx.FORMS.has(Fx.ZONE) and Fx.FORMS.has(Fx.BOLT), "six forms are listed: burst, ring, aura, projectile, zone and bolt")
	verify(Fx.SHAPES.size() == 6 and Fx.SHAPES.has(Fx.DOT) and Fx.SHAPES.has(Fx.STAR) and Fx.SHAPES.has(Fx.SHARD) and Fx.SHAPES.has(Fx.FLAME) and Fx.SHAPES.has(Fx.WISP) and Fx.SHAPES.has(Fx.STREAK), "six shapes are listed: dot, star, shard, flame, wisp and streak")
	for form in Fx.FORMS:
		var copy := Fx.defaults(form)
		verify(not copy.is_empty(), "form %s has default options" % form)
		copy["mutated"] = true
		verify(not Fx.defaults(form).has("mutated"), "defaults of %s are a fresh copy" % form)
	verify(Fx.defaults(&"frost").is_empty(), "an unknown form has no defaults")
	verify(Fx.defaults(Fx.BURST).has("count") and Fx.defaults(Fx.RING).has("grow") and Fx.defaults(Fx.AURA).has("height") and Fx.defaults(Fx.PROJECTILE).has("range") and Fx.defaults(Fx.ZONE).has("radius") and Fx.defaults(Fx.BOLT).has("jitter"), "every form carries its own options")
	verify(Fx.defaults(Fx.BURST).has("flash") and Fx.defaults(Fx.BURST).has("additive") and Fx.defaults(Fx.AURA).has("ramp") and Fx.defaults(Fx.ZONE).has("dress"), "burst, aura and zone expose their look options")
	var dot := Fx.shape_texture(Fx.DOT)
	var star := Fx.shape_texture(Fx.STAR)
	verify(dot is Texture2D and star is Texture2D and dot != star, "each shape has its own texture")
	verify(Fx.shape_texture(Fx.DOT) == dot, "shape textures are cached and shared")
	verify(Fx.shape_texture(&"frost") == dot, "an unknown shape reads as the dot")
	var flame_tex := Fx.shape_texture(Fx.FLAME)
	var wisp_tex := Fx.shape_texture(Fx.WISP)
	var streak_tex := Fx.shape_texture(Fx.STREAK)
	verify(flame_tex is Texture2D and wisp_tex is Texture2D and streak_tex is Texture2D, "flame, wisp and streak each have a texture")
	verify(flame_tex != dot and wisp_tex != dot and streak_tex != dot and flame_tex != wisp_tex, "the new shapes are distinct from the dot and from each other")
	var mat := Fx.particle_material(Fx.STAR)
	verify(mat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and mat.billboard_mode == BaseMaterial3D.BILLBOARD_ENABLED and mat.vertex_color_use_as_albedo, "particle materials are unshaded billboards tinted by vertex colour")
	verify(mat.albedo_texture == star and Fx.particle_material(Fx.STAR) == mat, "particle materials are cached per shape")
	var mesh := Fx.particle_mesh(Fx.DOT, 0.2)
	verify(mesh is QuadMesh and is_equal_approx(mesh.size.x, 0.2) and mesh.material == Fx.particle_material(Fx.DOT), "particle_mesh builds a quad with the shared material")
	var add_mat := Fx.particle_material(Fx.FLAME, true)
	verify(add_mat.blend_mode == BaseMaterial3D.BLEND_MODE_ADD and add_mat.albedo_texture == flame_tex, "the additive particle material blends as light in its shape")
	verify(add_mat != mat and Fx.particle_material(Fx.FLAME, true) == add_mat and Fx.particle_material(Fx.FLAME) != add_mat, "additive and alpha particle materials are cached separately")
	var add_mesh := Fx.particle_mesh(Fx.FLAME, 0.3, true)
	verify(add_mesh.material == add_mat and is_equal_approx(add_mesh.size.x, 0.3), "particle_mesh carries the additive flag")
	var glow := Fx.glow_material(Elements.FLAME, Fx.SHARD)
	verify(glow.albedo_color == Elements.hot_of(Elements.FLAME) and glow.albedo_texture == Fx.shape_texture(Fx.SHARD), "glow materials are tinted hot in the element colour")
	verify(glow.billboard_mode == BaseMaterial3D.BILLBOARD_ENABLED and Fx.glow_material(Elements.FLAME, Fx.SHARD) == glow, "glow materials are cached per element and shape")
	var add_glow := Fx.glow_material(Elements.LIGHTNING, Fx.DOT, true)
	verify(add_glow.blend_mode == BaseMaterial3D.BLEND_MODE_ADD and add_glow.albedo_color == Elements.hot_of(Elements.LIGHTNING) and add_glow != Fx.glow_material(Elements.LIGHTNING, Fx.DOT), "an additive glow material is tinted hot and cached on its own")
	var ramp := Fx.ramp(Elements.SHADOW, 0.5)
	verify(ramp is Gradient and ramp.get_color(0).is_equal_approx(Color(Elements.hot_of(Elements.SHADOW), 0.5)), "an element ramp starts at the hot tone")
	verify(ramp.get_color(ramp.get_point_count() - 1).a == 0.0, "an element ramp ends clear")
	verify(Fx.ramp(Elements.SHADOW, 0.5) == ramp, "ramps are cached")
	verify(Fx.ribbon_material().cull_mode == BaseMaterial3D.CULL_DISABLED and Fx.ribbon_material().vertex_color_use_as_albedo, "the ribbon material is double sided and colour driven")
	verify(Fx.ribbon_material() == Fx.ribbon_material(), "the ribbon material is shared")
	var glow_ribbon := Fx.glow_ribbon_material()
	verify(glow_ribbon.blend_mode == BaseMaterial3D.BLEND_MODE_ADD and glow_ribbon.cull_mode == BaseMaterial3D.CULL_DISABLED and glow_ribbon.vertex_color_use_as_albedo, "the glow ribbon material blends as light and is double sided")
	verify(Fx.glow_ribbon_material() == glow_ribbon and glow_ribbon != Fx.ribbon_material(), "the glow ribbon material is shared and separate from the alpha ribbon")
	verify(glow_ribbon.render_priority > 0, "the glow ribbon draws after ordinary transparency so bolts stay bright over a ground footprint")


func check_scene() -> void:
	var here: Vector3 = actor.global_position
	var at := Vector3(here.x + 0.8, 0.0, here.z)
	verify(Fx.burst(null, Elements.FLAME, at) == null and Fx.aura(null, Elements.FLAME) == null, "a missing parent builds nothing")
	verify(Fx.burst(host, &"frost", at) == null, "an unknown element builds no burst")
	verify(Fx.ring(host, &"frost", at) == null and Fx.aura(actor, &"frost") == null and Fx.zone(actor, &"frost") == null and Fx.projectile(host, &"frost", at) == null, "an unknown element builds no form at all")

	# Burst: one-shot, element coloured, born at the point and gone by itself.
	burst = Fx.burst(host, Elements.SHADOW, at, {"life": 0.12, "count": 9, "size": 0.2})
	verify(burst is CPUParticles3D and burst.get_parent() == host, "a burst joins the parent it was given")
	verify(burst.amount == 9 and is_equal_approx(burst.lifetime, 0.12) and burst.one_shot, "a burst takes the count and life it was given")
	verify(burst.global_position.is_equal_approx(at), "a burst starts at its world point")
	verify(burst.color_ramp is Gradient and burst.mesh is QuadMesh and burst.mesh.material == Fx.particle_material(Fx.STAR), "a burst uses the element ramp and the default star shape")
	verify(burst.emitting, "a burst emits at once")
	verify(burst.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "effects never cast shadows")
	burst_long = Fx.burst(host, Elements.FLAME, at, {"life": 0.9, "shape": Fx.SHARD, "spread": 30.0})
	verify(is_instance_valid(burst_long) and burst_long.mesh.material == Fx.particle_material(Fx.SHARD) and is_equal_approx(burst_long.spread, 30.0), "burst options change shape and spread")
	var flashes_before := children_named(host, "FxFlash")
	verify(flashes_before >= 1, "a burst adds a short flash at its point by default")
	var custom_ramp := Gradient.new()
	custom_ramp.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	plain_burst = Fx.burst(host, Elements.SHADOW, at + Vector3(2.5, 0.0, 0.0), {"life": 0.12, "flash": false, "additive": true, "ramp": custom_ramp})
	verify(plain_burst != null and plain_burst.color_ramp == custom_ramp and plain_burst.mesh.material == Fx.particle_material(Fx.STAR, true), "a burst takes a custom ramp and the additive material")
	verify(children_named(host, "FxFlash") == flashes_before, "flash false leaves the flash out")

	# Ring: one-shot expanding ribbon on the ground.
	ring = Fx.ring(host, Elements.FLAME, at, {"radius": 0.5, "grow": 1.5, "life": 0.12})
	verify(ring is MeshInstance3D and ring.get_parent() == host and ring.mesh is ImmediateMesh, "a ring is a ribbon mesh under its parent")
	verify(ring.global_position.is_equal_approx(at), "a ring starts at its world point")
	verify(absf(ring.scale.x - 0.25) < 0.001, "a ring starts at its own radius")

	# Aura: loops on its body and follows it.
	aura = Fx.aura(actor, Elements.VOID, {"count": 8, "radius": 0.7, "height": 1.0})
	verify(aura is CPUParticles3D and aura.get_parent() == actor, "an aura is a particle child of its body")
	verify(aura.emitting and not aura.one_shot and is_equal_approx(aura.preprocess, aura.lifetime), "an aura loops and starts full")
	verify(aura.emission_shape == CPUParticles3D.EMISSION_SHAPE_RING and is_equal_approx(aura.emission_ring_radius, 0.7) and absf(aura.position.y - 1.0) < 0.001, "an aura is a ring at its height around the body")
	verify(aura.amount == 8 and aura.mesh.material == Fx.particle_material(Fx.DOT), "an aura takes its count and default dot shape")
	var aura_haze: Node = aura.get_node_or_null("FxAuraHaze")
	verify(aura_haze is CPUParticles3D and aura_haze.mesh.material == Fx.particle_material(Fx.WISP) and aura_haze.emitting, "a void aura adds a low haze of wisps")
	aura_timed = Fx.aura(actor, Elements.LIGHTNING, {"duration": 0.12})
	verify(aura_timed != null and aura_timed.get_parent() == actor and aura_timed.get_node_or_null("FxAuraHaze") == null, "a timed aura is built too and a spark element gets no wisp haze")

	# Zone: looping floor motes on a standalone host, and on a real zone.
	zone_host = Node3D.new()
	host.add_child(zone_host)
	zone_host.global_position = at
	zone_particles = Fx.zone(zone_host, Elements.FLAME, {"radius": 2.0, "count": 12})
	verify(zone_particles is CPUParticles3D and zone_particles.get_parent() == zone_host, "zone motes join their host")
	verify(zone_particles.emitting and not zone_particles.one_shot and is_equal_approx(zone_particles.emission_ring_radius, 1.8), "zone motes cover the disc and loop")
	verify(zone_particles.amount == 12 and zone_particles.mesh.material == Fx.particle_material(Fx.DOT), "zone motes take their count and default dot shape")
	var flame_field: Node = zone_particles.get_node_or_null("FlameField")
	verify(flame_field is Node3D and flame_field.get_child_count() >= 3, "a flame zone adds an animated flame field of several sheets")
	var first_quad: MeshInstance3D = null
	if flame_field != null and flame_field.get_child_count() > 0:
		first_quad = flame_field.get_child(0) as MeshInstance3D
	verify(first_quad != null and first_quad.mesh.material is ShaderMaterial and first_quad.mesh.material.shader.resource_path.ends_with("fx_flame.gdshader"), "each flame sheet is drawn by the flame shader")
	verify(zone_particles.get_node_or_null("FlameBody") is CPUParticles3D, "a flame zone adds flame tongue sprites")
	verify(zone_particles.get_node_or_null("FlameEmbers") is CPUParticles3D and zone_particles.get_node_or_null("FlameSmoke") is CPUParticles3D, "a flame zone adds rising embers and smoke")
	var flame_body := zone_particles.get_node_or_null("FlameBody") as CPUParticles3D
	verify(flame_body != null and flame_body.mesh.material == Fx.particle_material(Fx.FLAME) and flame_body.emitting, "flame tongues loop with the flame shape and the alpha material")
	verify(flame_body != null and flame_body.emission_shape == CPUParticles3D.EMISSION_SHAPE_POINTS and flame_body.emission_points.size() > 0, "flame tongues rise from points across the pool")
	var flame_embers := zone_particles.get_node_or_null("FlameEmbers") as CPUParticles3D
	verify(flame_embers != null and flame_embers.mesh.material == Fx.particle_material(Fx.STAR, true), "flame embers use the additive star shape")
	var bare_host := Node3D.new()
	host.add_child(bare_host)
	bare_host.global_position = at + Vector3(0.0, 0.0, 6.0)
	var bare_motes := Fx.zone(bare_host, Elements.FLAME, {"radius": 1.0, "count": 8, "dress": false})
	verify(bare_motes != null and bare_motes.get_child_count() == 0, "dress false builds bare motes with no dressing")
	bare_host.free()
	var shadow_zone := BleedZone.new()
	host.add_child(shadow_zone)
	shadow_zone.global_position = at + Vector3(0.0, 0.0, 7.0)
	var shadow_wisps := shadow_zone.get_node_or_null("FxZone/ShadowWisps") as CPUParticles3D
	verify(shadow_wisps != null and shadow_zone.get_node_or_null("FxZone/ShadowMotes") is CPUParticles3D, "a shadow zone adds creeping wisps and violet motes")
	verify(shadow_wisps != null and shadow_wisps.mesh.material == Fx.particle_material(Fx.WISP), "shadow wisps are soft alpha smoke rather than additive light")
	var lifted := 0
	var far := 0.0
	if shadow_wisps != null:
		for point in shadow_wisps.emission_points:
			if point.y >= 0.4:
				lifted += 1
			far = maxf(far, Vector2(point.x, point.z).length())
	verify(shadow_wisps != null and shadow_wisps.emission_points.size() >= 30 and lifted >= 10, "shadow wisps start lifted off the deck so they rise above the pool")
	verify(shadow_wisps != null and far >= BleedZone.RADIUS * 0.65, "shadow wisps start across the whole pool rather than one spot")
	verify(shadow_wisps != null and shadow_wisps.initial_velocity_min >= 0.5 and is_equal_approx(shadow_wisps.lifetime, 1.5), "shadow wisps climb fast and live long enough to clear the smear")
	shadow_zone.queue_free()
	var void_zone := VoidZone.new()
	host.add_child(void_zone)
	void_zone.global_position = at + Vector3(3.0, 0.0, 7.0)
	verify(void_zone.get_node_or_null("FxZone/VoidWisps") is CPUParticles3D and void_zone.get_node_or_null("FxZone/VoidMotes") is CPUParticles3D, "a void zone adds dark wisps and pale motes")
	void_zone.queue_free()
	var real_zone := StormZone.new()
	host.add_child(real_zone)
	real_zone.global_position = at
	var built := real_zone.get_node_or_null("FxZone")
	verify(built is CPUParticles3D and built.emitting, "a ground zone builds its element particles when it enters the scene")
	verify(built != null and is_equal_approx(built.emission_ring_radius, StormZone.RADIUS * 0.9), "the zone particles cover the zone radius")
	verify(built is CPUParticles3D and built.color_ramp is Gradient, "the zone particles take the zone element ramp")
	verify(built != null and built.get_node_or_null("StormSparks") is CPUParticles3D, "a storm field adds snapping sparks")
	var arcs: Node = built.get_node_or_null("FxArcs") if built != null else null
	verify(arcs != null and arcs.get("element") == Elements.LIGHTNING and is_equal_approx(float(arcs.get("radius")), StormZone.RADIUS), "a storm field adds looping lightning arcs of its radius")
	real_zone.queue_free()
	# A live arc field under a quiet host, so the test can watch it loop.
	arcs_host = Node3D.new()
	host.add_child(arcs_host)
	arcs_host.global_position = at + Vector3(0.0, 0.0, 9.0)
	arcs_node = load("res://fx_arcs.gd").new()
	arcs_node.name = "TestArcs"
	arcs_node.set("element", Elements.LIGHTNING)
	arcs_node.set("radius", 1.6)
	arcs_host.add_child(arcs_node)

	# Bolt: a jagged additive arc that fades and frees itself.
	var bolt_from := Vector3(here.x - 3.0, 0.4, here.z - 3.0)
	bolt_node = Fx.bolt(host, Elements.LIGHTNING, bolt_from, bolt_from + Vector3(2.0, 0.0, 0.6), {"life": 0.12, "seed": 7, "branches": 1})
	verify(bolt_node is MeshInstance3D and bolt_node.get_parent() == host, "a bolt joins its parent")
	verify(bolt_node != null and bolt_node.mesh is ImmediateMesh and bolt_node.mesh.get_surface_count() >= 2, "a bolt draws glow and core strips on an immediate mesh")
	verify(bolt_node != null and bolt_node.global_position.is_equal_approx(bolt_from), "a bolt starts at its world point")
	verify(bolt_node != null and bolt_node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "a bolt casts no shadow")
	verify(Fx.bolt(host, &"frost", bolt_from, bolt_from + Vector3.RIGHT) == null, "an unknown element builds no bolt")
	verify(Fx.bolt(host, Elements.LIGHTNING, bolt_from, bolt_from + Vector3(0.01, 0.0, 0.0)) == null, "a span too short to draw builds no bolt")

	# Projectile: visual, fires arrived and on_arrive, bursts on impact, frees itself.
	start_point = Vector3(here.x - 1.2, 0.9, here.z)
	end_point = start_point + Vector3(1.5, 0.0, 0.0)
	projectile = Fx.projectile(host, Elements.FLAME, start_point, {
		"direction": Vector3.RIGHT, "speed": 12.0, "range": 1.5,
		"impact_life": 0.5, "on_arrive": Callable(self, "record_arrival"),
	})
	verify(projectile is Node3D and projectile.get_parent() == host, "a projectile joins its parent")
	verify(projectile.get("direction") == Vector3.RIGHT and is_equal_approx(projectile.speed, 12.0) and is_equal_approx(projectile.distance, 1.5), "a projectile takes its direction, speed and range")
	verify(projectile.get_node_or_null("Head") is MeshInstance3D and projectile.get_node_or_null("Trail") is CPUParticles3D, "a projectile has a glowing head and a trail")
	verify(projectile.global_position.is_equal_approx(start_point), "a projectile starts at its world point")
	projectile.connect("arrived", Callable(self, "record_signal"))


func check_after() -> void:
	verify(not is_instance_valid(burst), "a burst frees itself when its life ends")
	verify(not is_instance_valid(plain_burst), "a burst with custom options frees itself when its life ends")
	verify(children_named(host, "FxFlash") == 0, "every burst flash frees itself")
	verify(not is_instance_valid(bolt_node), "a bolt frees itself when its flash ends")
	verify(not is_instance_valid(ring), "a ring frees itself when its life ends")
	verify(is_instance_valid(aura) and aura.is_inside_tree(), "an aura without duration stays until its owner frees it")
	verify(not is_instance_valid(aura_timed), "a timed aura frees itself when its time ends")
	verify(arrival.size() == 1 and signal_at.size() == 1, "a projectile announces its arrival through the signal and the callback")
	if arrival.size() == 1:
		verify(arrival[0].is_equal_approx(end_point), "a projectile arrives at the end of its range")
	verify(not is_instance_valid(projectile), "a projectile frees itself on arrival")
	var impact: CPUParticles3D = null
	for child in host.get_children():
		if child is CPUParticles3D and child.name == "FxBurst" and arrival.size() == 1 and child.global_position.is_equal_approx(end_point):
			impact = child
	verify(impact != null, "a projectile leaves an impact burst where it arrives")
	verify(is_instance_valid(burst_long), "a longer burst is still playing while the shorter one is gone")
	verify(zone_particles != null and is_instance_valid(zone_particles), "zone motes live while their host lives")
	var field: Node = zone_particles.get_node_or_null("FlameField") if zone_particles != null else null
	var sheet: MeshInstance3D = null
	if field != null and field.get_child_count() > 0:
		sheet = field.get_child(0) as MeshInstance3D
	var sheet_mat: ShaderMaterial = null
	if sheet != null and sheet.mesh != null:
		sheet_mat = sheet.mesh.material as ShaderMaterial
	verify(sheet_mat != null and float(sheet_mat.get_shader_parameter("seconds")) > 0.05, "flame sheets advance their shader clock")
	verify(arcs_node != null and arcs_node.get_child_count() >= 1, "an arc field keeps spawning bolts while it runs")
	var spawned_arc: MeshInstance3D = null
	if arcs_node != null and arcs_node.get_child_count() > 0:
		spawned_arc = arcs_node.get_child(0) as MeshInstance3D
	verify(spawned_arc != null and spawned_arc.mesh is ImmediateMesh and spawned_arc.mesh.get_surface_count() >= 2, "each spawned arc is a glow and core bolt mesh that frees itself")
	verify(long_anchors(arcs_node) >= 1, "an arc field always keeps a long bright bolt alive across it")
	verify(arcs_node != null and float(arcs_node.get("anchor_life")) > float(arcs_node.get("anchor_overlap")) and float(arcs_node.get("anchor_overlap")) > 0.0, "the long bolt carries over before it fades so the field never goes without one")
	if arcs_node != null:
		for child in arcs_node.get_children():
			if child.has_meta(&"anchor"):
				long_anchor = child as MeshInstance3D
				long_anchor_seen = true
				break
	zone_host.free()
	verify(not is_instance_valid(zone_particles), "zone motes die with their host")
	aura.queue_free()
	if impact != null:
		impact.queue_free()
	if is_instance_valid(burst_long):
		burst_long.queue_free()


func check_handover() -> void:
	verify(long_anchor_seen and not is_instance_valid(long_anchor), "a long bolt frees itself when its life ends")
	verify(long_anchors(arcs_node) >= 1, "a new long bolt takes over when the last one ends so one is always alive")
	if arcs_host != null:
		arcs_host.free()


func _physics_process(_delta):
	if not current_scene:
		return false
	actor = current_scene.get_node("Dabik")
	stage = current_scene.get_node("Stage")
	host = current_scene
	tick += 1
	if tick == 1:
		check_parts()
		current_scene.get_node("HUD/Title").begin()
		stage.stop()
		# The build boots behind the title card, which holds the tree paused:
		# press Enter the way a player does so the title lets the scene go.
		var enter := InputEventKey.new()
		enter.keycode = KEY_ENTER
		enter.physical_keycode = KEY_ENTER
		enter.pressed = true
		Input.parse_input_event(enter)
		var release := InputEventKey.new()
		release.keycode = KEY_ENTER
		release.physical_keycode = KEY_ENTER
		Input.parse_input_event(release)
		Input.flush_buffered_events()
		return false
	if tick == 2:
		check_scene()
		return false
	if tick == 24:
		check_after()
		return false
	if tick == 52:
		check_handover()
		print("CHECKS ", missed, " failed")
		preload("res://tests/finish_run.gd").finish(self, bool(missed))
	return false
