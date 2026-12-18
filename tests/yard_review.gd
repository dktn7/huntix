extends SceneTree

# Short, isolated shots of the three floors. The continuous progression
# and reveal are exercised separately in progression.gd.
var tick := 0
var index := 0
var previous := 0

func _initialize():
	change_scene_to_file("res://city_breach.tscn")

func _physics_process(_dt):
	if not current_scene: return false
	tick += 1
	var s: Stage = current_scene.get_node("Stage")
	var p = s.player
	if tick == 1:
		current_scene.get_node("HUD/Title").begin()
		p.health.set_max_health(2000,true)
		s.spawn_gap = .14
	if tick == 1 or tick-previous == 192:
		Input.action_release("down")
		Input.action_release("right")
		index += 1
		previous = tick
		if index == 4:
			preload("res://tests/finish_run.gd").finish(self,false)
			return false
		s._clear_enemies()
		s._queue.clear()
		s._set_block(index)
		p.reset_state()
		p.position = Vector3(s.block_x-6,0,.5)
		if index < 3:
			s._next_wave()
		else:
			s._spawn_boss()
		current_scene.get_node("HUD/WaveBanner").hide()
		current_scene.follow_hunter(1.0)
	match tick-previous:
		12:
			Input.action_press("right")
			Input.action_press("down")
		96:
			Input.action_release("right")
		162:
			Input.action_release("down")
	return false
