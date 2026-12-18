extends SceneTree

# Checks the boss rank rules, the zone difficulty and reward curve, and that a
# zone 2 stage spawns the zone variant of a grunt and scales it once (115 HP,
# 1.265 attack damage, 12 essence, 20 XP) while zone 1 stays the baseline.

var tick := 0
var stage: Stage
var actor
var missed := 0
var killed := false
var done := false


func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	change_scene_to_file("res://city_breach.tscn")


func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1


func check_rules() -> void:
	# Boss rank: speed, move variety and clean play.
	verify(HuntGrade.speed_points(20.0) == 3 and HuntGrade.speed_points(35.0) == 3, "boss speed under 35 s scores 3")
	verify(HuntGrade.speed_points(45.0) == 2 and HuntGrade.speed_points(55.0) == 2, "boss speed 36 to 55 s scores 2")
	verify(HuntGrade.speed_points(70.0) == 1 and HuntGrade.speed_points(80.0) == 1, "boss speed 56 to 80 s scores 1")
	verify(HuntGrade.speed_points(90.0) == 0, "boss speed over 80 s scores 0")
	verify(HuntGrade.variety_points(1) == 0 and HuntGrade.variety_points(2) == 1, "one boss move scores 0, two score 1")
	verify(HuntGrade.variety_points(3) == 2 and HuntGrade.variety_points(4) == 3, "three boss moves score 2, four score 3")
	verify(HuntGrade.clean_points(0) == 2 and HuntGrade.clean_points(1) == 1 and HuntGrade.clean_points(2) == 0, "boss downs score clean points")
	verify(HuntGrade.grade(30.0, 4, 0) == "S", "fast four-move clean kill is rank S")
	verify(HuntGrade.grade(45.0, 2, 1) == "A", "medium kill with two moves and one down is rank A")
	verify(HuntGrade.grade(70.0, 1, 0) == "B", "slow one-move clean kill is rank B")
	verify(HuntGrade.grade(90.0, 1, 2) == "C", "very slow one-move kill with two downs is rank C")
	verify(HuntGrade.essence_bonus("S") == 150 and HuntGrade.essence_bonus("A") == 100, "S and A pay 150 and 100 essence")
	verify(HuntGrade.essence_bonus("B") == 50 and HuntGrade.essence_bonus("C") == 0, "B and C pay 50 and 0 essence")
	verify(HuntGrade.xp_bonus("S") == 250 and HuntGrade.xp_bonus("A") == 150, "S and A pay 250 and 150 XP")
	verify(HuntGrade.xp_bonus("B") == 75 and HuntGrade.xp_bonus("C") == 0, "B and C pay 75 and 0 XP")
	verify(HuntGrade.MOVE_KINDS == 4, "four player moves can score variety")

	# Zone curve: zone 1 baseline, later zones harder and richer.
	verify(ZoneCurve.MAX_ZONE == 4, "the curve covers four zones")
	verify(ZoneCurve.health_mult(1) == 1.0 and ZoneCurve.damage_mult(1) == 1.0, "zone 1 keeps health and damage at 1.0")
	verify(ZoneCurve.xp_mult(1) == 1.0 and ZoneCurve.essence_mult(1) == 1.0, "zone 1 keeps XP and essence at 1.0")
	verify(ZoneCurve.health_mult(4) > ZoneCurve.health_mult(3) and ZoneCurve.health_mult(3) > ZoneCurve.health_mult(2) and ZoneCurve.health_mult(2) > ZoneCurve.health_mult(1), "zone health rises every zone")
	verify(ZoneCurve.damage_mult(4) > ZoneCurve.damage_mult(3) and ZoneCurve.damage_mult(3) > ZoneCurve.damage_mult(2) and ZoneCurve.damage_mult(2) > ZoneCurve.damage_mult(1), "zone damage rises every zone")
	verify(ZoneCurve.xp_mult(4) > ZoneCurve.xp_mult(3) and ZoneCurve.xp_mult(3) > ZoneCurve.xp_mult(2) and ZoneCurve.xp_mult(2) > ZoneCurve.xp_mult(1), "zone XP rises every zone")
	verify(ZoneCurve.essence_mult(4) > ZoneCurve.essence_mult(3) and ZoneCurve.essence_mult(3) > ZoneCurve.essence_mult(2) and ZoneCurve.essence_mult(2) > ZoneCurve.essence_mult(1), "zone essence rises every zone")
	verify(ZoneCurve.health_mult(4) == 1.9 and ZoneCurve.damage_mult(4) == 1.5, "zone 4 health is 1.9 and damage is 1.5")
	verify(ZoneCurve.xp_mult(4) == 2.4 and ZoneCurve.essence_mult(4) == 1.75, "zone 4 XP is 2.4 and essence is 1.75")
	verify(ZoneCurve.health_mult(0) == ZoneCurve.health_mult(1) and ZoneCurve.health_mult(9) == ZoneCurve.health_mult(4), "zone numbers clamp to the supported range")
	verify(ZoneCurve.scale_xp(15, 1) == 15 and ZoneCurve.scale_xp(15, 2) == 20, "zone XP scaling rounds to whole numbers")
	verify(ZoneCurve.scale_essence(10, 2) == 12 and ZoneCurve.scale_essence(200, 4) == 350, "zone essence scaling rounds to whole numbers")
	verify(ZoneCurve.scale_xp(500, 4) == 1200, "boss XP scales by zone")


func _physics_process(_delta):
	if not current_scene:
		return false
	tick += 1
	if tick == 1:
		check_rules()
		actor = current_scene.get_node("Dabik")
		stage = current_scene.get_node("Stage")
		verify(stage.zone == 1, "Stage 01 starts on zone 1")
		current_scene.get_node("HUD/Title").begin()
		stage.stop()
		stage.zone = 2
		stage.spawn_gap = 0.05
		stage.max_deaths = 99
		stage.start()
		return false
	if done:
		quit(1 if missed else 0)
		return false
	if stage == null:
		return false
	if not killed and not stage.enemies.is_empty():
		var enemy: Enemy = stage.enemies[0]
		verify(enemy.kind == &"grunt", "zone 2 wave 1 opens with a grunt")
		verify(enemy.breed == EnemyBreed.ZONE, "zone 2 spawns the zone variant of a body")
		verify(enemy.breed_tint == EnemyBreed.tint(EnemyBreed.ZONE, 2), "the zone variant wears its zone's wash")
		verify(absf(enemy.health.max_health - 115.0) < 0.001,
			"zone 2 grunt has 115 HP (80 x 1.25 curve x 1.15 breed)")
		verify(absf(enemy.health.max_health - 115.0) < 0.001, "zone 2 health scaling is applied once")
		verify(enemy.attack != null and absf(enemy.attack.damage_mult - 1.265) < 0.001,
			"zone 2 grunt attack damage is 1.265x (1.15 curve x 1.1 breed)")
		enemy.health.kill()
		killed = true
		return false
	if killed:
		verify(stage.essence.amount == 12, "zone 2 grunt pays 12 essence (10 x 1.2)")
		verify(stage.levels.xp == 20, "zone 2 grunt pays 20 XP (15 x 1.35)")
		verify(stage.stats.essence_earned == 12, "the run record keeps the scaled essence")
		verify(stage.boss_grade == "" and stage.boss_moves.is_empty(), "a fresh run has no boss rank yet")
		done = true
	return false
