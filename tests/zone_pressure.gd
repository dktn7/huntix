extends SceneTree

# Zone pressure checks: the curve has to make later zones harder without taking
# the fight's fairness away. Run headless:
#   godot --headless --fixed-fps 60 --script tests/zone_pressure.gd

var missed := 0

func _initialize() -> void:
	_run()
	print("CHECKS ", missed, " failed")
	quit(0 if missed == 0 else 1)

func verify(condition: bool, label: String) -> void:
	print("PASS " if condition else "FAIL ", label)
	if not condition:
		missed += 1

func _run() -> void:
	_zone_one_is_neutral()
	_pressure_rises()
	_readability_floors()
	_tokens()
	_zone_clamp()

func _zone_one_is_neutral() -> void:
	print("ZONE ONE")
	var zone := 1
	verify(is_equal_approx(ZoneCurve.health_mult(zone), 1.0), "zone 1 leaves health alone")
	verify(is_equal_approx(ZoneCurve.damage_mult(zone), 1.0), "zone 1 leaves damage alone")
	verify(is_equal_approx(ZoneCurve.speed_mult(zone), 1.0), "zone 1 leaves walk speed alone")
	verify(is_equal_approx(ZoneCurve.telegraph_mult(zone), 1.0), "zone 1 leaves the wind-up alone")
	verify(is_equal_approx(ZoneCurve.cooldown_mult(zone), 1.0), "zone 1 leaves the gaps alone")
	verify(ZoneCurve.token_bonus(zone) == 0, "zone 1 allows no extra attackers")
	verify(is_equal_approx(ZoneCurve.scale_telegraph(0.4, zone), 0.4), "zone 1 keeps an authored wind-up")
	verify(is_equal_approx(ZoneCurve.scale_cooldown(0.3, zone), 0.3),
		"zone 1 keeps an authored gap even when it is short")
	verify(is_equal_approx(ZoneCurve.scale_cooldown(0.6, zone), 0.6), "zone 1 keeps an authored recovery")

func _pressure_rises() -> void:
	print("PRESSURE")
	var speeds_up := true
	var telegraphs_down := true
	var cooldowns_down := true
	var tokens_up := true
	for zone in range(1, ZoneCurve.MAX_ZONE):
		speeds_up = speeds_up and ZoneCurve.speed_mult(zone + 1) > ZoneCurve.speed_mult(zone)
		telegraphs_down = telegraphs_down and ZoneCurve.telegraph_mult(zone + 1) < ZoneCurve.telegraph_mult(zone)
		cooldowns_down = cooldowns_down and ZoneCurve.cooldown_mult(zone + 1) < ZoneCurve.cooldown_mult(zone)
		tokens_up = tokens_up and ZoneCurve.token_bonus(zone + 1) >= ZoneCurve.token_bonus(zone)
	verify(speeds_up, "every later zone walks faster than the one before")
	verify(telegraphs_down, "every later zone winds up sooner than the one before")
	verify(cooldowns_down, "every later zone waits less between attacks than the one before")
	verify(tokens_up, "the attacker pool never shrinks as zones go up")
	verify(ZoneCurve.speed_mult(ZoneCurve.MAX_ZONE) < 1.25, "even the last zone walks only a little faster")
	verify(ZoneCurve.telegraph_mult(ZoneCurve.MAX_ZONE) > 0.7, "even the last zone keeps most of its wind-up")

func _readability_floors() -> void:
	print("FLOORS")
	# The enemy notes ask for a minimum telegraph of 300 ms on every attack.
	var shortest := 999.0
	for zone in range(2, ZoneCurve.MAX_ZONE + 1):
		shortest = minf(shortest, ZoneCurve.scale_telegraph(0.05, zone))
	verify(is_equal_approx(shortest, ZoneCurve.TELEGRAPH_FLOOR),
		"a tiny authored wind-up is lifted to the 300 ms floor where the curve shortens it")
	var lowest := 999.0
	for zone in range(2, ZoneCurve.MAX_ZONE + 1):
		lowest = minf(lowest, ZoneCurve.scale_cooldown(0.01, zone))
	verify(is_equal_approx(lowest, ZoneCurve.COOLDOWN_FLOOR),
		"a tiny authored gap is lifted to the cooldown floor where the curve shortens it")
	verify(ZoneCurve.scale_telegraph(0.4, ZoneCurve.MAX_ZONE) >= 0.3,
		"the last zone's shortest wind-up is still readable")

func _tokens() -> void:
	print("TOKENS")
	verify(ZoneCurve.scale_tokens(2, 1) == 2, "one player in zone 1 fights two attackers")
	verify(ZoneCurve.scale_tokens(2, 3) == 3, "zone 3 adds a third attacker")
	verify(ZoneCurve.scale_tokens(3, 3) == 4, "a two player pool also gains the zone's attacker")
	verify(ZoneCurve.scale_tokens(0, 1) == 1, "a pool can never be emptied")

func _zone_clamp() -> void:
	print("CLAMP")
	verify(is_equal_approx(ZoneCurve.speed_mult(0), ZoneCurve.speed_mult(1)),
		"a zone below the first reads as zone 1")
	verify(is_equal_approx(ZoneCurve.telegraph_mult(99), ZoneCurve.telegraph_mult(ZoneCurve.MAX_ZONE)),
		"a zone past the last reads as the last zone")
	verify(ZoneCurve.scale_essence(10, 1) == 10, "zone 1 pays the authored essence")
