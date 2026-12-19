extends SceneTree

# Checks that a zone brings its own content: its waves, its boss and its boss
# spawn, that zone 1 has not drifted from the authored set, and that a zone whose
# boss is not built falls back instead of breaking. Run headless:
#   godot --headless --fixed-fps 60 --script tests/zone_content.gd

var tick := 0
var missed := 0
var stage: Stage


func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	change_scene_to_file("res://city_breach.tscn")


func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1


func check_rows() -> void:
	verify(ZoneContent.waves_for(1) == Stage.WAVES, "zone 1 plays the waves the design notes authored")
	verify(ZoneContent.name_for(1) == "City Breach" and ZoneContent.name_for(2) == "Ruin Den", "zones are named for their places")
	verify(ZoneContent.name_for(3) == "Shadow Core" and ZoneContent.name_for(4) == "Thunder Spire", "the later zones keep their legacy names")
	verify(ZoneContent.name_for(9) == "City Breach", "an unknown zone falls back to the first row")
	var sizes := {}
	for zone in [1, 2, 3, 4]:
		var waves: Array = ZoneContent.waves_for(zone)
		var counts := []
		for wave in waves:
			counts.append(wave.size())
		sizes[zone] = counts
		verify(waves.size() == 3, "zone %d runs three waves" % zone)
	verify(sizes[1] == [4, 4, 3], "zone 1 keeps its authored counts")
	verify(sizes[2] == [5, 2, 6], "the Ruin Den opens with ranged pressure, then two blocks, then everything")
	verify(sizes[3] == [5, 4, 4], "the Shadow Core crowds the floor from the first wave")
	verify(sizes[4] == [6, 3, 6], "the Spire carries the most bodies of any zone")
	var total_bodies := 0
	for wave in ZoneContent.waves_for(4):
		total_bodies += wave.size()
	verify(total_bodies > 12, "the last zone fields more bodies than the first")


func check_pointers() -> void:
	verify(ZoneContent.boss_scene_for(1) != null and ZoneContent.boss_scene_for(1).resource_path.ends_with("vrael.tscn"), "zone 1 ends on VRAEL")
	verify(ZoneContent.boss_scene_for(2) != null and ZoneContent.boss_scene_for(2).resource_path.ends_with("zarth.tscn"), "zone 2 ends on ZARTH, who is built")
	for zone in [3, 4]:
		verify(ZoneContent.boss_scene_for(zone) == null, "zone %d has no boss scene of its own yet" % zone)
	verify(ZoneContent.boss_spawn_for(1) is Vector3, "zone 1 names where its boss walks in")
	verify(ZoneContent.kill_total(1, 0) == Stage.TOTAL, "zone 1 asks for the kills the stage already reports")
	verify(ZoneContent.kill_total(2, 1) == 13 + 3 + 1, "a zone's total counts its waves, its husks and its boss")


func check_formation() -> void:
	# The Spire's last wave brings three casters. A ring with two slots left the
	# third with no slot, and an unrung caster closes to melee instead of holding
	# its distance.
	var director := EnemyDirector.new()
	var casters := []
	for i in 3:
		var caster := (load("res://ranged.tscn") as PackedScene).instantiate() as Enemy
		caster.kind = &"ranged"
		caster.preferred_distance = 4.0
		current_scene.add_child(caster)
		caster.global_position = Vector3(-6.0 + 1.2 * float(i), 0.0, 2.0)
		director.register(caster)
		casters.append(caster)
	var player_at := Vector3.ZERO
	director.tick(player_at)
	var slots := []
	for caster in casters:
		var at: Vector3 = director.slot_position(caster)
		slots.append(at)
		verify(at.distance_to(player_at) > 0.5, "a third caster still gets a place to stand instead of the player's feet")
	verify(slots[0].distance_to(slots[1]) > 0.5 and slots[1].distance_to(slots[2]) > 0.5 and slots[0].distance_to(slots[2]) > 0.5, "three casters hold three different slots")
	for caster in casters:
		caster.queue_free()


func check_stage() -> void:
	var kept := stage.zone
	stage.zone = 1
	verify(stage.waves() == Stage.WAVES and stage.kill_total() == Stage.TOTAL, "a zone 1 stage reads the authored row")
	verify(stage.boss_scene() == Stage.BOSS_SCENE and stage.boss_spawn() == Stage.BOSS_SPAWN, "a zone 1 stage uses the shared boss and spawn")
	stage.zone = 2
	verify(stage.waves() == ZoneContent.waves_for(2), "a zone 2 stage fields the Ruin Den's waves")
	verify(stage.boss_scene() == ZoneContent.boss_scene_for(2) and stage.boss_scene() != Stage.BOSS_SCENE, "a zone 2 stage ends on its own boss, not on VRAEL")
	stage.zone = 3
	verify(stage.boss_scene() == Stage.BOSS_SCENE, "a zone with no boss of its own falls back to VRAEL instead of breaking")
	stage.zone = 2
	verify(stage.kill_total() == ZoneContent.kill_total(2, int(Stage.HUSKS_BY_ZONE.get(2, 0))), "a zone 2 stage counts its own kills")
	verify(stage.kill_total() != Stage.TOTAL, "the kill total is the zone's, not a constant every zone shares")
	stage.zone = kept


func _physics_process(_delta):
	if not current_scene:
		return false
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
		check_rows()
		check_pointers()
		check_formation()
		check_stage()
		print("CHECKS ", missed, " failed")
		preload("res://tests/finish_run.gd").finish(self, bool(missed))
	return false
