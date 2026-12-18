class_name ZoneGrade
extends RefCounted

## Zone score, rank and Marks payout. See
## docs/stage-01/zone-progression.md and zone-progression-plan.md.
##
## Four parts, 0 to 3 points each, total 0 to 12: speed, clean, style and the
## boss rank. S at 10 or more, A at 7 or more, B at 4 or more, else C.
## Marks come from the zone clear and the zone rank, times the zone essence
## multiplier. A failed run pays 0 Marks.

## Rank cutoffs for the 0 to 12 total.
const S_MIN := 10
const A_MIN := 7
const B_MIN := 4
## Zone clear Marks, before the zone multiplier.
const CLEAR_MARKS := 50
## Extra Marks by zone rank.
const RANK_MARKS := {"S": 100, "A": 60, "B": 30, "C": 10}
## Share of max HP that still counts as "little damage" for 3 clean points.
const LITTLE_DAMAGE_SHARE := 0.20
## Speed cutoffs per zone: 3, 2 and 1 points. Zone 1 is the first pass; zones
## 2 to 4 are placeholders until their own stages and lengths exist.
const SPEED_CUTOFFS := {
	1: [90.0, 150.0, 240.0],
	2: [90.0, 150.0, 240.0],
	3: [90.0, 150.0, 240.0],
	4: [90.0, 150.0, 240.0],
}
## Style kinds that can score. Light, heavy, Shadow Step, Phantom Trail,
## Shadow Clone.
const STYLE_KINDS: Array[StringName] = [&"light", &"heavy", &"step", &"trail", &"clone"]


## Points for zone time in seconds. 3 at or under the first cutoff, 2 at or
## under the second, 1 at or under the third, else 0.
static func speed_points(seconds: float, zone: int = 1) -> int:
	var cutoffs: Array = SPEED_CUTOFFS.get(clampi(zone, 1, 4), SPEED_CUTOFFS[1])
	if seconds <= float(cutoffs[0]):
		return 3
	if seconds <= float(cutoffs[1]):
		return 2
	if seconds <= float(cutoffs[2]):
		return 1
	return 0


## Points for downs and damage taken. Two or more downs is 0, one down is 1,
## no downs is 2, and no downs with damage taken at 20% of `max_hp` or less
## is 3. `max_hp` is the maximum health at zone start.
static func clean_points(downs: int, damage_taken: float, max_hp: float) -> int:
	if downs >= 2:
		return 0
	if downs == 1:
		return 1
	var limit := maxf(0.0, max_hp) * LITTLE_DAMAGE_SHARE
	if damage_taken <= limit + 0.0001:
		return 3
	return 2


## Points for the number of different move kinds that landed or cast. One or
## none is 0, two is 1, three is 2, four or more is 3.
static func style_points(kinds: int) -> int:
	if kinds >= 4:
		return 3
	if kinds == 3:
		return 2
	if kinds == 2:
		return 1
	return 0


## Points for the existing boss rank (`HuntGrade`): C 0, B 1, A 2, S 3.
static func boss_points(boss_rank: String) -> int:
	match String(boss_rank).to_upper():
		"S":
			return 3
		"A":
			return 2
		"B":
			return 1
	return 0


## Total zone score, 0 to 12.
static func score(seconds: float, zone: int, kinds: int, downs: int, damage_taken: float, max_hp: float, boss_rank: String) -> int:
	return speed_points(seconds, zone) + clean_points(downs, damage_taken, max_hp) + style_points(kinds) + boss_points(boss_rank)


## Rank letter for a 0 to 12 total: S, A, B or C.
static func rank_for_points(points: int) -> String:
	if points >= S_MIN:
		return "S"
	if points >= A_MIN:
		return "A"
	if points >= B_MIN:
		return "B"
	return "C"


## Zone rank letter for a finished zone clear.
static func grade(seconds: float, zone: int, kinds: int, downs: int, damage_taken: float, max_hp: float, boss_rank: String) -> String:
	return rank_for_points(score(seconds, zone, kinds, downs, damage_taken, max_hp, boss_rank))


## Marks for a zone clear at `rank`, times the zone essence multiplier and
## rounded to a whole number. A failed run pays 0.
static func marks_for_clear(zone: int, rank: String, cleared: bool = true) -> int:
	if not cleared:
		return 0
	var bonus := int(RANK_MARKS.get(String(rank).to_upper(), -1))
	if bonus < 0:
		return 0
	var base := CLEAR_MARKS + bonus
	return roundi(float(base) * ZoneCurve.essence_mult(zone))
