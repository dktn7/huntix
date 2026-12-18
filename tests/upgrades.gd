extends SceneTree

# Checks essence and upgrades in the real scene: kills pay essence into the
# wallet and the record, keys 1 and 2 buy BLADES and IRON SKIN, the five levels
# cost 20, 25, 30, 30 and 30 essence (135 for a full track), maxed upgrades
# stop, a stop resets the run, and a loaded scene starts fresh.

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
				verify(hud.upgrade_lines.size() == 2 and hud.upgrade_lines[0] == "1  BLADES LV 0  20", "hud shows the blades price")
				verify(hud.upgrade_lines.size() == 2 and hud.upgrade_lines[1] == "2  IRON SKIN LV 0  20", "hud shows the iron skin price")
				verify(upgrades.cost_of(&"blades") == 20 and upgrades.cost_of(&"iron") == 20, "the first upgrade level costs 20")
				verify(upgrades.COSTS == [20, 25, 30, 30, 30], "the five levels cost 20, 25, 30, 30 and 30")
				var total_cost := 0
				for cost in Upgrades.COSTS:
					total_cost += cost
				verify(total_cost == 135, "a full upgrade track costs 135 essence, the full wave clear")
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
						essence.add(10)
						verify(essence.amount == 20 and hud.essence_text == "ESSENCE 20", "added essence shows on the hud")
						verify(upgrades.buy(&"blades"), "blades can be bought for 20")
						verify(essence.amount == 0, "blades cost 20 essence")
						verify(upgrades.level_of(&"blades") == 1, "blades reaches level 1")
						verify(actor.attack.light_damage == 16.0 and actor.attack.heavy_damage == 34.0, "blades raise light and heavy damage")
						verify(upgrades.cost_of(&"blades") == 25, "the next blades level costs 25")
						verify(hud.upgrade_lines[0] == "1  BLADES LV 1  25", "hud shows the new blades price")
						verify(not upgrades.buy(&"blades"), "blades need 25 when the wallet has 0")
						verify(essence.amount == 0 and upgrades.level_of(&"blades") == 1, "the short buy changes nothing")
					6:
						essence.add(20)
						verify(upgrades.buy(&"iron"), "iron skin can be bought for 20")
						verify(essence.amount == 0, "iron skin cost 20 essence")
						verify(upgrades.level_of(&"iron") == 1, "iron skin reaches level 1")
						verify(actor.health.max_health == 125.0 and actor.health.current_health == 125.0, "iron skin raises maximum and current health")
						verify(upgrades.cost_of(&"iron") == 25, "the next iron skin level costs 25")
						verify(hud.upgrade_lines[1] == "2  IRON SKIN LV 1  25", "hud shows the new iron skin price")
						verify(not upgrades.buy(&"iron"), "iron skin needs 25 when the wallet has 0")
						verify(actor.health.max_health == 125.0, "a short iron skin buy changes nothing")
					7:
						essence.add(100)
						key(KEY_1)
					8:
						verify(upgrades.level_of(&"blades") == 2, "key 1 buys the next blades level")
						verify(essence.amount == 75, "level 2 blades cost 25")
						verify(actor.attack.light_damage == 20.0 and actor.attack.heavy_damage == 42.0, "level 2 blades add more damage")
						verify(upgrades.cost_of(&"blades") == 30, "the third blades level costs 30")
						verify(hud.upgrade_lines[0] == "1  BLADES LV 2  30", "hud shows the third blades price")
						key(KEY_2)
					9:
						verify(upgrades.level_of(&"iron") == 2, "key 2 buys the next iron skin level")
						verify(essence.amount == 50, "level 2 iron skin costs 25")
						verify(actor.health.max_health == 150.0 and actor.health.current_health == 150.0, "level 2 iron skin adds 50 health")
						verify(upgrades.cost_of(&"iron") == 30, "the third iron skin level costs 30")
						key(KEY_1)
					10:
						verify(upgrades.level_of(&"blades") == 3, "key 1 buys the third blades level")
						verify(essence.amount == 20, "level 3 blades cost 30")
						verify(actor.attack.light_damage == 24.0 and actor.attack.heavy_damage == 50.0, "level 3 blades add more damage")
						verify(upgrades.cost_of(&"blades") == 30, "the fourth blades level costs 30")
						verify(hud.upgrade_lines[0] == "1  BLADES LV 3  30", "hud shows the fourth blades price")
						verify(not upgrades.buy(&"iron"), "iron skin needs 30 when the wallet has 20")
						essence.add(115)
						key(KEY_1)
					11:
						verify(upgrades.level_of(&"blades") == 4, "key 1 buys the fourth blades level")
						verify(essence.amount == 105, "level 4 blades cost 30")
						verify(actor.attack.light_damage == 28.0 and actor.attack.heavy_damage == 58.0, "level 4 blades add more damage")
						verify(upgrades.cost_of(&"blades") == 30, "the fifth blades level costs 30")
						verify(hud.upgrade_lines[0] == "1  BLADES LV 4  30", "hud shows the fifth blades price")
						key(KEY_1)
					12:
						verify(upgrades.level_of(&"blades") == 5, "key 1 buys the fifth blades level")
						verify(essence.amount == 75, "level 5 blades cost 30")
						verify(actor.attack.light_damage == 32.0 and actor.attack.heavy_damage == 66.0, "level 5 blades add more damage")
						verify(upgrades.cost_of(&"blades") == -1, "blades has no next level")
						verify(hud.upgrade_lines[0] == "1  BLADES MAX", "hud shows blades at max")
						key(KEY_1)
					13:
						verify(upgrades.level_of(&"blades") == 5 and essence.amount == 75, "a maxed blades press changes nothing")
						key(KEY_2)
					14:
						verify(upgrades.level_of(&"iron") == 3, "key 2 buys the third iron skin level")
						verify(essence.amount == 45, "level 3 iron skin cost 30")
						verify(actor.health.max_health == 175.0 and actor.health.current_health == 175.0, "level 3 iron skin adds 75 health")
						verify(upgrades.cost_of(&"iron") == 30, "the fourth iron skin level costs 30")
						verify(hud.upgrade_lines[1] == "2  IRON SKIN LV 3  30", "hud shows the fourth iron skin price")
						key(KEY_2)
					15:
						verify(upgrades.level_of(&"iron") == 4, "key 2 buys the fourth iron skin level")
						verify(essence.amount == 15, "level 4 iron skin cost 30")
						verify(actor.health.max_health == 200.0 and actor.health.current_health == 200.0, "level 4 iron skin adds 100 health")
						verify(upgrades.cost_of(&"iron") == 30, "the fifth iron skin level costs 30")
						verify(hud.upgrade_lines[1] == "2  IRON SKIN LV 4  30", "hud shows the fifth iron skin price")
						verify(not upgrades.buy(&"iron"), "the fifth iron skin level needs 30 when the wallet has 15")
						essence.add(15)
						key(KEY_2)
					16:
						verify(upgrades.level_of(&"iron") == 5, "key 2 buys the fifth iron skin level")
						verify(essence.amount == 0, "level 5 iron skin cost 30")
						verify(actor.health.max_health == 225.0 and actor.health.current_health == 225.0, "level 5 iron skin adds 125 health")
						verify(upgrades.cost_of(&"iron") == -1, "iron skin has no next level")
						verify(hud.upgrade_lines[1] == "2  IRON SKIN MAX", "hud shows iron skin at max")
						verify(hud.essence_text == "ESSENCE 0", "hud shows the spent wallet")
						key(KEY_2)
					17:
						verify(upgrades.level_of(&"iron") == 5 and actor.health.max_health == 225.0 and essence.amount == 0, "a maxed iron skin press changes nothing")
						stage.stop()
						verify(stage.state == Stage.IDLE, "the stage stops for the reset")
						verify(essence.amount == 0 and hud.essence_text == "ESSENCE 0", "a stop empties the wallet")
						verify(stats.essence_earned == 0, "a stop clears the earned essence record")
						verify(upgrades.level_of(&"blades") == 0 and upgrades.level_of(&"iron") == 0, "a stop clears the levels")
						verify(actor.attack.light_damage == 12.0 and actor.attack.heavy_damage == 26.0, "a stop restores the base damage")
						verify(actor.health.max_health == 100.0 and actor.health.current_health <= 100.0, "a stop restores the base health")
						verify(hud.upgrade_lines[0] == "1  BLADES LV 0  20", "hud shows the reset price")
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
				verify(hud.essence_text == "ESSENCE 0" and hud.upgrade_lines[0] == "1  BLADES LV 0  20", "the hud starts fresh")
				quit(1 if missed else 0)
	return false
