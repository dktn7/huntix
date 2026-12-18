extends SceneTree

# Checks essence and upgrades in the real scene: kills pay essence into the
# wallet and the record, keys 1 and 2 buy BLADES and IRON SKIN, prices rise per
# level, maxed upgrades stop, a stop resets the run, and a loaded scene starts
# fresh.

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
var essence: Essence
var upgrades: Upgrades
var frozen := {}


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
	essence = stage.essence
	upgrades = stage.upgrades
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
	match phase:
		0:
			if tick == 1:
				first_id = current_scene.get_instance_id()
				setup()
				current_scene.get_node("HUD/Title").begin()
				stage.max_deaths = 999
				stage.spawn_gap = 0.05
				stage.walk_between_waves = false  # Isolate the timed arena fixture.
				stage.wave_gap = 0.1
			elif tick == 2:
				verify(essence is Essence, "stage finds the Essence child")
				verify(upgrades is Upgrades, "stage finds the Upgrades child")
				verify(essence.amount == 0, "the wallet starts empty")
				verify(upgrades.level_of(&"blades") == 0 and upgrades.level_of(&"iron") == 0, "upgrades start at level zero")
				verify(actor.attack.light_damage == 12.0 and actor.attack.heavy_damage == 26.0, "base attack damage is unchanged")
				verify(actor.health.max_health == 100.0 and actor.health.current_health == 100.0, "base health is unchanged")
				verify(hud.essence_text == "ESSENCE 0", "hud shows the empty wallet")
				verify(hud.upgrade_lines.size() == 2, "hud shows two upgrade lines")
				verify(hud.upgrade_lines.size() == 2 and hud.upgrade_lines[0] == "1  BLADES LV 0  30", "hud shows the blades price")
				verify(hud.upgrade_lines.size() == 2 and hud.upgrade_lines[1] == "2  IRON SKIN LV 0  30", "hud shows the iron skin price")
			elif tick >= 3:
				freeze_enemies()
				match tick:
					3:
						verify(stage.enemies.size() >= 1, "wave 1 has an enemy")
						if stage.enemies.is_empty():
							return false
						var enemy: Enemy = stage.enemies[0]
						verify(enemy.essence_reward == 10, "a brute carries an essence reward of 10")
						verify(enemy.health.damage(999.0, actor), "the kill hits the enemy")
					4:
						verify(stage.kills == 1 and essence.amount == 10, "a kill pays essence into the wallet")
						verify(stats.essence_earned == 10, "the kill is recorded as essence earned")
						verify(hud.essence_text == "ESSENCE 10", "hud shows the new balance")
						verify(not upgrades.buy(&"blades"), "an upgrade fails when the wallet is short")
						verify(essence.amount == 10 and upgrades.level_of(&"blades") == 0, "a failed buy changes nothing")
					5:
						essence.add(50)
						verify(essence.amount == 60 and hud.essence_text == "ESSENCE 60", "added essence shows on the hud")
						verify(upgrades.buy(&"blades"), "blades can be bought for 30")
						verify(essence.amount == 30, "blades cost 30 essence")
						verify(upgrades.level_of(&"blades") == 1, "blades reaches level 1")
						verify(actor.attack.light_damage == 16.0 and actor.attack.heavy_damage == 34.0, "blades raise light and heavy damage")
						verify(upgrades.cost_of(&"blades") == 60, "the next blades level costs 60")
						verify(hud.upgrade_lines[0] == "1  BLADES LV 1  60", "hud shows the new blades price")
						verify(not upgrades.buy(&"blades"), "blades need 60 when the wallet has 30")
						verify(essence.amount == 30 and upgrades.level_of(&"blades") == 1, "the short buy changes nothing")
					6:
						verify(upgrades.buy(&"iron"), "iron skin can be bought for 30")
						verify(essence.amount == 0, "iron skin cost 30 essence")
						verify(upgrades.level_of(&"iron") == 1, "iron skin reaches level 1")
						verify(actor.health.max_health == 125.0 and actor.health.current_health == 125.0, "iron skin raises maximum and current health")
						verify(upgrades.cost_of(&"iron") == 60, "the next iron skin level costs 60")
						verify(hud.upgrade_lines[1] == "2  IRON SKIN LV 1  60", "hud shows the new iron skin price")
						verify(not upgrades.buy(&"iron"), "iron skin needs 60 when the wallet has 0")
						verify(actor.health.max_health == 125.0, "a short iron skin buy changes nothing")
					7:
						essence.add(300)
						key(KEY_1)
					8:
						verify(upgrades.level_of(&"blades") == 2, "key 1 buys the next blades level")
						verify(essence.amount == 240, "level 2 blades cost 60")
						verify(actor.attack.light_damage == 20.0 and actor.attack.heavy_damage == 42.0, "level 2 blades add more damage")
						verify(upgrades.cost_of(&"blades") == 90, "the third blades level costs 90")
						verify(hud.upgrade_lines[0] == "1  BLADES LV 2  90", "hud shows the third blades price")
						key(KEY_2)
					9:
						verify(upgrades.level_of(&"iron") == 2, "key 2 buys the next iron skin level")
						verify(essence.amount == 180, "level 2 iron skin costs 60")
						verify(actor.health.max_health == 150.0 and actor.health.current_health == 150.0, "level 2 iron skin adds 50 health")
						verify(upgrades.cost_of(&"iron") == 90, "the third iron skin level costs 90")
						key(KEY_1)
					10:
						verify(upgrades.level_of(&"blades") == 3, "key 1 buys the third blades level")
						verify(essence.amount == 90, "level 3 blades cost 90")
						verify(actor.attack.light_damage == 24.0 and actor.attack.heavy_damage == 50.0, "level 3 blades add more damage")
						verify(upgrades.cost_of(&"blades") == -1, "blades has no next level")
						verify(hud.upgrade_lines[0] == "1  BLADES MAX", "hud shows blades at max")
						key(KEY_1)
					11:
						verify(upgrades.level_of(&"blades") == 3 and essence.amount == 90, "a maxed blades press changes nothing")
						key(KEY_2)
					12:
						verify(upgrades.level_of(&"iron") == 3, "key 2 buys the third iron skin level")
						verify(essence.amount == 0, "level 3 iron skin cost 90")
						verify(actor.health.max_health == 175.0 and actor.health.current_health == 175.0, "level 3 iron skin adds 75 health")
						verify(upgrades.cost_of(&"iron") == -1, "iron skin has no next level")
						verify(hud.upgrade_lines[1] == "2  IRON SKIN MAX", "hud shows iron skin at max")
						verify(hud.essence_text == "ESSENCE 0", "hud shows the spent wallet")
						key(KEY_2)
					13:
						verify(upgrades.level_of(&"iron") == 3 and actor.health.max_health == 175.0, "a maxed iron skin press changes nothing")
						stage.stop()
						verify(stage.state == Stage.IDLE, "the stage stops for the reset")
						verify(essence.amount == 0 and hud.essence_text == "ESSENCE 0", "a stop empties the wallet")
						verify(stats.essence_earned == 0, "a stop clears the earned essence record")
						verify(upgrades.level_of(&"blades") == 0 and upgrades.level_of(&"iron") == 0, "a stop clears the levels")
						verify(actor.attack.light_damage == 12.0 and actor.attack.heavy_damage == 26.0, "a stop restores the base damage")
						verify(actor.health.max_health == 100.0 and actor.health.current_health <= 100.0, "a stop restores the base health")
						verify(hud.upgrade_lines[0] == "1  BLADES LV 0  30", "hud shows the reset price")
						essence.add(300)
						verify(not upgrades.buy(&"blades"), "a stopped stage refuses a buy")
						verify(essence.amount == 300 and upgrades.level_of(&"blades") == 0, "a refused buy changes nothing")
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
			elif t == 3:
				verify(essence.amount == 0 and stats.essence_earned == 0, "a loaded scene starts with an empty wallet and record")
				verify(upgrades.level_of(&"blades") == 0 and upgrades.level_of(&"iron") == 0, "a loaded scene starts with no upgrades")
				verify(actor.attack.light_damage == 12.0 and actor.health.max_health == 100.0, "a loaded scene starts with the base stats")
				verify(hud.essence_text == "ESSENCE 0" and hud.upgrade_lines[0] == "1  BLADES LV 0  30", "the hud starts fresh")
				quit(1 if missed else 0)
	return false
