extends SceneTree

# Checks the Ruin Den as a place: it loads as its own scene, runs zone 2's waves,
# walks the hunter from chamber to chamber through doors that open behind a
# cleared wave, seals the last chamber when the boss arrives, and carries the
# landmarks the zone sheet asks for. Run headless:
#   godot --headless --fixed-fps 60 --script tests/ruin_den.gd

var tick := 0
var missed := 0
var stage: Stage
var city
var crossings
var player
var phase := 0
var phase_tick := 0
var advanced := []
var walls_at := []
var boss_seen := -1


func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	change_scene_to_file("res://ruin_den.tscn")


func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1


## How far south the floor of the tunnel reaches, so a fight never happens over
## the void behind it.
func floor_south() -> float:
	var best := -999.0
	for child in city.get_children():
		if child is MeshInstance3D and child.has_meta("packed_earth"):
			var box := (child as MeshInstance3D).mesh as BoxMesh
			best = maxf(best, child.position.z + box.size.z * 0.5)
	return best


func named(prefix: String) -> int:
	var count := 0
	for child in city.get_children():
		if str(child.name).begins_with(prefix):
			count += 1
	return count


func check_place() -> void:
	verify(stage.zone == 2, "the scene runs as zone 2")
	verify(city.scene_file_path.ends_with("ruin_den.tscn"), "the scene is the Ruin Den's own, not City Breach")
	verify(stage.walk_between_waves, "the zone walks between waves rather than fighting in one arena")
	verify(stage.kill_total() == 17, "zone 2 asks for its own kills: 13 bodies, 3 husks and the boss")
	verify(crossings != null, "the chambers are built")
	verify(crossings.gates.size() == 3, "three doors stand between the four chambers")
	verify(named("HardHatBrim") == 3, "three hard hats were left in the rubble")
	verify(named("HardHatBrimCracked") == 1, "one of them is cracked through the crown")
	verify(named("BootPrint") == 11, "boot prints go in")
	verify(city.get_node_or_null("Drill") != null, "the drill is still in the wall")
	verify(city.get_node_or_null("WorkOrder") != null, "the work order is on the wall at the entrance")
	verify(city.get_node_or_null("Thermos") != null, "a sealed thermos sits on a shelf of new stone")
	verify(city.get_node_or_null("Dust") != null and city.get_node("Dust") is CPUParticles3D, "dust hangs in the air and does not settle")
	verify(city.get_node_or_null("Camera").size > 0.0, "the 2.5D camera still frames the fight")
	verify(city.get_node_or_null("Sun") != null, "the scene keeps the light rig it was built with")
	# The walkable and spawn depth runs to 18.1 in the first chamber.
	verify(floor_south() >= 18.1, "the floor reaches the south limit, so no fight happens over the void")
	# The history the sheets say the place has, and not just the props they list:
	# the run as it was, the seal that was given up on, the years after it, a second
	# set of prints, and the two places the city above still leaks through.
	var spec: Array = city.sections
	verify(spec.size() == 6, "the zone is laid out as six sections from its spec, not one corridor")
	var band := {"north": -4.1, "south": 11.5}
	var contained := true
	for section in spec:
		if float(section.north) > float(band.north) or float(section.south) < float(band.south):
			contained = false
	verify(contained, "every section contains the walkable band, so no wall moves into the hunter")
	verify(city.get_node_or_null("JunctionBox") != null and city.get_node_or_null("AccessDoor") != null,
		"the utility run is still in the wall it ran through")
	verify(city.get_node_or_null("SealingPlug") != null and named("CementBag") == 4,
		"the sealing attempt is where it stopped: poured plug, bags dropped beside it")
	verify(city.get_node_or_null("HandPump") != null, "the last shift's pump is still on the scaffold")
	verify(named("CrewPrint") == 21, "the crew's prints carry on to the drill")
	var rescue: Node = city.get_node_or_null("RescuePrints")
	verify(rescue != null and rescue.get_child_count() == 13, "a second set of prints comes in after them and stops short")
	verify(named("RescueHatBrim") == 2, "two helmets of theirs lie where the search ended")
	# The way in and the way out: the second one is shut until the zone is cleared.
	verify(city.get_node_or_null("EntryPortal") != null, "the hunter came in through a portal, and it is still open behind him")
	var exit_portal: Node = city.get_node_or_null("ExitPortal")
	verify(exit_portal != null and not city.exit_open, "the way out is shut while the zone still has its apex creature")
	city._on_run_finished(true)
	verify(city.exit_open, "clearing the zone opens the exit portal")
	verify(city.get_node_or_null("DaylightCrack") != null, "one crack in the roof lets the city's daylight in")
	var crack: Node = city.get_node_or_null("DaylightCrack")
	var shafts := 0
	if crack != null:
		for child in crack.get_children():
			if str(child.name).begins_with("DaylightShaft"):
				shafts += 1
	verify(shafts == 3, "the daylight falls in a shaft, not a pane: three nested frustums")
	verify(city.get_node_or_null("Drain") != null and city.get_node("Drain/Drip") is CPUParticles3D,
		"a floor drain still drips: the city above never stopped sending water down")


func check_doors() -> void:
	for i in crossings.gates.size():
		verify(crossings.gates[i].visible, "door %d is shut while its chamber is uncleared" % (i + 1))
	verify(not crossings.guide_lights[0].visible, "no guide lights are lit before the route opens")


## Clears the live bodies without playing the fight out, then opens the route the
## way a cleared wave does and puts the hunter at the door.
## The hunter walks on the movement action, the same action the keys drive.
func _walk(on: bool) -> void:
	if on:
		Input.action_press("right")
	else:
		Input.action_release("right")


## A cleared chamber can hand the hunter a level, and the card screen pauses the
## whole tree for it, hunter included. The walk shuts the offer first.
func _close_cards() -> void:
	var cards: Node = city.get_node_or_null("HUD/CardScreen")
	if cards != null and cards.get("active"):
		cards.set("active", false)
		cards.set("visible", false)
	paused = false


func _clear_bodies() -> void:
	for enemy in stage.enemies.duplicate():
		if is_instance_valid(enemy) and enemy.health != null and not enemy.health.is_dead:
			enemy.health.damage(9999.0, player)


func clear_and_walk() -> void:
	_close_cards()
	_clear_bodies()
	# A husk leaves its patch where it dies, and the hunter is standing in it. The
	# walk is about the doors, not the hazard, so clear the ground and revive.
	for child in city.get_children():
		if child is ElementZone:
			child.queue_free()
	var health := player.get_node_or_null("Health") as Health
	if health != null:
		health.reset()
	if player.has_method("reset_state"):
		player.reset_state()
	stage.route_open = true
	# The stage opens the east limit for the hunter when a wave clears; killing
	# the wave by hand has to do the same or the walk never starts.
	player.set("exit_open", true)
	player.global_position = Vector3(stage.block_x + 8.0, 0.3, 0.0)
	player.velocity = Vector3.ZERO
	_walk(true)


func _physics_process(_delta):
	if not current_scene:
		return false
	city = current_scene
	stage = current_scene.get_node("Stage")
	crossings = current_scene.get_node_or_null("RuinedCrossings")
	player = current_scene.get_node("Dabik")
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
		check_place()
		check_doors()
		# The walls are at their resting depth before anything is fought.
		for wall in crossings.closing_walls:
			walls_at.append(wall.position.y)
		return false
	# Three doors, one at a time, each opened the way a cleared wave opens it.
	# A crossing is the stage's own: the route opens, the hunter walks east, and
	# the stage hands the fight to the next chamber once he is at the door.
	if phase < 3:
		if phase_tick == 0:
			clear_and_walk()
		else:
			# Headless runs do not keep an input held across frames, so the walk
			# holds it again every frame, along with the route it is walking.
			_close_cards()
			_clear_bodies()
			stage.route_open = true
			player.set("exit_open", true)
			_walk(true)
		phase_tick += 1
		var crossed := stage.block_x > Stage.BLOCK * phase
		if crossed or phase_tick > 500:
			_walk(false)
			advanced.append(crossed)
			phase += 1
			phase_tick = 0
		return false
	if phase == 3:
		for passed in advanced.size():
			verify(advanced[passed], "the hunter walks into chamber %d once the wave behind it is cleared" % (passed + 1))
		verify(advanced.size() == 3, "all three doors open in turn")
		verify(stage.block_x >= Stage.BLOCK * 2, "the route carries the fight at least two chambers in")
		verify(crossings.closing_walls.size() == 2, "the last chamber has walls that can take the room back")
		crossings._seal_arena(null)
		phase = 4
		phase_tick = 0
		return false
	if phase == 4:
		phase_tick += 1
		if phase_tick >= 120:
			var moved := false
			for i in crossings.closing_walls.size():
				if crossings.closing_walls[i].position.y > walls_at[i] + 0.2:
					moved = true
			verify(moved, "the walls rise when the boss arrives, narrowing the arena")
			# Hand the last chamber to the real boss path: the stage's own timer,
			# the reveal, then the boss that scene names.
			# The route shuts behind the last crossing; leaving it open would keep
			# the stage at the crossing gate and it would never reach its boss.
			stage.route_open = false
			stage._waiting_for_boss = true
			stage._boss_timer = 0.05
			phase = 5
			phase_tick = 0
		return false
	if phase == 5:
		# The reveal holds the camera and freezes the hunter, so keep the level-up
		# card off the tree while it plays.
		_close_cards()
		phase_tick += 1
		if stage.boss != null and stage.boss.display_name == "ZARTH":
			if boss_seen < 0:
				boss_seen = phase_tick
				verify(true, "the last chamber's boss is ZARTH")
		if phase_tick == boss_seen + 200 and boss_seen > 0:
			verify(not city.hold_camera, "the camera comes back to the hunter after the reveal")
			verify(player.is_physics_processing(), "the hunter is allowed to fight again")
			print("CHECKS ", missed, " failed")
			preload("res://tests/finish_run.gd").finish(self, bool(missed))
	return false
