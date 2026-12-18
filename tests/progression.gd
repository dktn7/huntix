extends SceneTree

var tick := 0
var step := 0
var cleared := 0
var failed := false
var previous := 0
var review := false

func _initialize():
	review = "--review" in OS.get_cmdline_user_args()
	change_scene_to_file("res://city_breach.tscn")

func check(ok: bool, what: String):
	print("PASS " if ok else "FAIL ",what)
	if not ok: failed = true

func shot(label: String):
	if review and DisplayServer.get_name() != "headless":
		root.get_texture().get_image().save_png("res://.godot/block"+label+".png")

func _physics_process(_dt):
	if not current_scene: return false
	tick += 1
	var s: Stage = current_scene.get_node("Stage")
	var p = s.player
	if tick == 1:
		current_scene.get_node("HUD/Title").begin()
		s.spawn_gap = .07
		s.boss_gap = .4
		p.health.set_max_health(2000,true)
	if s.cards.is_open(): s.cards.pick(0)
	if tick > 2600:
		printerr("FAIL stalled ",step," ",p.position)
		quit(1)
		return false
	match step:
		0:
			if tick-previous == 8: shot("entry"+str(cleared))
			if s.enemies.size() == Stage.WAVES[cleared].size():
				check(s.wave == cleared+1 and s.block_x == cleared*36,"correct block and wave "+str(s.wave))
				check(p.clamp_to_arena(Vector3(150,0,0)).x == s.block_x+15.5,"dash cannot skip fight")
				for e in s.enemies:
					check(absf(e.position.x-s.block_x)<16,"enemy in current block")
				if review and DisplayServer.get_name() != "headless":
					p.position = Vector3(s.block_x+11,0,0)
					current_scene.follow_hunter(1)
				previous = tick
				step = 1
		1:
			if tick-previous == (90 if review else 10):
				for e in s.enemies.duplicate(): e.health.kill()
				cleared += 1
				previous = tick
				step = 2
		2:
			if tick-previous > (48 if review else 100):
				check(s.route_open and s.enemies.is_empty() and not s.boss and not s.entrance.active and s.wave == cleared,"clear holds until crossing")
				shot("gate"+str(cleared))
				Input.action_press("right")
				step = 3
		3:
			if p.position.x >= s.block_x+20 and p.position.x < s.block_x+20.13: shot("cross"+str(cleared))
			if s.block_x == cleared*36:
				Input.action_release("right")
				check(not s.route_open and p.is_on_floor(),"walked through gate "+str(cleared))
				check(p.get_node("Respawn").respawn_point.x == s.block_x-8,"local respawn point")
				if cleared == 1 and not review:
					p.health.kill()
					check(not p.alive,"downed in freight yard")
					p.get_node("Respawn").respawn_now()
					check(p.alive and p.position.x == 28 and s.wave == 2,"revived in same encounter")
				previous = tick
				step = 0 if cleared < 3 else 4
		4:
			if s.entrance.active:
				check(s.kills==11 and not s.boss,"reveal before live boss")
				step = 5
		5:
			if s.boss_alive():
				check(s.boss.position.x > 108 and s.boss.bounds.position.x > 90,"VRAEL in containment")
				previous = tick
				step = 6
		6:
			if tick-previous > 32:
				shot("boss")
				for body in [s.boss,p]:
					check(root.get_visible_rect().has_point(current_scene.camera.unproject_position(body.position)),"duel framed")
				s.boss.health.kill()
				check(s.state==Stage.WON and s.kills==12,"victory only after VRAEL")
				step = 7
				preload("res://tests/finish_run.gd").finish(self,failed)
	return false
