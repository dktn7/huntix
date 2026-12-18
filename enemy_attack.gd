class_name EnemyAttack
extends RefCounted

## One enemy swing, as a hit box that stays live for a window instead of a point
## that fires on a single frame.
##
## The enemy drives it: `begin()` when the wind-up ends and `tick()` on every
## physics frame of the ATTACK state. While the box is live it sweeps the arc in
## front of the body, hits each body at most once per swing, and can catch more
## than one body — a decoy standing beside the player is hit by the same swing
## that hits the player. A body is only hit if it is inside the arc, so a swing
## aimed at the player misses what stands behind the enemy.
##
## Reach, hit height and damage stay in the enemy's own `Attack` numbers, which
## the scene authors and the zone curve scales. This class owns the shape and the
## timing of the swing, which is what makes it a hit box rather than a query.

## A body was hit. `body` carries a `Health`; `damage` is what it took.
signal hit_landed(body: Node, damage: float)

## Every archetype's attacks, by name. A move carries the shape of its hit box,
## how long the box is live, the knockback it lands, and what it multiplies the
## scene's own `Attack` numbers by — so a scene still owns the raw damage and
## reach, and this table owns the character of each attack.
##
##   arc      width of the swing in degrees, centred on the facing
##   active   seconds the box stays live
##   push     knockback speed handed to what it hits
##   telegraph  multiplier on the scene's wind-up, so the zone curve still scales
##   reach    multiplier on the scene's reach
##   damage   multiplier on the scene's damage; zero is a shove
##   anim     sheet row the active window plays
##   token    false when the move needs no attack token (positional only)
##   hazard   true when the move leaves the body's hazard instead of swinging
const MOVES := {
	&"grunt": {
		# The arc is what a player pays for with a sidestep. At 120 degrees a
		# circling body stayed inside the cone and ate the swing anyway — the
		# playtest bot connected 21 of 23 while never standing still — so the cone
		# now leaves room to step out of it and the window is shorter.
		&"swipe": {"arc": 90.0, "active": 0.08, "push": 2.5, "telegraph": 1.0,
			"reach": 1.0, "damage": 1.0, "anim": "attack"},
	},
	&"bruiser": {
		&"slam": {"arc": 100.0, "active": 0.15, "push": 5.0, "telegraph": 1.0,
			"reach": 1.0, "damage": 1.0, "anim": "attack"},
		# The shove is positional: no damage, both arms thrust forward, and it
		# needs no token because it exists to break a player who camps in reach.
		&"shove": {"arc": 90.0, "active": 0.20, "push": 6.0, "telegraph": 0.44,
			"reach": 1.1, "damage": 0.0, "anim": "shove", "token": false},
	},
	&"ranged": {
		&"bolt": {"arc": 90.0, "active": 0.10, "push": 1.5, "telegraph": 1.0,
			"reach": 1.0, "damage": 1.0, "anim": "attack"},
	},
	# The husk does not swing to hurt: it answers the player standing on it by
	# bursting the ground open, which leaves a hazard and needs no token.
	&"husk": {
		&"burst": {"arc": 360.0, "active": 0.30, "push": 2.0, "telegraph": 1.0,
			"reach": 1.0, "damage": 0.0, "anim": "pool_spawn", "token": false,
			"hazard": true},
	},
	&"vrael": {
		&"swipe": {"arc": 110.0, "active": 0.06, "push": 2.5, "telegraph": 1.0,
			"reach": 1.0, "damage": 1.0, "anim": "attack"},
	},
}
## Move fields a breed scales rather than sets: everything that multiplies a
## number the scene authors.
const MULTIPLIER_FIELDS := ["telegraph", "reach", "damage"]
## Shape used by a kind or a move the table does not name.
const DEFAULT_MOVE := {"arc": 110.0, "active": 0.12, "push": 3.0, "telegraph": 1.0,
	"reach": 1.0, "damage": 1.0, "anim": "attack"}
## Seconds a player has to stand inside a bruiser's reach before it shoves.
const CAMP_TIME := 2.0
## Distance that counts as camping inside a bruiser's reach.
const CAMP_RANGE := 1.5

## The query reaches this much past the swing's reach, so a body's own radius
## does not make a visible hit miss. It stays small: the arc is what makes a swing
## a hit box, not extra reach, and a longer reach turned a readable swing into one
## the cautious bot could not clear zone 1 through.
const BODY_ALLOWANCE := 0.4

## Seconds the box stays live. Zero means no swing is running.
var active_left := 0.0
## Distance from the body's centre the arc reaches.
var reach := 1.4
## Height of the swing above the body's origin.
var hit_height := 1.1
## Damage one hit takes off `damage_mult` has already been applied.
var damage := 10.0
## Knockback the swing lands, along the direction from the swinger to the hit.
var push := 2.5
## Width of the arc in degrees, centred on `direction`.
var arc := 120.0
## Unit vector the swing faces, on the flat plane.
var direction := Vector3.FORWARD
## The body swinging. Held weakly by reference; it owns the swing.
var owner_body: Node3D

var _hit: Array = []


## The move a kind swings with, by name. Without a name it is the kind's first
## move, which is what a body with a single attack always uses. `breed` merges
## the fields the breed rewrites on top, so a zone-variant grunt swings the wider
## arc the breed table names while the shape stays this table's.
static func move_for(kind: StringName, move := &"", breed := &"standard") -> Dictionary:
	var moves: Dictionary = MOVES.get(kind, {})
	var name := move
	if moves.is_empty():
		return _with_breed(DEFAULT_MOVE, breed, kind, name)
	if name == &"" or not moves.has(name):
		name = moves.keys()[0]
	return _with_breed(moves[name], breed, kind, name)


## One move with a breed's rewrites laid over it. The breed only names fields
## this table already carries, so a missing or partial override cannot invent a
## shape the swing does not understand.
##
## The fields are two kinds. `arc`, `active` and `push` are absolute — a breed
## names the value it wants. `telegraph`, `reach` and `damage` are multipliers on
## the scene's own numbers, so a breed's number scales the base one rather than
## replacing it: naming 0.8 on a move that already carries 0.44 asks for a little
## longer wind-up than the base, not for 0.8 of the scene's.
static func _with_breed(base: Dictionary, breed: StringName, kind: StringName,
		move: StringName) -> Dictionary:
	var override := EnemyBreed.move_override(breed, kind, move)
	if override.is_empty():
		return base
	var merged := base.duplicate()
	for key in override.keys():
		if not base.has(key):
			continue
		if MULTIPLIER_FIELDS.has(key):
			merged[key] = float(base[key]) * float(override[key])
		else:
			merged[key] = override[key]
	return merged


## The move a body picks right now. `camping` is how long the player has stood
## inside its reach. A bruiser answers a camper with a shove instead of another
## slam; every other archetype has one attack.
static func choose(kind: StringName, gap: float, camping: float) -> StringName:
	var moves: Dictionary = MOVES.get(kind, {})
	if moves.is_empty():
		return &""
	if moves.has(&"shove") and gap <= CAMP_RANGE and camping >= CAMP_TIME:
		return &"shove"
	return moves.keys()[0]


## Starts a swing. `damage_value` is the damage after any multiplier, which the
## caller has already applied.
func begin(body: Node3D, toward: Vector3, damage_value: float, reach_value: float,
		height: float, kind := &"", move_name := &"") -> void:
	owner_body = body
	var move := move_for(kind, move_name)
	arc = float(move["arc"])
	active_left = float(move["active"])
	push = float(move["push"])
	damage = damage_value
	reach = maxf(0.1, reach_value)
	hit_height = height
	var flat := Vector3(toward.x, 0.0, toward.z)
	direction = flat.normalized() if flat.length() > 0.001 else Vector3.FORWARD
	_hit.clear()


## True while the box is live and can still hit something.
func is_active() -> bool:
	return active_left > 0.0


## Ends the swing now. A stagger, a death or a respawn goes through here, so a
## body that was interrupted cannot land the hit it was winding up.
func stop() -> void:
	active_left = 0.0
	_hit.clear()


## Advances the swing by one physics frame: sweep first, then run the window
## down, so the frame the swing starts on is the frame it can hit on.
func tick(delta: float) -> void:
	if active_left <= 0.0:
		return
	_sweep()
	active_left = maxf(0.0, active_left - delta)


## Hits every body inside the arc that this swing has not already hit.
func _sweep() -> void:
	if owner_body == null or not is_instance_valid(owner_body):
		return
	if not owner_body.is_inside_tree():
		return
	var space := owner_body.get_world_3d().direct_space_state
	if space == null:
		return
	var shape := SphereShape3D.new()
	shape.radius = reach + BODY_ALLOWANCE
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY,
		owner_body.global_position + Vector3.UP * hit_height)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	if owner_body is CollisionObject3D:
		query.exclude = [(owner_body as CollisionObject3D).get_rid()]
	var my_team = owner_body.get("team")
	var origin := owner_body.global_position
	for hit in space.intersect_shape(query, 12):
		var body = hit.get("collider")
		if body == null or body == owner_body or _hit.has(body):
			continue
		if my_team != null and body.get("team") == my_team:
			continue
		var health := _health_of(body)
		if health == null or health.is_dead:
			continue
		var flat := Vector3(body.global_position.x - origin.x, 0.0,
			body.global_position.z - origin.z)
		var gap := flat.length()
		if gap < 0.05 or gap > reach + BODY_ALLOWANCE:
			continue
		if _angle_off(flat) > arc * 0.5:
			continue
		_hit.append(body)
		var away := flat.normalized()
		if damage > 0.0:
			if health.damage(damage, owner_body, away * push):
				hit_landed.emit(body, damage)
		else:
			# A shove moves a body without hurting it, and without handing it the
			# invulnerability frames a real hit would.
			health.shove(away * push, owner_body)
			hit_landed.emit(body, 0.0)


## How far `flat` sits off the swing's facing, in degrees.
func _angle_off(flat: Vector3) -> float:
	var facing := Vector2(direction.x, direction.z)
	var to := Vector2(flat.x, flat.z)
	if facing.length() < 0.001 or to.length() < 0.001:
		return 0.0
	return absf(rad_to_deg(facing.angle_to(to)))


func _health_of(body: Node) -> Health:
	var direct := body.get_node_or_null("Health") as Health
	if direct:
		return direct
	if body is Health:
		return body as Health
	return null
