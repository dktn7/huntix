class_name ZoneCurve
extends RefCounted

## Difficulty and reward curve by zone for City Breach and later zones. Zone 1
## is the baseline and the easiest. Every later zone raises enemy health and
## damage and raises the XP and essence rewards, so a harder zone pays more.
##
## Pressure is the second half of the curve, and it is behaviour rather than
## numbers: later zones walk faster, wind up sooner and wait less between
## attacks, and from zone 3 one more enemy may attack at the same time. Nothing
## here hands the AI information the player does not have — it leans on the same
## telegraphs, tokens and slots harder, which is what keeps a fight readable.
##
## `Stage.zone` selects the row and applies it to spawned enemies, the boss and
## every kill reward. Stage 01 uses zone 1, so all its multipliers are 1.0.

## Highest zone number the curve covers.
const MAX_ZONE := 4
## Multipliers per zone: enemy health, enemy damage, XP reward, essence reward.
## `speed` and `telegraph` and `cooldown` are multipliers on the enemy's own
## numbers; `tokens` is how many extra attackers the zone allows on top of the
## pool size the stage sets for the player count.
const ZONES := {
	1: {"health": 1.0, "damage": 1.0, "xp": 1.0, "essence": 1.0,
		"speed": 1.0, "telegraph": 1.0, "cooldown": 1.0, "tokens": 0},
	2: {"health": 1.25, "damage": 1.15, "xp": 1.35, "essence": 1.2,
		"speed": 1.05, "telegraph": 0.92, "cooldown": 0.9, "tokens": 0},
	3: {"health": 1.55, "damage": 1.3, "xp": 1.8, "essence": 1.45,
		"speed": 1.1, "telegraph": 0.85, "cooldown": 0.8, "tokens": 1},
	4: {"health": 1.9, "damage": 1.5, "xp": 2.4, "essence": 1.75,
		"speed": 1.15, "telegraph": 0.78, "cooldown": 0.72, "tokens": 1},
}
## Shortest wind-up an attack may keep. The enemy notes ask for a minimum
## telegraph of 300 ms so every hit stays readable, and the curve stops there.
const TELEGRAPH_FLOOR := 0.3
## Shortest gap between two attacks, so a later zone presses but never chains.
const COOLDOWN_FLOOR := 0.35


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


## Multiplier on walk speed.
static func speed_mult(zone: int) -> float:
	return float(ZONES[clamp_zone(zone)]["speed"])


## Multiplier on the wind-up before every attack.
static func telegraph_mult(zone: int) -> float:
	return float(ZONES[clamp_zone(zone)]["telegraph"])


## Multiplier on the gaps between attacks.
static func cooldown_mult(zone: int) -> float:
	return float(ZONES[clamp_zone(zone)]["cooldown"])


## Attackers a zone adds to the stage's pool.
static func token_bonus(zone: int) -> int:
	return int(ZONES[clamp_zone(zone)]["tokens"])


## The token pool a stage of `zone` fights with, given the pool it sets for the
## player count.
static func scale_tokens(base: int, zone: int) -> int:
	return maxi(1, base + token_bonus(zone))


## Scales a walk speed for `zone`.
static func scale_speed(value: float, zone: int) -> float:
	return value * speed_mult(zone)


## Scales a wind-up for `zone`. The floor stops the curve from making a later
## zone unreadable; it never lengthens what a scene authored, because a shorter
## wind-up that comes back longer would make the harder zone the softer one.
static func scale_telegraph(value: float, zone: int) -> float:
	return _floored(value, telegraph_mult(zone), TELEGRAPH_FLOOR)


## Scales a gap between attacks for `zone`, with the same rule as the wind-up.
static func scale_cooldown(value: float, zone: int) -> float:
	return _floored(value, cooldown_mult(zone), COOLDOWN_FLOOR)


## Shortens `value` by `mult` and holds it at `floor`, never above where it
## started: the arc only ever goes one way.
static func _floored(value: float, mult: float, floor: float) -> float:
	var scaled := value * mult
	if scaled >= value:
		return value
	return minf(value, maxf(floor, scaled))


## Scales an XP reward for `zone`, rounded to a whole number.
static func scale_xp(value: int, zone: int) -> int:
	return roundi(float(value) * xp_mult(zone))


## Scales an essence reward for `zone`, rounded to a whole number.
static func scale_essence(value: int, zone: int) -> int:
	return roundi(float(value) * essence_mult(zone))
