extends SceneTree

# Checks the stage loop in the real scene: waves spawn on the markers, kills are
# counted, the last wave clears with a result panel, the third down loses the
# run, and a restart after a result starts fresh.

const MAX_DOWNS := 1

var tick := 0
var phase := 0
var t := 0
var first_id := 0
var second_id := 0
var stage: Stage
var actor
var hud
var missed := 0
var wave_signals := 0
var boss_signals := 0
var finished_signals := 0
var last_won := false
var frozen_elapsed := 0.0
var seen := {}
var spawn_at := Vector3.ZERO

func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	change_scene_to_file("res://city_breach.tscn")

func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1

func on_wave(_index: int, _total: int, _count: int):
	wave_signals += 1

func on_boss(_boss: Boss):
	boss_signals += 1


func on_finished(won: bool):
	finished_signals += 1
	last_won = won

func key(code: Key):
	var down := InputEventKey.new()
	down.physical_keycode = code
	down.keycode = code
	down.pressed = true
	Input.parse_input_event(down)
	var up := InputEventKey.new()
	up.physical_keycode = code
	up.keycode = code
	up.pressed = false
	Input.parse_input_event(up)
	Input.flush_buffered_events()

func setup():
	actor = current_scene.get_node("Dabik")
	stage = current_scene.get_node("Stage")
	hud = current_scene.get_node("HUD/Overlay")
	stage.wave_started.connect(on_wave)
	stage.boss_started.connect(on_boss)
	stage.finished.connect(on_finished)

func _physics_process(_delta):
	if not current_scene:
		return false
	tick += 1
	# A level-up card pick pauses the stage. This suite checks the stage loop,
	# so it takes the first card whenever one opens.
	var card_picker := current_scene.get_node_or_null("Stage/Cards") as Cards
	if card_picker and card_picker.is_open():
		card_picker.pick(0)
	if stage and stage.enemies.size() > 0:
		for enemy in stage.enemies:
			if not seen.has(enemy):
				seen[enemy] = enemy.global_position
	match phase:
		0:
			if tick == 1:
				first_id = current_scene.get_instance_id()
				current_scene.get_node("HUD/Title").begin()
				setup()
			elif tick == 4:
				verify(not (current_scene.get_node("GameState") as GameState).at_title, "the title screen releases the stage")
				verify(stage.state == Stage.RUNNING, "the run is running")
				verify(stage.wave == 1, "wave 1 starts with the scene")
				verify(stage.kills == 0 and stage.deaths == 0, "the run starts at zero")
				# Keep the idle test player alive while the run is played out.
				stage.max_deaths = 999
				stage.spawn_gap = 0.05
				stage.boss_gap = 0.02
			elif tick == 60:
				verify(stage.enemies.size() == 4, "wave 1 spawns four enemies")
				verify(stage.kills == 0, "no kills yet")
				verify(hud.stage_wave == "WAVE 1 / 3", "hud shows the wave")
				verify(hud.stage_kills == "KILLS 0 / 12", "hud shows the kills")
				if stage.enemies.size() == 4:
					var enemy: Enemy = stage.enemies[0]
					verify(enemy.active and enemy.body.visible, "spawned enemy is on")
					verify(enemy.target == actor, "spawned enemy targets the player")
					verify(enemy.get_parent() == current_scene, "spawned enemy lives at the scene root")
					verify(enemy.health.current_health == enemy.health.max_health, "spawned enemy starts at full health")
					var on_marker := false
					if seen.has(enemy):
						spawn_at = seen[enemy]
						for child in stage.get_children():
							if child is Marker3D and spawn_at.distance_to(child.global_position) < 0.6:
								on_marker = true
					verify(on_marker, "spawned enemy starts on a spawn marker")
			elif tick == 62:
				for enemy in stage.enemies.duplicate():
					enemy.health.kill()
				verify(stage.route_open,"clear opens the road")
			elif tick == 64:
				verify(stage.kills == 4, "four kills counted")
				verify(stage.enemies.is_empty(), "killed enemies leave the list")
				verify(hud.stage_kills == "KILLS 4 / 12", "hud follows the kills")
				verify(stage.wave == 1 and stage.state == Stage.RUNNING, "wave 1 ends before wave 2")
				actor.position = Vector3(stage.block_x+26.5,0,0)
			elif tick == 240:
				verify(wave_signals == 1, "wave 2 is announced")
				verify(stage.wave == 2, "wave 2 is running")
				verify(stage.enemies.size() == 4, "wave 2 has four enemies")
				verify(stage.kills == 4, "kills carry over")
			elif tick == 242:
				for enemy in stage.enemies.duplicate():
					enemy.health.kill()
				verify(stage.route_open,"clear opens the road")
			elif tick == 244:
				verify(stage.kills == 8 and stage.enemies.is_empty(), "wave 2 cleared")
				actor.position = Vector3(stage.block_x+26.5,0,0)
			elif tick == 460:
				verify(wave_signals == 2, "wave 3 is announced")
				verify(stage.wave == 3, "wave 3 is running")
				verify(stage.enemies.size() == 3, "wave 3 has three enemies")
			elif tick == 462:
				for enemy in stage.enemies.duplicate():
					enemy.health.kill()
				verify(stage.route_open,"clear opens the road")
				actor.position = Vector3(stage.block_x+26.5,0,0)
			elif tick == 466:
				verify(stage.state == Stage.RUNNING, "clearing the last wave starts the boss wait")
				verify(stage.kills == 11 and stage.enemies.is_empty(), "all eleven wave enemies counted")
				stage.entrance.complete()
				verify(stage.boss != null and is_instance_valid(stage.boss), "the boss enters after the last wave")
				verify(boss_signals == 1, "the boss entrance is announced")
				verify(stage.boss.health.max_health == 600.0, "the boss has its full health")
				verify(not hud.result_visible, "the run stays live during the boss fight")
				if stage.boss != null:
					verify(hud.boss != null and hud.boss == stage.boss, "hud follows the boss")
					verify(hud.boss_ratio == 1.0 and hud.boss_phase == 1, "hud boss bar starts full in phase 1")
			elif tick == 468:
				if stage.boss != null:
					stage.boss.health.kill()
			elif tick == 470:
				verify(stage.state == Stage.WON, "defeating the boss clears the zone")
				verify(finished_signals == 1 and last_won, "the win is reported once")
				verify(stage.kills == 12, "all twelve enemies counted")
				verify(stage.enemies.is_empty() and stage.boss == null, "enemies and boss are gone after the win")
				verify(hud.result_visible and hud.result_title == "ZONE CLEAR", "hud shows the clear panel")
				verify(hud.result_lines.size() == 7 and hud.result_lines[0] == "KILLS 12 / 12", "clear panel shows the kills and the boss rank")
				verify(stage.elapsed > 7.0, "run time is counted")
				verify(hud.stage_time.begins_with("TIME 0:"), "hud shows the run time")
				frozen_elapsed = stage.elapsed
			elif tick == 478:
				verify(stage.elapsed == frozen_elapsed, "time stops after the result")
			elif tick == 482:
				phase = 1
				t = 0
				change_scene_to_file("res://city_breach.tscn")
		1:
			if current_scene.get_instance_id() == first_id:
				return false
			t += 1
			if t == 1:
				setup()
				second_id = current_scene.get_instance_id()
				stage.max_deaths = MAX_DOWNS
			elif t == 3:
				verify(stage.state == Stage.RUNNING and stage.kills == 0 and stage.wave == 1, "a loaded scene starts a fresh run")
				actor.health.kill()
			elif t == 5:
				verify(stage.state == Stage.LOST, "the last down loses the stage")
				verify(finished_signals == 2 and not last_won, "the loss is reported once")
				verify(stage.deaths == 1, "the down is counted")
				verify(stage.enemies.is_empty(), "enemies leave on a loss")
				verify(hud.result_visible and hud.result_title == "STAGE FAILED", "hud shows the failed panel")
				verify(hud.result_lines.size() == 6 and hud.result_lines[2] == "DOWNS 1 / 1", "failed panel shows the downs")
				key(KEY_R)
			elif t == 7:
				phase = 2
				t = 0
		2:
			if current_scene.get_instance_id() == second_id:
				return false
			t += 1
			if t == 2:
				setup()
				verify(stage.state == Stage.RUNNING and stage.kills == 0, "restart after a result starts a new run")
				verify(not hud.result_visible, "restart clears the result panel")
			elif t == 4:
				preload("res://tests/finish_run.gd").finish(self, bool(missed))
	return false
