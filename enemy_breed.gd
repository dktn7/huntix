class_name EnemyBreed
extends RefCounted

## The three families one body can arrive as, which is how the roster grows
## without a second drawing for every enemy.
##
## `standard` is the body the enemy notes authored, and what zone 1 fights.
## `zone` is that same body carrying the zone it walked into: that zone's wash on
## the sprite and that zone's rule on its numbers. `corruption` is the elite of
## the body — it takes one more hit to stagger, hits harder and pays far more.
##
## A breed only changes numbers and the wash on the sprite. Silhouette, telegraph
## timing shape and the token rules stay what they were, so the player reads a
## body they already know and has to learn the change from the fight rather than
## from the art. That is also what keeps the art cost flat: one sheet per body,
## nine enemies on the road.
##
## Zone 1 is untouched by all of this and must stay so: its waves are the ones
## the design notes authored, and `Stage` only hands out other breeds past it.

const STANDARD := &"standard"
const ZONE := &"zone"
const CORRUPTION := &"corruption"

## Multipliers a breed puts on the scene's own numbers. `stagger` is added to the
## hits a body shrugs off rather than multiplied — one more hit is exactly what
## makes an elite read as an elite.
const STATS := {
	STANDARD: {"health": 1.0, "damage": 1.0, "speed": 1.0, "telegraph": 1.0,
		"recover": 1.0, "essence": 1.0, "xp": 1.0, "stagger": 0},
	# A zone body pays what every body of that zone pays: the zone curve is what
	# makes a later zone richer, so the breed leaves the rewards alone.
	ZONE: {"health": 1.15, "damage": 1.1, "speed": 1.0, "telegraph": 1.0,
		"recover": 0.9, "essence": 1.0, "xp": 1.0, "stagger": 0},
	CORRUPTION: {"health": 1.8, "damage": 1.35, "speed": 1.1, "telegraph": 0.9,
		"recover": 1.0, "essence": 3.0, "xp": 2.0, "stagger": 1},
}

## What each zone does to a body that arrives as its variant, on top of the breed
## numbers. The zone notes give every zone its own pressure; these are the parts
## the player feels rather than reads off a bar. Zone 2 is rubble underfoot,
## zone 3 presses sooner, zone 4 moves like weather.
const ZONE_RULES := {
	2: {"speed": 0.95, "stagger": 1},
	3: {"recover": 0.8, "telegraph": 0.94},
	4: {"telegraph": 0.9, "speed": 1.08},
}

## Wash laid over the sprite so the families read apart in a crowd. The zone
## family wears the zone's own colour, which is why a Ruin Den grunt reads green
## and a Thunder Spire one reads blue without another sheet.
const ZONE_WASH := {
	2: Color(0.82, 1.0, 0.88),
	3: Color(0.9, 0.84, 1.0),
	4: Color(0.84, 0.92, 1.06),
}
const CORRUPTION_WASH := Color(1.0, 0.86, 1.05)

## Move overrides by breed and kind. Only the fields named change, and they are
## the same fields `EnemyAttack.MOVES` carries, so a breed rewrites a swing's
## shape or timing without a second table. The override is read through
## `EnemyAttack.move_for(kind, move, breed)`.
##
## `arc`, `active` and `push` name the value; `telegraph`, `reach` and `damage`
## are multipliers on the scene's numbers, so they scale the base move. Only the
## fields the fight actually reads belong here: a bolt carries no wind-up of its
## own, so a breed does not pretend to change one.
const MOVES := {
	ZONE: {
		&"grunt": {&"swipe": {"arc": 150.0, "active": 0.11}},
		&"ranged": {&"bolt": {"push": 0.0}},
		&"bruiser": {&"slam": {"reach": 1.15}},
	},
	CORRUPTION: {
		&"grunt": {&"swipe": {"damage": 1.25, "push": 3.4, "active": 0.14}},
		&"ranged": {&"bolt": {"damage": 1.25}},
		&"bruiser": {&"slam": {"damage": 1.2, "push": 6.0}, &"shove": {"push": 7.5}},
	},
}


## The multipliers a breed puts on a body from this zone, as a flat dictionary
## of `health`, `damage`, `speed`, `telegraph`, `recover`, `essence`, `xp` and
## `stagger`.
static func stats(breed: StringName, zone := 1) -> Dictionary:
	var base: Dictionary = STATS.get(breed, STATS[STANDARD]).duplicate()
	if breed != ZONE:
		return base
	var rule: Dictionary = ZONE_RULES.get(clampi(zone, 1, ZoneCurve.MAX_ZONE), {})
	for key in rule.keys():
		if key == "stagger":
			base["stagger"] = int(base["stagger"]) + int(rule[key])
		else:
			base[key] = float(base[key]) * float(rule[key])
	return base


## How a zone's variant moves when it is not standing still.
##
## The zone notes give the fast bodies of zones 3 and 4 the same tell: they do
## not walk, they arrive in short bursts with a pause between them. A Shade Wisp
## "drifts and lunges in short bursts"; a Surge Runner "moves in short rapid
## bursts". That is a behaviour, not a number, so it lives here beside the
## numbers and the enemy reads it while it moves.
##
## Zone 1 and zone 2 are absent on purpose: their bodies walk, and zone 1 is the
## authored set that must not drift.
const ZONE_MOTION := {
	3: {"burst_on": 0.50, "burst_off": 0.55, "burst_speed": 1.55},
	4: {"burst_on": 0.45, "burst_off": 0.40, "burst_speed": 1.70},
}


## The motion a zone lays on its variants, empty when they simply walk.
##
## Only the fast body: the notes give the burst to the Shade Wisp and the Surge
## Runner, which are both the grunt. A Thunder Hulk or a Storm Caster in the same
## wave still walks.
static func motion_for(zone := 1, kind: StringName = &"grunt") -> Dictionary:
	if kind != &"grunt":
		return {}
	return ZONE_MOTION.get(int(zone), {})


## Wash the breed lays over its sprite.
static func tint(breed: StringName, zone := 1) -> Color:
	if breed == ZONE:
		return ZONE_WASH.get(clampi(zone, 1, ZoneCurve.MAX_ZONE), Color.WHITE)
	if breed == CORRUPTION:
		return CORRUPTION_WASH
	return Color.WHITE


## Fields this breed rewrites on one move, empty when it leaves the move alone.
static func move_override(breed: StringName, kind: StringName, move: StringName) -> Dictionary:
	var by_kind: Dictionary = MOVES.get(breed, {})
	var moves: Dictionary = by_kind.get(kind, {})
	return moves.get(move, {})


## True when the breed is the authored one, which is the case the whole game
## already handled before breeds existed.
static func is_standard(breed: StringName) -> bool:
	return breed == STANDARD or not STATS.has(breed)
