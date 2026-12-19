class_name EnemyDirector
extends RefCounted

## Hands out attack tokens and position slots to the enemies of one stage.
##
## The rules come from the legacy Enemy design notes: only a small number of
## enemies may attack at the same time, so the player is never buried in
## overlapping swings, and every enemy walks to its own slot around the player
## instead of piling onto the same point. The stage owns one director and calls
## `tick` once per physics frame with the player position.
##
## Slots are a ring per enemy kind. An enemy claims the free slot of its ring
## that is closest to where it already stands, keeps it while it is free, and
## gives it up when it dies or leaves. A token is granted on request while the
## pool has room; when a token is released, the closest waiting enemy gets it,
## and a bruiser waits behind the grunts.

## Slots around the player, in radians from +X on the deck plane.
const RINGS := {
	&"grunt": [0.0, 1.0472, 2.0944, 3.1416, 4.1888, 5.236],
	&"ranged": [0.0, 3.1416],
	&"bruiser": [0.7854, 2.3562, 3.927, 5.4978],
}

## Smallest gap between two slot points, so two enemies never share a spot.
const SLOT_GAP := 0.9

## Attackers allowed at the same time. Two for one player, from the notes.
var tokens_max := 2
## Playfield in x and z. Slot points are kept inside it.
var bounds := Rect2(-15.0, -4.0, 30.0, 8.0)

var _holders: Array = []
var _waiting: Array = []
var _registered: Array = []
var _slots: Dictionary = {}
var _player := Vector3.ZERO


## Adds an enemy to the formation. Safe to call twice.
func register(enemy: Node3D) -> void:
	if enemy == null or _registered.has(enemy):
		return
	_registered.append(enemy)
	enemy.set("director", self)


## Removes an enemy and gives back everything it held.
func unregister(enemy: Node3D) -> void:
	if is_instance_valid(enemy) and enemy.get("director") == self:
		enemy.set("director", null)
	_registered.erase(enemy)
	_slots.erase(enemy)
	_holders.erase(enemy)
	_waiting.erase(enemy)


## Forgets every enemy, token and slot. The stage calls this between runs.
func clear() -> void:
	_registered.clear()
	_holders.clear()
	_waiting.clear()
	_slots.clear()


## Enemies registered with this director.
func enemies() -> Array:
	return _registered.duplicate()


## Enemies holding a token right now.
func attackers() -> Array:
	return _holders.duplicate()


## Enemies waiting for a token right now.
func waiting() -> Array:
	return _waiting.duplicate()


## True while this enemy may attack.
func has_token(enemy: Node3D) -> bool:
	return _holders.has(enemy)


## Asks for a token. Returns true when the enemy may attack now. A denied
## enemy joins the waiting list and is granted a token when one frees.
func request_token(enemy: Node3D) -> bool:
	if enemy == null:
		return false
	if _holders.has(enemy):
		return true
	if _holders.size() < tokens_max:
		_holders.append(enemy)
		_waiting.erase(enemy)
		return true
	if not _waiting.has(enemy):
		_waiting.append(enemy)
	return false


## Gives the token back and passes it on to the best waiting enemy.
func release_token(enemy: Node3D) -> void:
	_waiting.erase(enemy)
	if not _holders.has(enemy):
		return
	_holders.erase(enemy)
	_grant_waiting()


## Where this enemy should stand. Always returns a point: the slot it holds,
## or the closest free one, or its last known slot.
func slot_position(enemy: Node3D) -> Vector3:
	if _slots.has(enemy):
		return _slots[enemy]
	return _player


## Recomputes slots for every registered enemy. Call once per physics frame.
func tick(player_position: Vector3) -> void:
	_player = player_position
	var previous := _slots
	_slots = {}
	var by_kind := {}
	for enemy in _registered:
		if not is_instance_valid(enemy):
			continue
		if not enemy.get("alive"):
			continue
		var kind: StringName = enemy.get("kind")
		if not by_kind.has(kind):
			by_kind[kind] = []
		by_kind[kind].append(enemy)
	for kind in by_kind.keys():
		_assign(kind, by_kind[kind], previous)


## Enemies per kind, nearest first, each on its own slot.
func _assign(kind: StringName, members: Array, previous: Dictionary) -> void:
	var angles: Array = RINGS.get(kind, RINGS[&"grunt"])
	# A roster can carry more of a kind than its authored ring has slots - the
	# Spire's last wave brings three casters - and an enemy with no slot walks to
	# the player instead of holding its range. Spread them evenly when that
	# happens, keeping the authored ring for the authored counts.
	if members.size() > angles.size():
		angles = _ring(members.size())
	var used := {}
	var placed: Array = []
	var sorted := members.duplicate()
	sorted.sort_custom(func(a, b):
		return _flat(a.global_position, _player) < _flat(b.global_position, _player))
	# Keep a held slot while it is still free, so the ring does not reshuffle.
	for enemy in sorted:
		if not previous.has(enemy):
			continue
		var point: Vector3 = previous[enemy]
		var index := _index_of(angles, enemy, point)
		if index < 0 or used.has(index) or _room(placed, point) < SLOT_GAP:
			continue
		used[index] = true
		placed.append(point)
		_slots[enemy] = point
	# Fill the rest: the closest free point to the enemy that is not crowded.
	# A point can be crowded even on a free angle, because a slot near a street
	# edge is mirrored and two angles can land on the same place.
	for enemy in sorted:
		if _slots.has(enemy):
			continue
		var best := -1
		var best_gap := INF
		var fallback := -1
		var fallback_room := -INF
		for index in angles.size():
			if used.has(index):
				continue
			var point := _point(enemy, angles[index])
			var room := _room(placed, point)
			if room >= SLOT_GAP:
				var gap := _flat(enemy.global_position, point)
				if gap < best_gap:
					best_gap = gap
					best = index
			elif room > fallback_room:
				fallback_room = room
				fallback = index
		if best < 0:
			best = fallback
		if best < 0:
			continue
		used[best] = true
		var chosen := _point(enemy, angles[best])
		placed.append(chosen)
		_slots[enemy] = chosen


## Evenly spaced angles for `count` bodies around the player. Used only when a
## roster outgrows the authored ring, so the authored formations do not move.
func _ring(count: int) -> Array:
	var out := []
	var step := TAU / float(maxi(1, count))
	for i in count:
		out.append(step * float(i))
	return out


## Distance from `point` to the nearest point already placed. INF when none.
func _room(placed: Array, point: Vector3) -> float:
	var nearest := INF
	for other in placed:
		nearest = minf(nearest, _flat(other, point))
	return nearest


func _index_of(angles: Array, enemy: Node3D, point: Vector3) -> int:
	var best := -1
	var best_gap := 0.45
	for index in angles.size():
		var gap := _flat(_point(enemy, angles[index]), point)
		if gap < best_gap:
			best_gap = gap
			best = index
	return best


func _point(enemy: Node3D, angle: float) -> Vector3:
	var radius: float = enemy.get("preferred_distance")
	if radius <= 0.0:
		radius = 1.2
	var offset := Vector3(cos(angle), 0.0, sin(angle)) * radius
	var point := _clamp(_player + offset)
	# A player near a wall would squeeze the slot onto them. Mirror it instead.
	if _flat(point, _player) < radius * 0.55:
		point = _clamp(_player - offset)
	return Vector3(point.x, _player.y, point.z)


func _clamp(point: Vector3) -> Vector3:
	return Vector3(
		clampf(point.x, bounds.position.x, bounds.end.x),
		0.0,
		clampf(point.z, bounds.position.y, bounds.end.y))


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _grant_waiting() -> void:
	while _holders.size() < tokens_max:
		var best = null
		var best_rank := INF
		var keep := []
		for enemy in _waiting:
			if not is_instance_valid(enemy) or not enemy.get("alive"):
				continue
			if _flat(enemy.global_position, _player) > float(enemy.get("notice_range")):
				continue
			var rank := _rank(enemy)
			if rank < best_rank:
				best_rank = rank
				best = enemy
		for enemy in _waiting:
			if is_instance_valid(enemy) and enemy != best:
				keep.append(enemy)
		_waiting = keep
		if best == null:
			return
		_holders.append(best)


func _rank(enemy: Node3D) -> float:
	# Closer enemies first; a bruiser gives way to the grunts.
	var gap := _flat(enemy.global_position, _player)
	var slow := 1000.0 if enemy.get("kind") == &"bruiser" else 0.0
	return gap + slow
