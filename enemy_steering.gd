class_name EnemySteering
extends RefCounted

## Classic steering behaviours for the enemies: seek and arrive toward a point,
## separation so two bodies never try to stand in the same spot, and a wall slide
## that keeps a body inside the walkable rectangle. Everything returns a desired
## horizontal velocity in units per second; the caller owns the decision to move.
##
## Nothing here reads the player, the stage or the sheet: it is pure motion, which
## is what makes it testable on its own.

## Bodies nearer than this are pushed apart.
var separation_radius := 1.7
## Push at zero distance, in units per second. Falls off to nothing at the radius.
var separation_strength := 3.6
## Inside this distance an approach slows down instead of arriving at full speed.
var arrive_radius := 1.1


## Velocity that walks `from` toward `to` at `speed`, easing in over the last
## `arrive_radius` so a body settles on a slot instead of jittering over it.
func arrive(from: Vector3, to: Vector3, speed: float) -> Vector3:
	var to_point := to - from
	to_point.y = 0.0
	var distance := to_point.length()
	if distance < 0.02 or speed <= 0.0:
		return Vector3.ZERO
	var wanted := speed
	if distance < arrive_radius:
		wanted = speed * (distance / arrive_radius)
	return to_point / distance * wanted


## Straight-line velocity toward a point, with no easing.
func seek(from: Vector3, to: Vector3, speed: float) -> Vector3:
	var to_point := to - from
	to_point.y = 0.0
	if to_point.length() < 0.02 or speed <= 0.0:
		return Vector3.ZERO
	return to_point.normalized() * speed


## Sum of the pushes that keep bodies apart, nearest neighbour loudest.
func separate(from: Vector3, others: Array) -> Vector3:
	var push := Vector3.ZERO
	for other in others:
		var node := other as Node3D
		if node == null or not node.is_inside_tree():
			continue
		var between := from - node.global_position
		between.y = 0.0
		var distance := between.length()
		if distance < 0.001:
			# Two bodies exactly on top of each other: split them along x so the
			# pair always separates instead of standing still forever.
			push += Vector3(separation_strength, 0.0, 0.0)
			continue
		if distance >= separation_radius:
			continue
		var weight := 1.0 - distance / separation_radius
		push += between / distance * separation_strength * weight
	return push


## Keeps a desired velocity from walking a body out of the rectangle. The part of
## the motion that points at a wall is dropped, so the body slides along it
## rather than stopping dead.
func inside(from: Vector3, desired: Vector3, area: Rect2, radius: float) -> Vector3:
	var out := desired
	var left := area.position.x + radius
	var right := area.end.x - radius
	var back := area.position.y + radius
	var front := area.end.y - radius
	if from.x <= left and out.x < 0.0:
		out.x = 0.0
	if from.x >= right and out.x > 0.0:
		out.x = 0.0
	if from.z <= back and out.z < 0.0:
		out.z = 0.0
	if from.z >= front and out.z > 0.0:
		out.z = 0.0
	return out


## Pushes a body back inside the rectangle when something outside this class has
## moved it out: knockback, a charge, a spawn point past the edge.
func clamp_inside(position: Vector3, area: Rect2, radius: float) -> Vector3:
	return Vector3(
		clampf(position.x, area.position.x + radius, area.end.x - radius),
		position.y,
		clampf(position.z, area.position.y + radius, area.end.y - radius))
