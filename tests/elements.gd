extends SceneTree

# Checks the element table and the ground zones built on it: the five elements,
# FirePool and BleedZone on the shared ElementZone base, the new VoidZone and
# StormZone, Stage.open_zone and the element hazard each later zone gives its
# husks. Run headless:
#   godot --headless --fixed-fps 60 --script tests/elements.gd

var tick := 0
var missed := 0
var actor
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


func check_table() -> void:
	var ids := Elements.ids()
	verify(ids.size() == 5, "the element table holds five elements")
	for id in [Elements.SHADOW, Elements.FLAME, Elements.LIGHTNING, Elements.THUNDER, Elements.VOID]:
		verify(Elements.exists(id), "the table knows %s" % id)
		verify(Elements.name_of(id) != "", "%s has a name" % id)
		verify(Elements.color_of(id) != Color.WHITE, "%s has its own colour" % id)
		verify(Elements.hot_of(id).get_luminance() > Elements.soft_of(id).get_luminance(), "%s has a hot tone above its soft tone" % id)
	verify(Elements.name_of(Elements.SHADOW) == "Shadow" and Elements.name_of(Elements.FLAME) == "Flame", "shadow and flame keep their names")
	verify(Elements.name_of(Elements.LIGHTNING) == "Lightning" and Elements.name_of(Elements.THUNDER) == "Thunder" and Elements.name_of(Elements.VOID) == "Void", "lightning, thunder and void keep their names")
	verify(Elements.status_of(Elements.SHADOW) == &"bleed" and Elements.status_of(Elements.FLAME) == &"burn", "shadow bleeds and flame burns")
	verify(Elements.status_of(Elements.LIGHTNING) == &"slow" and Elements.status_of(Elements.THUNDER) == &"stun", "lightning slows and thunder stuns")
	verify(Elements.status_of(Elements.VOID) == &"", "void leaves no lasting status")
	verify(not Elements.exists(&"frost"), "the table refuses an unknown element")
	verify(Elements.name_of(&"frost") == "" and Elements.color_of(&"frost") == Color.WHITE and Elements.status_of(&"frost") == &"", "an unknown element falls back safely")
	verify(Elements.hot_of(&"frost") == Color.WHITE and Elements.soft_of(&"frost") == Color(0.5, 0.5, 0.5), "an unknown element keeps its tones safe too")
	# Flame keeps the orange the fire pool was drawn with, shadow the violet of
	# the bleed zone, and void and lightning the energy colours of the zone
	# sheets: the Shadow Core's violet void and the Thunder Spire's blue storm.
	verify(Elements.color_of(Elements.FLAME).is_equal_approx(Color(1.0, 0.38, 0.12)), "flame keeps the fire pool orange")
	verify(Elements.color_of(Elements.SHADOW).is_equal_approx(Color(0.55, 0.28, 1.0)), "shadow keeps the bleed zone violet")
	verify(Elements.color_of(Elements.VOID).is_equal_approx(Color(0.74, 0.44, 1.0)), "void keeps the Shadow Core violet")
	verify(Elements.color_of(Elements.LIGHTNING).is_equal_approx(Color(0.55, 0.92, 1.0)), "lightning keeps the Thunder Spire blue")
	var unique := {}
	for id in ids:
		unique[Elements.color_of(id)] = true
	verify(unique.size() == ids.size(), "no two elements share a colour")


func check_zones() -> void:
	var fire := FirePool.new()
	verify(fire is ElementZone, "the fire pool is a ground zone of the element base")
	verify(fire.element == Elements.FLAME and fire.affects_player and not fire.affects_enemies, "the fire pool is flame and burns only the player")
	verify(fire.radius == FirePool.RADIUS and fire.duration == FirePool.DURATION and fire.tick_interval == FirePool.TICK_INTERVAL and fire.tick_damage == FirePool.TICK_DAMAGE, "the fire pool keeps its authored numbers")
	verify(is_equal_approx(fire.jump_clear, FirePool.JUMP_CLEAR), "a jump clears the fire pool")
	fire.free()

	var bleed := BleedZone.new()
	verify(bleed is ElementZone, "the bleed zone is a ground zone of the element base")
	verify(bleed.element == Elements.SHADOW and bleed.affects_enemies and not bleed.affects_player, "the bleed zone is shadow and strikes only enemies")
	verify(bleed.boss_move == &"trail", "a bleed zone still credits the boss trail move")
	verify(bleed.radius == BleedZone.RADIUS and bleed.tick_damage == BleedZone.TICK_DAMAGE and bleed.duration == BleedZone.DURATION and bleed.tick_interval == BleedZone.TICK_INTERVAL, "the bleed zone keeps its authored numbers")
	bleed.setup(null, null, 9.0, 2.5)
	verify(bleed.tick_damage == 9.0 and bleed.duration == 2.5 and bleed.time_left == 2.5, "setup still overrides bleed damage and life")
	bleed.free()

	var storm := StormZone.new()
	verify(storm is ElementZone and storm.element == Elements.LIGHTNING, "the storm field is a lightning ground zone")
	verify(storm.affects_player and storm.affects_enemies, "the storm field strikes both sides")
	verify(is_equal_approx(storm.jump_clear, StormZone.JUMP_CLEAR), "a jump clears the storm field")
	verify(storm.boss_move == &"", "the storm field adds no boss move")
	verify(storm.radius == StormZone.RADIUS and storm.duration == StormZone.DURATION and storm.tick_interval == StormZone.TICK_INTERVAL and storm.tick_damage == StormZone.TICK_DAMAGE, "the storm field carries its own numbers")
	storm.free()

	var rift := VoidZone.new()
	verify(rift is ElementZone and rift.element == Elements.VOID, "the void rift is a void ground zone")
	verify(rift.affects_player and rift.affects_enemies, "the void rift strikes both sides")
	verify(rift.jump_clear == 0.0, "no jump clears the void rift")
	verify(rift.boss_move == &"", "the void rift adds no boss move")
	verify(rift.radius == VoidZone.RADIUS and rift.duration == VoidZone.DURATION and rift.tick_interval == VoidZone.TICK_INTERVAL and rift.tick_damage == VoidZone.TICK_DAMAGE, "the void rift carries its own numbers")
	rift.free()


func check_scene() -> void:
	var here: Vector3 = actor.global_position
	# Stage.open_zone builds the zone by element in the arena.
	var rift: VoidZone = stage.open_zone(Elements.VOID, here, actor) as VoidZone
	verify(rift != null and rift.stage == stage and rift.source == actor, "Stage.open_zone opens a void rift that belongs to the stage")
	if rift == null:
		return
	verify(current_scene.get_children().has(rift), "the rift joins the arena")
	verify(rift.get_node_or_null("FxZone") is CPUParticles3D, "a ground zone builds its element particles")
	verify(stage.open_zone(Elements.THUNDER, here) == null, "thunder has no ground zone to open yet")
	verify(stage.open_zone(&"frost", here) == null, "an unknown element opens no zone")

	# A live enemy on the road the zones can hit.
	var husk := (load("res://husk.tscn") as PackedScene).instantiate() as Enemy
	current_scene.add_child(husk)
	husk.set_physics_process(false)
	husk.global_position = Vector3(here.x, 0.0, here.z)
	stage.enemies.append(husk)

	# Void strikes both sides.
	actor.health.invulnerability_left = 0.0
	var before: float = actor.health.current_health
	rift._tick()
	verify(is_equal_approx(actor.health.current_health, before - VoidZone.TICK_DAMAGE), "the void rift hurts the player standing in it")
	verify(is_equal_approx(husk.health.current_health, husk.health.max_health - VoidZone.TICK_DAMAGE), "the void rift hurts an enemy standing in it")

	# Storm strikes both sides and a jump clears it for the player.
	var storm: StormZone = stage.open_zone(Elements.LIGHTNING, here, actor) as StormZone
	verify(storm != null and storm.element == Elements.LIGHTNING, "Stage.open_zone opens a storm field")
	if storm == null:
		return
	actor.health.invulnerability_left = 0.0
	actor.global_position = Vector3(here.x, StormZone.JUMP_CLEAR + 0.5, here.z)
	before = actor.health.current_health
	storm._tick()
	verify(actor.health.current_health == before, "a jumping player avoids the storm field")
	actor.global_position = Vector3(here.x, 0.0, here.z)
	actor.health.invulnerability_left = 0.0
	before = actor.health.current_health
	var husk_before: float = husk.health.current_health
	storm._tick()
	verify(is_equal_approx(actor.health.current_health, before - StormZone.TICK_DAMAGE), "a standing player is struck by the storm field")
	verify(is_equal_approx(husk.health.current_health, husk_before - StormZone.TICK_DAMAGE), "the storm field strikes an enemy too")

	# Fire burns the player only; shadow hits enemies only.
	var fire: FirePool = stage.open_zone(Elements.FLAME, here, actor) as FirePool
	var bleed: BleedZone = stage.open_zone(Elements.SHADOW, here, actor) as BleedZone
	verify(fire != null and bleed != null, "Stage.open_zone opens the fire pool and the bleed zone")
	if fire == null or bleed == null:
		return
	actor.health.invulnerability_left = 0.0
	before = actor.health.current_health
	husk_before = husk.health.current_health
	bleed._tick()
	verify(actor.health.current_health == before, "the bleed zone leaves the player alone")
	verify(is_equal_approx(husk.health.current_health, husk_before - BleedZone.TICK_DAMAGE), "the bleed zone strikes an enemy")
	actor.health.invulnerability_left = 0.0
	before = actor.health.current_health
	husk_before = husk.health.current_health
	fire._tick()
	verify(is_equal_approx(actor.health.current_health, before - FirePool.TICK_DAMAGE), "the fire pool burns the player")
	verify(husk.health.current_health == husk_before, "the fire pool leaves an enemy alone")


func check_hazards() -> void:
	var body := (load("res://husk.tscn") as PackedScene).instantiate() as Enemy
	current_scene.add_child(body)
	body.set_physics_process(false)
	verify(body.hazard_scene != null and body.hazard_scene.resource_path.ends_with("fire_pool.tscn"), "a husk is built with the fire pool")
	var base_hazard := body.hazard_scene
	stage.zone = 1
	stage._scale_enemy(body)
	verify(body.hazard_scene == base_hazard, "zone 1 keeps the fire pool the husk was built with")
	stage.zone = 2
	stage._scale_enemy(body)
	verify(body.hazard_scene.resource_path.ends_with("fire_pool.tscn"), "a Ruin Den husk keeps the fire pool")
	stage.zone = 3
	stage._scale_enemy(body)
	verify(body.hazard_scene.resource_path.ends_with("void_zone.tscn"), "a Shadow Core husk leaves a void rift")
	stage.zone = 4
	stage._scale_enemy(body)
	verify(body.hazard_scene.resource_path.ends_with("storm_zone.tscn"), "a Thunder Spire husk leaves a storm field")
	stage.zone = 1
	body.queue_free()


func _physics_process(_delta):
	if not current_scene:
		return false
	actor = current_scene.get_node("Dabik")
	stage = current_scene.get_node("Stage")
	tick += 1
	if tick == 1:
		check_table()
		check_zones()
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
		check_hazards()
		print("CHECKS ", missed, " failed")
		preload("res://tests/finish_run.gd").finish(self, bool(missed))
	return false
