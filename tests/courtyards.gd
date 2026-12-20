extends SceneTree

# Move south across the old road limit in each arena. Isolate one pursuer
# so a hit reaction cannot mask the boundary being tested. The yard window
# runs long enough for the slower first approach a wave arrives with.
var tick := 0
var failed := false

func _initialize():
	change_scene_to_file("res://city_breach.tscn")

func check(ok: bool, message: String):
	print("PASS " if ok else "FAIL ",message)
	failed = failed or not ok

func _physics_process(_dt):
	if not current_scene: return false
	var s: Stage = current_scene.get_node("Stage")
	var p = s.player
	if tick == 0:
		current_scene.get_node("HUD/Title").begin()
		s._queue.clear()
		p.health.set_max_health(5000,true)
	var index := 1+tick/330
	var frame := tick%330
	tick += 1
	var x := Stage.BLOCK*index
	var south: float = Stage.SOUTH[index]
	match frame:
		0:
			s._set_block(index)
			s.wave = mini(index+1,3)
			p.position = Vector3(x-6,0,0)
			p.velocity = Vector3.ZERO
			current_scene.follow_hunter(1)
			if index == 3:
				s._spawn_boss()
				s.boss.set_physics_process(false)
			else:
				s._spawn({"kind":&"grunt","point":Vector3(x+13,.2,-3)})
			Input.action_press("down")
			Input.action_press("left")
		48:
			Input.action_release("left")
			check(p.position.x < x-9 and p.position.z > 3,"diagonal into block "+str(index))
		197:
			Input.action_release("down")
			check(absf(p.position.z-south)<.03 and p.is_on_floor(),"walk to south edge "+str(index))
			check(p.clamp_to_arena(Vector3(x+20,0,south)).x == x+15.5,"closed east at full depth")
			if index == 3:
				var camera: Camera3D = current_scene.camera
				current_scene.follow_hunter(1)
				for point in [p.position,s.boss.position+Vector3.UP*5]:
					check(root.get_visible_rect().has_point(camera.unproject_position(point)),"opposite corners framed")
				s.boss._move_flat(Vector3(x,0,30))
				check(s.boss.position.z > 16 and s.boss.position.z < south,"boss reaches safety ring perimeter")
		318:
			if index < 3:
				check(s.enemies[0].position.z > 4.1,"pursuit into yard "+str(index))
				s._clear_enemies()
				p.exit_open = true
				check(p.clamp_to_arena(Vector3(x+21,0,south)).x == x+15.5,"no exit through side wall")
				check(p.clamp_to_arena(Vector3(x+21,0,1)).x > x+16,"road open after clear")
			else:
				preload("res://tests/finish_run.gd").finish(self,failed)
	return false
