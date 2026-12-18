extends SceneTree

# Walk the second crossing at normal speed. Script the clear so the camera
# can follow the guide lights all the way to the steam leak.
var tick := 0
var failed := false

func _initialize():
	change_scene_to_file("res://city_breach.tscn")

func check(ok: bool, message: String):
	print("PASS " if ok else "FAIL ",message)
	failed = failed or not ok

func _physics_process(_dt):
	if not current_scene: return false
	tick += 1
	var s: Stage = current_scene.get_node("Stage")
	var d = current_scene.get_node("District")
	var c = current_scene.get_node("Crossings")
	var p = s.player
	match tick:
		1:
			current_scene.get_node("HUD/Title").begin()
			s._queue.clear()
			s._set_block(1)
			s.spawn_gap = .06
			s._next_wave()
			p.position = Vector3(35,0,0)
			current_scene.follow_hunter(1)
		20:
			check(not c.guide_lights[1].visible and c.gates[1].visible,"closed lane has no green lights")
			check(not d.stops[0].visible and not d.stops[1].visible,"no distant train prompts")
			check(not d.displays[-1].visible and not d.displays[1].visible,"no distant station prompts")
		35:
			for enemy in s.enemies.duplicate():
				enemy.health.kill()
		40:
			check(s.route_open and c.guide_lights[1].visible and not c.gates[1].visible,"road lights reveal the open crossing")
			Input.action_press("right")
		330:
			Input.action_release("right")
			check(s.wave == 3 and p.position.x > 68,"walked from hoist to cooling pipes")
			check(not c.guide_lights[1].visible and c.gates[1].visible,"lights switch off behind the hunter")
		355:
			preload("res://tests/finish_run.gd").finish(self,failed)
	if s.cards.is_open(): s.cards.pick(0)
	return false
