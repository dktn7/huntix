extends StaticBody3D

## One local waypoint around an upright street box, used only while approaching.
## Keep combat impulses and the choice of target with the actor.
var half: Vector2

static func approach(body: CharacterBody3D, goal: Vector3, radius: float) -> Vector3:
	if not body.is_inside_tree(): return goal
	var start := body.global_position
	start.y = 0
	var end := Vector3(goal.x,0,goal.z)
	var nearest := INF
	var result := goal
	for box: Node3D in body.get_tree().get_nodes_in_group(&"street_obstacles"):
		var center := box.global_position
		center.y = 0
		if start.distance_squared_to(center) > 36: continue
		var extent := Vector3(box.half.x+radius,1,box.half.y+radius)
		var bounds := AABB(center-extent,extent*2)
		var hit = bounds.intersects_segment(start,end)
		if hit == null or start.distance_squared_to(hit) >= nearest: continue
		var delta: Vector3 = hit-center
		var front := absf(delta.z)/extent.z > absf(delta.x)/extent.x
		var normal := Vector3.BACK*signf(delta.z) if front else Vector3.RIGHT*signf(delta.x)
		if (end-start).dot(normal) >= 0: continue
		nearest = start.distance_squared_to(hit)
		var face := center + normal*(extent.z if front else extent.x)
		var edge := Vector3.RIGHT*(extent.x+.24) if front else Vector3.BACK*(extent.z+.24)
		var a := face-edge
		var b := face+edge
		var corner := a if start.distance_to(a)+end.distance_to(a) < start.distance_to(b)+end.distance_to(b) else b
		result = corner + normal*.1
	return result
