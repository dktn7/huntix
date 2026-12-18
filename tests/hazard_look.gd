extends SceneTree

# Checks the footprint a ground zone draws: a flat inked patch built by
# hazard.gdshader rather than a solid disc, one silhouette per element, sized so
# its visible edge lands on the edge that hurts, with drifting embers and the
# guards that keep a zone from spinning. Run headless:
#   godot --headless --fixed-fps 60 --script tests/hazard_look.gd

var tick := 0
var missed := 0
var actor
var stage: Stage
var zones := []
var ember_start := 0.0


func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	change_scene_to_file("res://city_breach.tscn")


func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1


func footprint_of(zone: ElementZone) -> MeshInstance3D:
	return zone.get_node_or_null("Disc") as MeshInstance3D


func material_of(zone: ElementZone) -> ShaderMaterial:
	var disc := footprint_of(zone)
	if disc == null:
		return null
	return disc.material_override as ShaderMaterial


func check_footprint() -> void:
	var here: Vector3 = actor.global_position
	var ids := [Elements.FLAME, Elements.SHADOW, Elements.VOID, Elements.LIGHTNING]
	for index in ids.size():
		var at := Vector3(here.x + 3.0 * (float(index) - 1.5), 0.0, here.z + 3.0)
		zones.append(stage.open_zone(ids[index], at, actor))
	verify(zones.size() == 4 and zones.all(func(zone): return zone != null), "every element with a ground zone opens one")
	var drawn := {}
	for zone in zones:
		if zone == null:
			continue
		var disc := footprint_of(zone)
		verify(disc != null and disc.mesh is PlaneMesh, "%s draws a flat footprint rather than a solid disc" % zone.element)
		if disc == null:
			continue
		var plane := disc.mesh as PlaneMesh
		verify(is_equal_approx(plane.size.x, zone.radius * ElementZone.FOOTPRINT_SCALE) and is_equal_approx(plane.size.y, zone.radius * ElementZone.FOOTPRINT_SCALE), "the %s footprint is drawn wider than its radius so the visible edge is the edge that hurts" % zone.element)
		var material := disc.material_override as ShaderMaterial
		verify(material != null and material.shader != null and material.shader.resource_path.ends_with("hazard.gdshader"), "the %s footprint is drawn by the hazard shader" % zone.element)
		if material == null:
			continue
		drawn[material.get_shader_parameter("shape")] = zone.element
		verify(material.get_shader_parameter("fill") == Elements.color_of(zone.element), "the %s footprint carries its element tone" % zone.element)
		verify(material.get_shader_parameter("hot") == Elements.hot_of(zone.element), "the %s footprint carries its hot tone" % zone.element)
		verify(material.get_shader_parameter("ink") == ElementZone.INK, "the %s footprint is inked with the shared outline" % zone.element)
		verify(disc.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "the %s footprint casts no shadow" % zone.element)
		verify(disc.get_parent() == zone, "the %s footprint belongs to its zone" % zone.element)
	verify(drawn.size() == 4, "the four elements are drawn as four different silhouettes")
	verify(ElementZone.SHAPES[Elements.FLAME] == 0.0 and ElementZone.SHAPES[Elements.SHADOW] == 1.0, "fire chars a round patch and shadow smears wide")
	verify(ElementZone.SHAPES[Elements.VOID] == 2.0 and ElementZone.SHAPES[Elements.LIGHTNING] == 3.0, "void tears a rift and lightning draws a ring")
	# The drawn hazard must mark every metre that damages, or the player pays for
	# ground nothing marked: the circle that hurts sits at `edge` in shader space
	# and coverage only fades past its own outline. Both halves are checked here.
	var shader := preload("res://hazard.gdshader") as Shader
	var first := material_of(zones[0])
	verify(is_equal_approx(float(first.get_shader_parameter("edge")) * ElementZone.FOOTPRINT_SCALE, 2.0), "the circle that hurts sits on the zone radius")
	var fade: Vector2 = first.get_shader_parameter("fade")
	verify(fade.x >= 1.0, "coverage holds across the whole circle that hurts before it fades")
	verify(fade.y > fade.x, "the footprint still fades out rather than ending on a cut")
	verify(shader.code.contains("reach = edge * (1. + amp * wag)"), "the outline only ever spills outward from the circle that hurts")
	# The footprint is an outline and a tone, never a flat wash of the colour.
	var flame := material_of(zones[0])
	if flame != null:
		ember_start = float(flame.get_shader_parameter("seconds"))
		verify(not (flame.get_shader_parameter("fill") as Color).is_equal_approx(ElementZone.INK), "the element tone is not the ink it is outlined with")


func layout_of(zone: ElementZone) -> Array:
	var out := []
	var dressing := zone.get_node_or_null("Dressing")
	if dressing == null:
		return out
	for child in dressing.get_children():
		out.append([child.name, child.position.snapped(Vector3.ONE * 0.01)])
	return out


func check_dressing() -> void:
	for zone in zones:
		if zone == null:
			continue
		var dressing := zone.get_node_or_null("Dressing") as Node3D
		verify(dressing != null, "%s leaves debris lying in it" % zone.element)
		if dressing == null:
			continue
		var chunks := 0
		var props := 0
		var inside := true
		for child in dressing.get_children():
			verify(child.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "no %s debris casts a shadow" % zone.element)
			if str(child.name).begins_with("Chunk"):
				chunks += 1
			elif str(child.name).begins_with("Prop"):
				props += 1
			if Vector2(child.position.x, child.position.z).length() > zone.radius:
				inside = false
		verify(chunks >= 4 and chunks <= HazardDressing.MAX_CHUNKS, "%s puts a handful of lumps down, not a field of them" % zone.element)
		verify(props == int(HazardDressing.PROPS.get(zone.element, 3)), "%s stands its own props among the debris" % zone.element)
		verify(inside, "every piece of %s debris lies inside the hazard it belongs to" % zone.element)
	var first: ElementZone = zones[0]
	var rebuilt := FirePool.new()
	current_scene.add_child(rebuilt)
	verify(layout_of(first) == layout_of(rebuilt) and layout_of(first).size() > 0, "a hazard of the same element breaks the same way twice")
	rebuilt.queue_free()


func check_guards() -> void:
	var odd := ElementZone.new()
	odd.element = &"frost"
	odd.radius = 1.2
	current_scene.add_child(odd)
	odd.global_position = actor.global_position + Vector3(0.0, 0.0, 7.0)
	verify(footprint_of(odd) != null, "a zone of an unknown element still draws a footprint")
	var odd_material := material_of(odd)
	verify(odd_material != null and odd_material.get_shader_parameter("shape") == 0.0, "an unknown element falls back to the burning patch")
	odd.queue_free()
	var double := zones[0] as ElementZone
	double._ensure_disc()
	var discs := 0
	for child in double.get_children():
		if child.name == "Disc":
			discs += 1
	verify(discs == 1, "a zone builds its footprint once however often it is asked")
	var paceless := FirePool.new()
	paceless.tick_interval = 0.0
	paceless.setup(actor, stage)
	verify(paceless.tick_interval >= 0.05, "a zone with no interval is given one instead of spinning forever")
	paceless.queue_free()


func check_embers() -> void:
	var flame := material_of(zones[0])
	if flame == null:
		verify(false, "the ember clock has a footprint to drive")
		return
	var now := float(flame.get_shader_parameter("seconds"))
	verify(now > ember_start and now > 0.1, "the embers drift while the zone is on the deck")


func _physics_process(_delta):
	if not current_scene:
		return false
	actor = current_scene.get_node("Dabik")
	stage = current_scene.get_node("Stage")
	tick += 1
	if tick == 1:
		current_scene.get_node("HUD/Title").begin()
		var enter := InputEventKey.new()
		enter.keycode = KEY_ENTER
		enter.physical_keycode = KEY_ENTER
		enter.pressed = true
		Input.parse_input_event(enter)
		Input.flush_buffered_events()
		return false
	if tick == 3:
		check_footprint()
		check_dressing()
		check_guards()
		return false
	if tick == 30:
		check_embers()
		print("CHECKS ", missed, " failed")
		preload("res://tests/finish_run.gd").finish(self, bool(missed))
	return false
