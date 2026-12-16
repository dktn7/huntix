class_name HuntGrade
extends RefCounted

## Rank of a zone boss kill. The boss always counts as one kill. The rank adds a
## drop bonus on top of the base boss reward:
##
## - Speed: how fast the boss went down after entering. 35 s or less is 3
##   points, 55 s or less is 2, 80 s or less is 1, slower is 0.
## - Moveset: how many different player moves damaged the boss (`light`,
##   `heavy`, `step`, `trail`). Four is 3 points, three is 2, two is 1, one is 0.
## - Clean: downs during the boss fight. None is 2 points, one is 1, two or more
##   is 0.
##
## Total points: S at 6 or more, A at 4 or more, B at 2 or more, else C.
## The bonus is extra essence and extra XP paid on the kill, scaled by zone.

## Seconds or less for the fastest speed tier.
const SPEED_FAST := 35.0
## Seconds or less for the middle speed tier.
const SPEED_GOOD := 55.0
## Seconds or less for the slowest speed tier that still scores.
const SPEED_OK := 80.0
## Number of player move kinds that can damage the boss.
const MOVE_KINDS := 4
## Extra essence per rank.
const BONUS_ESSENCE := {"S": 150, "A": 100, "B": 50, "C": 0}
## Extra XP per rank.
const BONUS_XP := {"S": 250, "A": 150, "B": 75, "C": 0}


## Points for the boss fight time in seconds.
static func speed_points(seconds: float) -> int:
	if seconds <= SPEED_FAST:
		return 3
	if seconds <= SPEED_GOOD:
		return 2
	if seconds <= SPEED_OK:
		return 1
	return 0


## Points for the number of different moves that damaged the boss.
static func variety_points(moves: int) -> int:
	if moves >= MOVE_KINDS:
		return 3
	if moves == 3:
		return 2
	if moves == 2:
		return 1
	return 0


## Points for downs during the boss fight.
static func clean_points(downs: int) -> int:
	if downs <= 0:
		return 2
	if downs == 1:
		return 1
	return 0


## Total score of the boss kill.
static func score(seconds: float, moves: int, downs: int) -> int:
	return speed_points(seconds) + variety_points(moves) + clean_points(downs)


## Rank letter for a boss kill: S, A, B or C.
static func grade(seconds: float, moves: int, downs: int) -> String:
	var points := score(seconds, moves, downs)
	if points >= 6:
		return "S"
	if points >= 4:
		return "A"
	if points >= 2:
		return "B"
	return "C"


## Extra essence for `grade`, before the zone multiplier.
static func essence_bonus(grade: String) -> int:
	return int(BONUS_ESSENCE.get(grade, 0))


## Extra XP for `grade`, before the zone multiplier.
static func xp_bonus(grade: String) -> int:
	return int(BONUS_XP.get(grade, 0))
