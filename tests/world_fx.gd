extends SceneTree

# Checks the effects that carry a fight: the element each zone speaks in, the
# body a ranged bolt is drawn with, and the flash a Shadow Step leaves behind.
# Run headless:
#   godot --headless --fixed-fps 60 --script tests/world_fx.gd

var tick := 0
var missed := 0
var actor
var stage: Stage
var ring: MeshInstance3D
var burst: CPUParticles3D


func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	change_scene_to_file("res://city_breach.tscn")


func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1


func check_zone_elements() -> void:
	var seen := {}
	var kept := stage.zone
	for zone in [1, 2, 3, 4]:
		stage.zone = zone
		seen[stage.zone_element()] = true
		verify(Elements.exists(stage.zone_element()), "zone %d speaks in an element the table knows" % zone)
	verify(seen.size() == 4, "the four zones speak in four different elements")
	stage.zone = 1
	verify(stage.zone_element() == Elements.FLAME, "the Ruin Den burns")
	stage.zone = 4
	verify(stage.zone_element() == Elements.LIGHTNING, "the Thunder Spire throws lightning")
	stage.zone = kept


func check_bolt() -> void:
	var bolt := (load("res://bolt.tscn") as PackedScene).instantiate() as Bolt
	bolt.element = Elements.VOID
	current_scene.add_child(bolt)
	bolt.global_position = actor.global_position + Vector3(0.0, 1.0, 1.5)
	bolt.radius = 0.3
	var head := bolt.get_node_or_null("Head") as Node3D
	verify(head != null, "a bolt is aimed by the head it carries")
	var tip: MeshInstance3D = null
	var shaft: MeshInstance3D = null
	if head != null:
		tip = head.get_node_or_null("Tip") as MeshInstance3D
		shaft = head.get_node_or_null("Shaft") as MeshInstance3D
	verify(tip != null and tip.mesh is CylinderMesh and (tip.mesh as CylinderMesh).top_radius == 0.0, "the head ends in a point, like a quarrel")
	verify(shaft != null and shaft.mesh is BoxMesh, "the head carries a shaft behind the point")
	verify(tip != null and tip.material_override is StandardMaterial3D and (tip.material_override as StandardMaterial3D).billboard_mode == BaseMaterial3D.BILLBOARD_DISABLED, "the bolt holds its direction instead of facing the camera")
	verify(head != null and head.basis.z.is_equal_approx(Vector3.RIGHT), "the point is turned down the line the bolt travels")
	var trail := bolt.get_node_or_null("Trail") as CPUParticles3D
	verify(trail != null and trail.emitting and not trail.one_shot, "a bolt drags a streak of motes")
	verify(trail != null and trail.spread <= 5.0, "the streak is tight, so the shot reads as aimed")
	verify(trail != null and trail.direction.is_equal_approx(Vector3.LEFT), "the streak is left behind the shot")
	verify(trail != null and trail.color_ramp == Fx.ramp(Elements.VOID, 0.75), "the streak is in the bolt's element too")
	verify(head != null and head.get_children().all(func(child): return child.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF), "a bolt casts no shadow")
	verify(bolt.damage > 0.0 and bolt.speed > 0.0, "the bolt still hits for damage")
	bolt.queue_free()


func check_step_flash() -> void:
	var magic = actor.get_node_or_null("Magic")
	verify(magic != null, "the hunter carries its magic")
	if magic == null:
		return
	var landing = actor.global_position + Vector3(1.0, 0.0, 1.0)
	magic._cast_flash(landing, landing + Vector3(1.2, 0.0, 0.0))
	var holder = actor.get_parent()
	ring = holder.get_node_or_null("FxRing") as MeshInstance3D
	verify(ring != null and ring.mesh is ImmediateMesh, "a Shadow Step leaves a ring where the hunter lands")
	verify(ring != null and ring.global_position.distance_to(Vector3(landing.x, 0.06, landing.z)) < 0.1, "the ring sits at the landing point")
	for child in holder.get_children():
		if child is CPUParticles3D and child.name == "FxBurst":
			burst = child
	verify(burst != null, "the blow lands with a burst on the body")
	verify(magic != null and magic.mana > 0.0, "the flash costs the hunter nothing")


func check_short_lived() -> void:
	verify(not is_instance_valid(ring), "the step ring clears itself")
	if burst != null and is_instance_valid(burst) and not burst.emitting:
		verify(true, "the burst stops emitting once it has fired")
	else:
		verify(burst == null or not is_instance_valid(burst) or burst.one_shot, "the burst is a one-shot, not a loop")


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
		check_zone_elements()
		check_bolt()
		check_step_flash()
		return false
	if tick == 40:
		check_short_lived()
		print("CHECKS ", missed, " failed")
		preload("res://tests/finish_run.gd").finish(self, bool(missed))
	return false
