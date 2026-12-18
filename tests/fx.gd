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
var ring: MeshInstance3D
var aura: CPUParticles3D
var aura_timed: CPUParticles3D
var projectile
var zone_particles: CPUParticles3D
var zone_host: Node3D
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
	verify(Fx.FORMS.size() == 5 and Fx.FORMS.has(Fx.BURST) and Fx.FORMS.has(Fx.RING) and Fx.FORMS.has(Fx.AURA) and Fx.FORMS.has(Fx.PROJECTILE) and Fx.FORMS.has(Fx.ZONE), "five forms are listed: burst, ring, aura, projectile and zone")
	verify(Fx.SHAPES.size() == 3 and Fx.SHAPES.has(Fx.DOT) and Fx.SHAPES.has(Fx.STAR) and Fx.SHAPES.has(Fx.SHARD), "three shapes are listed: dot, star and shard")
	for form in Fx.FORMS:
		var copy := Fx.defaults(form)
		verify(not copy.is_empty(), "form %s has default options" % form)
		copy["mutated"] = true
		verify(not Fx.defaults(form).has("mutated"), "defaults of %s are a fresh copy" % form)
	verify(Fx.defaults(&"frost").is_empty(), "an unknown form has no defaults")
	verify(Fx.defaults(Fx.BURST).has("count") and Fx.defaults(Fx.RING).has("grow") and Fx.defaults(Fx.AURA).has("height") and Fx.defaults(Fx.PROJECTILE).has("range") and Fx.defaults(Fx.ZONE).has("radius"), "every form carries its own options")
	var dot := Fx.shape_texture(Fx.DOT)
	var star := Fx.shape_texture(Fx.STAR)
	verify(dot is Texture2D and star is Texture2D and dot != star, "each shape has its own texture")
	verify(Fx.shape_texture(Fx.DOT) == dot, "shape textures are cached and shared")
	verify(Fx.shape_texture(&"frost") == dot, "an unknown shape reads as the dot")
	var mat := Fx.particle_material(Fx.STAR)
	verify(mat.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED and mat.billboard_mode == BaseMaterial3D.BILLBOARD_ENABLED and mat.vertex_color_use_as_albedo, "particle materials are unshaded billboards tinted by vertex colour")
	verify(mat.albedo_texture == star and Fx.particle_material(Fx.STAR) == mat, "particle materials are cached per shape")
	var mesh := Fx.particle_mesh(Fx.DOT, 0.2)
	verify(mesh is QuadMesh and is_equal_approx(mesh.size.x, 0.2) and mesh.material == Fx.particle_material(Fx.DOT), "particle_mesh builds a quad with the shared material")
	var glow := Fx.glow_material(Elements.FLAME, Fx.SHARD)
	verify(glow.albedo_color == Elements.hot_of(Elements.FLAME) and glow.albedo_texture == Fx.shape_texture(Fx.SHARD), "glow materials are tinted hot in the element colour")
	verify(glow.billboard_mode == BaseMaterial3D.BILLBOARD_ENABLED and Fx.glow_material(Elements.FLAME, Fx.SHARD) == glow, "glow materials are cached per element and shape")
	var ramp := Fx.ramp(Elements.SHADOW, 0.5)
	verify(ramp is Gradient and ramp.get_color(0).is_equal_approx(Color(Elements.hot_of(Elements.SHADOW), 0.5)), "an element ramp starts at the hot tone")
	verify(ramp.get_color(ramp.get_point_count() - 1).a == 0.0, "an element ramp ends clear")
	verify(Fx.ramp(Elements.SHADOW, 0.5) == ramp, "ramps are cached")
	verify(Fx.ribbon_material().cull_mode == BaseMaterial3D.CULL_DISABLED and Fx.ribbon_material().vertex_color_use_as_albedo, "the ribbon material is double sided and colour driven")
	verify(Fx.ribbon_material() == Fx.ribbon_material(), "the ribbon material is shared")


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
	aura_timed = Fx.aura(actor, Elements.LIGHTNING, {"duration": 0.12})
	verify(aura_timed != null and aura_timed.get_parent() == actor, "a timed aura is built too")

	# Zone: looping floor motes on a standalone host, and on a real zone.
	zone_host = Node3D.new()
	host.add_child(zone_host)
	zone_host.global_position = at
	zone_particles = Fx.zone(zone_host, Elements.FLAME, {"radius": 2.0, "count": 12})
	verify(zone_particles is CPUParticles3D and zone_particles.get_parent() == zone_host, "zone motes join their host")
	verify(zone_particles.emitting and not zone_particles.one_shot and is_equal_approx(zone_particles.emission_ring_radius, 1.8), "zone motes cover the disc and loop")
	verify(zone_particles.amount == 12 and zone_particles.mesh.material == Fx.particle_material(Fx.DOT), "zone motes take their count and default dot shape")
	var real_zone := StormZone.new()
	host.add_child(real_zone)
	real_zone.global_position = at
	var built := real_zone.get_node_or_null("FxZone")
	verify(built is CPUParticles3D and built.emitting, "a ground zone builds its element particles when it enters the scene")
	verify(built != null and is_equal_approx(built.emission_ring_radius, StormZone.RADIUS * 0.9), "the zone particles cover the zone radius")
	verify(built is CPUParticles3D and built.color_ramp is Gradient, "the zone particles take the zone element ramp")
	real_zone.queue_free()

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
	zone_host.free()
	verify(not is_instance_valid(zone_particles), "zone motes die with their host")
	aura.queue_free()
	if impact != null:
		impact.queue_free()
	if is_instance_valid(burst_long):
		burst_long.queue_free()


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
		print("CHECKS ", missed, " failed")
		preload("res://tests/finish_run.gd").finish(self, bool(missed))
	return false
