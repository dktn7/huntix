extends SceneTree

# Checks the zone score parts, rank cutoffs and the Marks payout. Data-only.

var missed := 0


func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	test_speed()
	test_clean()
	test_style_and_boss()
	test_grade()
	test_marks()
	print("ZONE_GRADE DONE: %d failed" % missed)
	quit(1 if missed else 0)


func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1


func test_speed():
	verify(ZoneGrade.speed_points(90.0) == 3 and ZoneGrade.speed_points(90.1) == 2, "speed: 90 s or less is 3, just over is 2")
	verify(ZoneGrade.speed_points(150.0) == 2 and ZoneGrade.speed_points(150.1) == 1, "speed: 150 s or less is 2, just over is 1")
	verify(ZoneGrade.speed_points(240.0) == 1 and ZoneGrade.speed_points(240.1) == 0 and ZoneGrade.speed_points(500.0) == 0, "speed: 240 s or less is 1, slower is 0")
	verify(ZoneGrade.speed_points(10.0, 4) == 3 and ZoneGrade.SPEED_CUTOFFS.size() == 4, "every zone has a speed cutoff row")


func test_clean():
	verify(ZoneGrade.clean_points(2, 0.0, 100.0) == 0 and ZoneGrade.clean_points(3, 0.0, 100.0) == 0, "two or more downs is 0 clean points")
	verify(ZoneGrade.clean_points(1, 0.0, 100.0) == 1, "one down is 1 clean point")
	verify(ZoneGrade.clean_points(0, 20.0, 100.0) == 3 and ZoneGrade.clean_points(0, 0.0, 100.0) == 3, "no downs and damage at 20% of max HP or less is 3")
	verify(ZoneGrade.clean_points(0, 20.1, 100.0) == 2, "no downs above 20% damage is 2")
	verify(ZoneGrade.clean_points(0, 24.0, 120.0) == 3 and ZoneGrade.clean_points(0, 24.1, 120.0) == 2, "little damage scales with the max HP at zone start")


func test_style_and_boss():
	verify(ZoneGrade.style_points(0) == 0 and ZoneGrade.style_points(1) == 0, "one kind or none is 0 style points")
	verify(ZoneGrade.style_points(2) == 1 and ZoneGrade.style_points(3) == 2, "two kinds is 1 and three kinds is 2")
	verify(ZoneGrade.style_points(4) == 3 and ZoneGrade.style_points(6) == 3, "four or more kinds is 3")
	verify(ZoneGrade.STYLE_KINDS.size() == 5 and ZoneGrade.STYLE_KINDS.has(&"light") and ZoneGrade.STYLE_KINDS.has(&"heavy") and ZoneGrade.STYLE_KINDS.has(&"step") and ZoneGrade.STYLE_KINDS.has(&"trail") and ZoneGrade.STYLE_KINDS.has(&"clone"), "five style kinds are listed")
	verify(ZoneGrade.boss_points("S") == 3 and ZoneGrade.boss_points("A") == 2 and ZoneGrade.boss_points("B") == 1 and ZoneGrade.boss_points("C") == 0, "boss rank gives C 0, B 1, A 2, S 3")
	verify(ZoneGrade.boss_points("s") == 3 and ZoneGrade.boss_points("?") == 0, "boss rank is case-insensitive and unknown is 0")


func test_grade():
	verify(ZoneGrade.rank_for_points(12) == "S" and ZoneGrade.rank_for_points(10) == "S", "10 or more points is S")
	verify(ZoneGrade.rank_for_points(9) == "A" and ZoneGrade.rank_for_points(7) == "A", "7 to 9 points is A")
	verify(ZoneGrade.rank_for_points(6) == "B" and ZoneGrade.rank_for_points(4) == "B", "4 to 6 points is B")
	verify(ZoneGrade.rank_for_points(3) == "C" and ZoneGrade.rank_for_points(0) == "C", "3 or fewer points is C")
	verify(ZoneGrade.score(80.0, 1, 4, 0, 10.0, 100.0, "S") == 12, "a fast clean varied clear with an S boss is 12")
	verify(ZoneGrade.grade(80.0, 1, 4, 0, 10.0, 100.0, "S") == "S", "12 points grades S")
	verify(ZoneGrade.score(300.0, 1, 1, 1, 50.0, 100.0, "C") == 1, "slow, one kind, one down and a C boss is 1")
	verify(ZoneGrade.grade(300.0, 1, 1, 1, 50.0, 100.0, "C") == "C", "1 point grades C")
	# Each part contributes its own points.
	verify(ZoneGrade.score(100.0, 1, 2, 0, 10.0, 100.0, "B") == 7, "parts add up: 2 speed + 3 clean + 1 style + 1 boss = 7")
	verify(ZoneGrade.grade(100.0, 1, 2, 0, 10.0, 100.0, "B") == "A", "7 points grades A")
	verify(ZoneGrade.score(200.0, 1, 3, 0, 10.0, 100.0, "A") == 8, "parts add up to 8: 1 speed + 3 clean + 2 style + 2 boss")
	verify(ZoneGrade.grade(200.0, 1, 3, 0, 10.0, 100.0, "A") == "A", "8 points grades A")
	verify(ZoneGrade.score(140.0, 1, 4, 0, 10.0, 100.0, "A") == 10, "parts add up to 10: 2 speed + 3 clean + 3 style + 2 boss")
	verify(ZoneGrade.grade(140.0, 1, 4, 0, 10.0, 100.0, "A") == "S", "10 points grades S")
	verify(ZoneGrade.score(100.0, 1, 2, 0, 30.0, 100.0, "C") == 5, "more damage drops clean to 2: 2 + 2 + 1 + 0 = 5")
	verify(ZoneGrade.grade(100.0, 1, 2, 0, 30.0, 100.0, "C") == "B", "5 points grades B")


func test_marks():
	verify(ZoneGrade.marks_for_clear(1, "S") == 150, "zone 1 S clear pays 150 Marks")
	verify(ZoneGrade.marks_for_clear(1, "A") == 110 and ZoneGrade.marks_for_clear(1, "B") == 80 and ZoneGrade.marks_for_clear(1, "C") == 60, "zone 1 A, B and C pay 110, 80 and 60 Marks")
	verify(ZoneGrade.marks_for_clear(2, "S") == 180 and ZoneGrade.marks_for_clear(2, "C") == 72, "zone 2 multiplies Marks by 1.2")
	verify(ZoneGrade.marks_for_clear(3, "C") == 87 and ZoneGrade.marks_for_clear(3, "S") == 218, "zone 3 multiplies Marks by 1.45 and rounds")
	verify(ZoneGrade.marks_for_clear(4, "B") == 140 and ZoneGrade.marks_for_clear(4, "C") == 105, "zone 4 multiplies Marks by 1.75")
	verify(ZoneGrade.marks_for_clear(4, "S") == 263, "zone 4 S rounds 262.5 up to 263")
	for rank in ["S", "A", "B", "C"]:
		verify(ZoneGrade.marks_for_clear(2, rank, false) == 0, "a failed run pays 0 Marks (%s)" % rank)
	verify(ZoneGrade.marks_for_clear(1, "X") == 0, "an unknown rank pays no Marks")
	verify(ZoneGrade.marks_for_clear(1, "s") == 150, "rank letters are case-insensitive")
