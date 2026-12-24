extends SceneTree

# The breed layer, checked as data: what each family changes, that a breed only
# names fields the move table already carries, and that zone 1 is left alone.
# Run headless:
#   godot --headless --fixed-fps 60 --script tests/enemy_breed.gd

var missed := 0

func _initialize() -> void:
	var standard: Dictionary = EnemyBreed.stats(EnemyBreed.STANDARD, 1)
	verify(is_equal_approx(standard["health"], 1.0)
		and is_equal_approx(standard["damage"], 1.0)
		and is_equal_approx(standard["speed"], 1.0)
		and int(standard["stagger"]) == 0, "the authored body multiplies nothing")
	verify(EnemyBreed.is_standard(EnemyBreed.STANDARD), "the authored breed is the standard one")
	verify(EnemyBreed.is_standard(&"not-a-breed"), "an unknown breed fights as the authored body")

	var base: Dictionary = EnemyAttack.move_for(&"grunt", &"swipe", EnemyBreed.STANDARD)
	var zone_grunt: Dictionary = EnemyAttack.move_for(&"grunt", &"swipe", EnemyBreed.ZONE)
	# The authored cone is what a sidestep is meant to clear; the playtest bots
	# moved it from 120 to 90, so the number below is the balance decision, and
	# the zone row under it is what a breed adds on top.
	verify(is_equal_approx(float(base["arc"]), 90.0), "the authored grunt swings 90 degrees")
	verify(is_equal_approx(float(zone_grunt["arc"]), 150.0),
		"a zone-variant grunt swings the wider arc the breed names")
	verify(is_equal_approx(float(zone_grunt["damage"]), float(base["damage"])),
		"a breed only rewrites the fields it names")
	verify(is_equal_approx(float(EnemyAttack.move_for(&"grunt", &"swipe", EnemyBreed.CORRUPTION)["damage"]), 1.25),
		"a corrupted grunt swings for a quarter more")
	verify(not EnemyAttack.move_for(&"grunt", &"swipe", EnemyBreed.ZONE).has("token"),
		"a breed cannot invent a field the swing does not carry")
	# The multiplier fields scale the base move; the absolute fields name a value.
	var slam: Dictionary = EnemyAttack.move_for(&"bruiser", &"slam", EnemyBreed.ZONE)
	verify(is_equal_approx(float(slam["reach"]), 1.0 * 1.15),
		"a breed's reach scales the base multiplier instead of replacing it")
	verify(is_equal_approx(float(EnemyAttack.move_for(&"grunt", &"swipe", EnemyBreed.ZONE)["telegraph"]), 1.0),
		"a breed that says nothing about a multiplier leaves it alone")
	var bolt: Dictionary = EnemyAttack.move_for(&"ranged", &"bolt", EnemyBreed.CORRUPTION)
	verify(is_equal_approx(float(bolt["damage"]), 1.25), "a corrupted bolt carries more damage")
	verify(is_equal_approx(float(EnemyAttack.move_for(&"ranged", &"bolt", EnemyBreed.ZONE)["active"]),
		float(EnemyAttack.move_for(&"ranged", &"bolt", EnemyBreed.STANDARD)["active"])),
		"a breed leaves alone the fields the fight does not read")

	var zone: Dictionary = EnemyBreed.stats(EnemyBreed.ZONE, 2)
	verify(is_equal_approx(zone["health"], 1.15), "a zone body carries more health")
	verify(int(zone["stagger"]) == 1, "a zone body in the ruin den shrugs off one more hit")
	verify(is_equal_approx(float(zone["speed"]), 0.95), "the ruin den slows a zone body")
	var shadow: Dictionary = EnemyBreed.stats(EnemyBreed.ZONE, 3)
	verify(float(shadow["recover"]) < 0.9, "the shadow core cuts a zone body's recovery")
	verify(is_equal_approx(float(EnemyBreed.stats(EnemyBreed.ZONE, 9)["telegraph"]),
		float(EnemyBreed.stats(EnemyBreed.ZONE, 4)["telegraph"])), "a zone past the ladder reads as the last zone")

	var corrupted: Dictionary = EnemyBreed.stats(EnemyBreed.CORRUPTION, 1)
	verify(is_equal_approx(corrupted["health"], 1.8), "corruption nearly doubles a body's health")
	verify(is_equal_approx(corrupted["damage"], 1.35), "corruption hits harder")
	verify(int(corrupted["stagger"]) == 1, "corruption takes one more hit to stagger")
	verify(is_equal_approx(corrupted["essence"], 3.0), "corruption pays three times the essence")
	verify(is_equal_approx(float(EnemyBreed.stats(EnemyBreed.ZONE, 2)["essence"]), 1.0),
		"a zone body leaves the reward to the zone curve")

	verify(EnemyBreed.tint(EnemyBreed.STANDARD, 1) == Color.WHITE, "the authored body keeps its own colours")
	verify(EnemyBreed.tint(EnemyBreed.ZONE, 2) != EnemyBreed.tint(EnemyBreed.ZONE, 3),
		"each zone washes its variant in its own colour")
	verify(EnemyBreed.tint(EnemyBreed.CORRUPTION, 3) == EnemyBreed.CORRUPTION_WASH,
		"corruption wears one wash in every zone")

	verify(Stage.ZONE_BREED.get(1) == EnemyBreed.STANDARD, "zone 1 spawns the authored bodies")
	verify(Stage.ZONE_BREED.get(3) == EnemyBreed.ZONE, "the shadow core spawns zone variants")
	verify(int(Stage.CORRUPTED_BY_ZONE.get(1)) == 0, "zone 1 spawns nothing corrupted")
	verify(int(Stage.CORRUPTED_BY_ZONE.get(3)) == 1, "the shadow core sends one corrupted body a wave")

	# The zone variants of 3 and 4 arrive in bursts; 1 and 2 walk.
	verify(EnemyBreed.motion_for(1).is_empty() and EnemyBreed.motion_for(2).is_empty(),
		"the authored bodies and the ruin den walk")
	verify(not EnemyBreed.motion_for(3).is_empty() and not EnemyBreed.motion_for(4).is_empty(),
		"the shadow core and the spire arrive in bursts")
	verify(float(EnemyBreed.motion_for(4).burst_speed) > float(EnemyBreed.motion_for(3).burst_speed),
		"the spire's burst is faster than the core's")
	verify(EnemyBreed.motion_for(4, &"bruiser").is_empty() and EnemyBreed.motion_for(4, &"ranged").is_empty(),
		"the hulks and casters in the same wave still walk")
	print("CHECKS ", missed, " failed")
	quit(0 if missed == 0 else 1)


func verify(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ", label)
	if not ok:
		missed += 1
