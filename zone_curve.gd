class_name ZoneCurve
extends RefCounted

## Difficulty and reward curve by zone for City Breach and later zones. Zone 1
## is the baseline and the easiest. Every later zone raises enemy health and
## damage and raises the XP and essence rewards, so a harder zone pays more.
##
## `Stage.zone` selects the row and applies it to spawned enemies, the boss and
## every kill reward. Stage 01 uses zone 1, so all its multipliers are 1.0.

## Highest zone number the curve covers.
const MAX_ZONE := 4
## Multipliers per zone: enemy health, enemy damage, XP reward, essence reward.
const ZONES := {
	1: {"health": 1.0, "damage": 1.0, "xp": 1.0, "essence": 1.0},
	2: {"health": 1.25, "damage": 1.15, "xp": 1.35, "essence": 1.2},
	3: {"health": 1.55, "damage": 1.3, "xp": 1.8, "essence": 1.45},
	4: {"health": 1.9, "damage": 1.5, "xp": 2.4, "essence": 1.75},
}


## Keeps a zone number inside the supported range.
static func clamp_zone(zone: int) -> int:
	return clampi(zone, 1, MAX_ZONE)


## Multiplier on enemy and boss maximum health.
static func health_mult(zone: int) -> float:
	return float(ZONES[clamp_zone(zone)]["health"])


## Multiplier on enemy and boss damage.
static func damage_mult(zone: int) -> float:
	return float(ZONES[clamp_zone(zone)]["damage"])


## Multiplier on kill XP.
static func xp_mult(zone: int) -> float:
	return float(ZONES[clamp_zone(zone)]["xp"])


## Multiplier on kill essence.
static func essence_mult(zone: int) -> float:
	return float(ZONES[clamp_zone(zone)]["essence"])


## Scales an XP reward for `zone`, rounded to a whole number.
static func scale_xp(value: int, zone: int) -> int:
	return roundi(float(value) * xp_mult(zone))


## Scales an essence reward for `zone`, rounded to a whole number.
static func scale_essence(value: int, zone: int) -> int:
	return roundi(float(value) * essence_mult(zone))
