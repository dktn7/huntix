extends SceneTree

# Checks the run record in the real scene: it starts at zero, counts damage
# both ways, kills and downs, copies the stage clock, shows damage on the
# result panel, resets on a stop, and starts fresh after a restart.

const MAX_DOWNS := 1

var tick := 0
var phase := 0
var t := 0
var missed := 0
var first_id := 0
var second_id := 0
var stage: Stage
var actor
var hud
var stats: RunStats
var frozen := {}
var removed := 0.0
var expected := 12.0
var frozen_elapsed := 0.0

func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	change_scene_to_file("res://city_breach.tscn")

func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1

func setup():
	actor = current_scene.get_node("Dabik")
	stage = current_scene.get_node("Stage")
	hud = current_scene.get_node("HUD/Overlay")
	stats = stage.stats
	frozen.clear()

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

func freeze_enemies():
	for enemy in stage.enemies:
		if not frozen.has(enemy):
			frozen[enemy] = true
			enemy.set_physics_process(false)

func _physics_process(_delta):
	if not current_scene:
		return false
	tick += 1
	# A level-up card pick pauses the stage. This suite checks the run record,
	# so it takes the first card whenever one opens.
	var card_picker := current_scene.get_node_or_null("Stage/Cards") as Cards
	if card_picker and card_picker.is_open():
		card_picker.pick(0)
	match phase:
		0:
			if tick == 1:
				first_id = current_scene.get_instance_id()
				setup()
				current_scene.get_node("HUD/Title").begin()
				stage.max_deaths = 999
			elif tick == 2:
				verify(stats is RunStats, "stage finds the Stats child")
				verify(stats.kills == 0 and stats.downs == 0, "run record starts at zero")
				verify(stats.damage_dealt == 0.0 and stats.damage_taken == 0.0, "damage starts at zero")
				stage.spawn_gap = 0.05
				stage.walk_between_waves = false  # Isolate the timed arena fixture.
				stage.wave_gap = 0.1
				stage.boss_gap = 0.05
			elif tick >= 2:
				freeze_enemies()
				match tick:
					3:
						var enemy: Enemy = stage.enemies[0]
						verify(enemy.health.damage(12.0, actor), "hit lands on the first enemy")
						verify(stats.damage_dealt == 12.0, "damage dealt is counted")
						verify(stats.kills == 0, "damage is not a kill")
					4:
						var enemy: Enemy = stage.enemies[0]
						verify(actor.health.damage(6.0, enemy), "enemy hit lands on the player")
						verify(stats.damage_taken == 6.0, "damage taken is counted")
						verify(stats.essence_earned == 0, "a hit adds no essence")
						verify(stats.damage_dealt == 12.0, "damage dealt is unchanged")
					45:
						# The player immunity window is 0.55 s and is over by now.
						verify(actor.health.damage(9.0, stage.enemies[0]), "second hit lands on the player")
						verify(stats.damage_taken == 15.0, "both hits are added to damage taken")
					50:
						verify(stage.enemies.size() == 4, "wave 1 has four enemies")
						verify(stats.elapsed == stage.elapsed, "run record copies the stage clock")
						removed = 0.0
						for enemy in stage.enemies.duplicate():
							removed += enemy.health.current_health
							enemy.health.damage(999.0, actor)
						expected += removed
					52:
						verify(stage.kills == 4 and stats.kills == 4, "kills are counted")
						verify(stats.essence_earned == 40, "kills add their essence to the record")
						verify(stats.damage_dealt == expected, "dealt damage adds the full removal of both enemies")
						verify(stats.damage_taken == 15.0, "frozen enemies add no damage taken")
						verify(stats.downs == 0, "no down yet")
					80:
						verify(stage.wave == 2 and stage.enemies.size() == 4, "wave 2 is running")
						verify(stats.kills == 4, "wave 2 adds no kill yet")
						removed = 0.0
						for enemy in stage.enemies.duplicate():
							removed += enemy.health.current_health
							enemy.health.damage(999.0, actor)
						expected += removed
					82:
						verify(stats.kills == 8, "wave 2 kills are counted")
						verify(stats.damage_dealt == expected, "wave 2 damage is counted")
					115:
						verify(stage.wave == 3 and stage.enemies.size() == 3, "wave 3 is running")
						removed = 0.0
						for enemy in stage.enemies.duplicate():
							removed += enemy.health.current_health
							enemy.health.damage(999.0, actor)
						expected += removed
					117:
						verify(stage.state == Stage.RUNNING and stage.kills == 11, "wave 3 clears before the boss")
					120:
						stage.entrance.complete()
						verify(stage.boss != null and is_instance_valid(stage.boss), "the boss spawns after wave 3")
						if stage.boss != null:
							var boss: Boss = stage.boss
							boss.set_physics_process(false)
							removed = boss.health.current_health
							expected += removed
							boss.health.damage(999.0, actor)
					122:
						verify(stage.state == Stage.WON, "defeating the boss clears the zone")
						verify(stats.kills == 12, "all twelve kills are in the record")
						verify(stats.damage_dealt == expected, "all damage dealt is in the record")
						verify(stats.damage_taken == 15.0, "all damage taken is in the record")
						verify(stats.elapsed == stage.elapsed and stats.elapsed > 1.5, "the record has the run time")
						verify(hud.result_visible and hud.result_lines.size() == 7, "result panel shows the six lines and the boss rank")
						verify(hud.result_lines[3] == "DAMAGE DEALT %d" % int(stats.damage_dealt), "panel shows damage dealt")
						verify(hud.result_lines[4] == "DAMAGE TAKEN 15", "panel shows damage taken")
						verify(hud.result_lines[5] == "ESSENCE 435", "panel shows the essence earned with the rank A bonus")
						verify(hud.result_lines[6] == "VRAEL RANK A   +100 ESSENCE   +150 XP", "panel shows the boss rank")
						frozen_elapsed = stats.elapsed
					124:
						verify(stats.elapsed == frozen_elapsed, "the record clock stops after the result")
						stats.reset()
						verify(stats.kills == 0 and stats.downs == 0, "reset clears the count")
						verify(stats.damage_dealt == 0.0 and stats.damage_taken == 0.0, "reset clears damage")
						verify(stats.elapsed == 0.0, "reset clears the time")
						verify(stats.essence_earned == 0, "reset clears the essence")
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
				verify(stats.kills == 0 and stats.downs == 0, "a loaded scene starts a fresh record")
				verify(stats.damage_dealt == 0.0 and stats.damage_taken == 0.0, "a fresh record has no damage")
				verify(stats.essence_earned == 0, "a fresh record has no essence")
				actor.health.kill()
			elif t == 5:
				verify(stage.state == Stage.LOST, "the last down loses the stage")
				verify(stats.downs == 1, "the down is in the record")
				verify(stats.damage_taken == 0.0, "a kill with no hit adds no damage taken")
				verify(hud.result_lines.size() == 6 and hud.result_lines[3] == "DAMAGE DEALT 0", "failed panel shows damage dealt")
				verify(hud.result_lines[4] == "DAMAGE TAKEN 0", "failed panel shows damage taken")
				verify(hud.result_lines[5] == "ESSENCE 0", "failed panel shows zero essence")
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
				verify(stage.state == Stage.RUNNING and stats.kills == 0, "restart starts a fresh record")
				verify(stats.downs == 0 and not hud.result_visible, "restart clears the record and the panel")
			elif t == 4:
				preload("res://tests/finish_run.gd").finish(self, bool(missed))
	return false
