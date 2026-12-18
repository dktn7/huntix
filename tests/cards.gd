extends SceneTree

# Checks the level-up card pick in the real scene: level 2, level 3 and level 4
# open a pick of three random unowned cards the hunter can use at that level,
# the card screen pauses the game, Esc and R wait while it is open,
# Left/Right/A/D and Enter pick a card, and each card changes the run (Iron
# Skin, Soul Siphon, Phantom Trail, Double Blink, Sharpened Edge, Swift Soles,
# Mana Shard, Lingering Shade, Veiled Shade). Also checks that different seeds
# give different offers, owned cards leave the pool, a later upgrade keeps the
# card's health bonus, and a stop clears every card effect.

var tick := 0
var phase := 0
var t := 0
var missed := 0
var scene_id := 0
var stage: Stage
var actor
var hud
var cards: Cards
var screen: CardScreen
var game: GameState
var magic: Magic
var levels: Levels
var audio: GameAudio
var frozen := {}
var step_enemy: Enemy
var zone_seen := false
var xp_130_checked := false
var xp_145_checked := false
var elapsed_paused := 0.0
var first_pick: StringName = &""
var second_pick: StringName = &""
var third_pick: StringName = &""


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
	scene_id = current_scene.get_instance_id()
	stage = current_scene.get_node("Stage")
	actor = current_scene.get_node("Dabik")
	hud = current_scene.get_node("HUD/Overlay")
	cards = stage.get_node("Cards") as Cards
	screen = current_scene.get_node("HUD/CardScreen") as CardScreen
	game = current_scene.get_node("GameState") as GameState
	magic = actor.get_node("Magic") as Magic
	levels = stage.get_node("Levels") as Levels
	audio = current_scene.get_node("Audio") as GameAudio
	frozen.clear()


func begin_run():
	current_scene.get_node("HUD/Title").begin()
	stage.max_deaths = 999
	stage.spawn_gap = 0.05
	stage.wave_gap = 0.1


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


func kill_one() -> bool:
	freeze_enemies()
	for enemy in stage.enemies.duplicate():
		if is_instance_valid(enemy) and enemy.alive:
			enemy.health.kill()
			return true
	return false


func bleed_count() -> int:
	var count := 0
	for child in current_scene.get_children():
		if child is BleedZone:
			count += 1
	return count


func reload(next_phase: int):
	phase = next_phase
	t = 0
	change_scene_to_file("res://city_breach.tscn")


func all_allowed(list: Array, level: int) -> bool:
	if list.size() != 3 or cards.choice_ranks.size() != list.size():
		return false
	var seen := {}
	for i in list.size():
		var id = list[i]
		if not Cards.ALL.has(id) or seen.has(id):
			return false
		if level < int(Cards.MIN_LEVEL.get(id, 1)):
			return false
		var rank: int = cards.choice_ranks[i]
		var current: int = cards.rank_of(id)
		if current == 0:
			if rank != 1:
				return false
		elif current == 1:
			if rank != 2:
				return false
		else:
			return false
		seen[id] = true
	return seen.size() == list.size()


func offer_until(level: int, wanted: StringName) -> bool:
	for attempt in 200:
		if not cards.offer_for(level):
			return false
		if cards.choices.has(wanted):
			return true
	return false


func pick_card(level: int, wanted: StringName) -> bool:
	if not offer_until(level, wanted):
		return false
	return cards.pick(cards.choices.find(wanted))


func pick_card_rank(level: int, wanted: StringName, rank: int) -> bool:
	for attempt in 300:
		if not cards.offer_for(level):
			return false
		var index := cards.choices.find(wanted)
		if index >= 0 and cards.choice_ranks[index] == rank:
			return cards.pick(index)
	return false


func verify_effect(id: StringName) -> void:
	match id:
		Cards.SHARPENED_EDGE:
			verify(absf(actor.attack.damage_mult - 1.12) < 0.0001, "Sharpened Edge raises attack damage by 12%")
		Cards.SWIFT_SOLES:
			verify(absf(actor.speed_mult - 1.12) < 0.0001, "Swift Soles raises movement speed by 12%")
		Cards.IRON_SKIN:
			verify(actor.health.max_health == 120.0 and actor.health.current_health == 120.0, "Iron Skin adds 20 max HP and restores 20 HP")
			verify(hud.health_text == "120 / 120", "the HUD shows the new health")
		Cards.MANA_SHARD:
			var expected := 120.0 + 20.0 * (levels.level - 1) + Cards.MANA_GAIN
			verify(is_equal_approx(magic.max_mana, expected) and is_equal_approx(magic.mana, expected), "Mana Shard adds 30 max mana and restores 30 mana")
		Cards.PHANTOM_TRAIL:
			verify(magic.mod_trail, "Phantom Trail turns on its bleed effect")
		Cards.DOUBLE_BLINK:
			verify(magic.mod_double_blink and magic.max_step_charges() == 2 and magic.step_charges == 2, "Double Blink turns on its second charge")
		Cards.SOUL_SIPHON:
			verify(magic.mod_siphon, "Soul Siphon turns on its Shadow Step heal")
		Cards.LINGERING_SHADE:
			verify(magic.mod_clone_long, "Lingering Shade turns on the longer clone")
		Cards.VEILED_SHADE:
			verify(magic.mod_clone_fast, "Veiled Shade turns on the faster clone")


func _physics_process(_delta):
	if not current_scene:
		return false
	tick += 1
	match phase:
		0:
			if tick == 1:
				setup()
				begin_run()
			elif tick == 3:
				verify(cards is Cards and screen is CardScreen, "the scene has the Cards node and the card screen")
				verify(cards.owned.is_empty() and not cards.is_open(), "the run starts with no cards and no pick")
				verify(not screen.active and not paused, "the card screen starts closed and the game runs")
				verify(cards.ALL.size() == 9, "the card pool holds nine cards")
				verify(cards.title_of(Cards.MANA_SHARD) == "Mana Shard" and cards.title_of(Cards.LINGERING_SHADE) == "Lingering Shade" and cards.title_of(Cards.VEILED_SHADE) == "Veiled Shade", "the new cards keep their names")
				verify(cards.kind_of(Cards.MANA_SHARD) == "ARCANE" and cards.kind_of(Cards.LINGERING_SHADE) == "SPELL MOD", "the new cards carry their kinds")
				verify(int(Cards.MIN_LEVEL.get(Cards.LINGERING_SHADE, 1)) == 3 and int(Cards.MIN_LEVEL.get(Cards.VEILED_SHADE, 1)) == 3, "the Shadow Clone cards unlock at level 3")
				# The draw uses the node's own RNG, so the same seed repeats and
				# different seeds vary the offer.
				cards.rng.seed = 7
				cards.offer_for(2)
				var seeded_first := cards.choices.duplicate()
				cards.reset()
				cards.rng.seed = 7
				cards.offer_for(2)
				verify(cards.choices == seeded_first, "the same seed repeats the same offer")
				cards.reset()
				var offers := {}
				var offers_ok := true
				var clone_gated := true
				for seed_value in range(1, 25):
					cards.rng.seed = seed_value
					if not cards.offer_for(2) or not all_allowed(cards.choices, 2):
						offers_ok = false
					if cards.choices.has(Cards.LINGERING_SHADE) or cards.choices.has(Cards.VEILED_SHADE):
						clone_gated = false
					offers[str(cards.choices)] = true
					cards.reset()
				verify(offers_ok, "every seeded level 2 offer holds three different allowed cards")
				verify(clone_gated, "Shadow Clone cards stay out of level 2 offers")
				verify(offers.size() >= 2, "different seeds give different level 2 offers")
			if tick >= 3:
				freeze_enemies()
				if cards.is_open():
					verify(levels.xp == 60 and levels.level == 2 and stage.kills == 4, "four grunt kills reach 60 XP and level 2")
					phase = 1
					t = 0
				elif tick > 3:
					kill_one()
		1:
			t += 1
			freeze_enemies()
			match t:
				1:
					verify(cards.is_open() and cards.offer_level == 2, "level 2 opens a card pick")
					verify(all_allowed(cards.choices, 2), "the level 2 offer holds three different allowed cards")
					verify(screen.active and screen.visible and screen.choices == cards.choices and screen.level == 2, "the card screen shows the level 2 offer")
					verify(paused and not game.paused, "the card screen pauses the tree without opening the pause menu")
					verify(screen.selected == 0, "the first card starts selected")
					elapsed_paused = stage.elapsed
					key(KEY_ESCAPE)
				2:
					verify(screen.active and paused and not game.paused, "Esc does not close the card screen")
					verify(absf(stage.elapsed - elapsed_paused) < 0.001, "the stage clock stops during a card pick")
					# The first 0.12 s of the entrance ignore keys. This Enter press
					# must not pick a card while the cards are sliding in.
					verify(screen._time < CardScreen.INPUT_GUARD, "the entrance guard is still active")
					key(KEY_ENTER)
				3:
					verify(screen.active and cards.is_open(), "input during the entrance does not pick a card")
				10:
					verify(screen._time >= CardScreen.INPUT_GUARD, "the entrance guard has passed")
					key(KEY_RIGHT)
				11:
					verify(screen.selected == 1, "Right moves the card selection")
					verify(audio.count_of(&"menu_move") == 1, "moving the card selection plays the move sound")
					key(KEY_D)
				12:
					verify(screen.selected == 2, "D moves the card selection")
					key(KEY_LEFT)
				13:
					verify(screen.selected == 1, "Left moves the card selection back")
					key(KEY_D)
				14:
					verify(screen.selected == 2, "D returns to the third card")
					first_pick = cards.choices[2]
					key(KEY_ENTER)
				15:
					verify(cards.owned == [first_pick], "Enter picks the selected card")
					verify(not cards.is_open() and not screen.active and not paused, "the pick closes the screen and resumes the game")
					verify(audio.count_of(&"menu_confirm") == 1, "picking a card plays the confirm sound")
					verify(cards.has(first_pick), "the card is marked as owned")
					verify_effect(first_pick)
					verify(levels.level == 2 and not paused, "the run carries on at level 2")
					phase = 2
					t = 0
		2:
			freeze_enemies()
			if cards.is_open():
				verify(levels.xp == 160 and levels.level == 3, "ten kills reach 160 XP and level 3")
				verify(xp_130_checked and xp_145_checked, "130 XP and 145 XP opened no card")
				phase = 3
				t = 0
			else:
				kill_one()
				if levels.xp == 130 and not xp_130_checked:
					xp_130_checked = true
					verify(not cards.is_open(), "130 XP after wave 2 opens no card")
				if levels.xp == 145 and not xp_145_checked:
					xp_145_checked = true
					verify(not cards.is_open(), "145 XP after the first wave 3 grunt opens no card")
				if tick > 3000:
					verify(false, "the run reaches level 3 in time")
					quit(1)
		3:
			t += 1
			freeze_enemies()
			match t:
				1:
					while cards.is_open() and cards.owned.has(cards.choices[2]):
						cards.offer_for(3)
					verify(cards.is_open() and cards.offer_level == 3, "level 3 opens a card pick")
					verify(all_allowed(cards.choices, 3), "the level 3 offer holds three different allowed cards")
					verify(screen.active and paused and not game.paused, "the level 3 pick pauses the tree")
					verify(not levels.is_max() and levels.next_threshold() == 205 and magic.is_unlocked(Magic.CLONE), "level 3 unlocks Shadow Clone and leaves level 4 at 205 XP")
					var expected := 160.0 + (Cards.MANA_GAIN if cards.has(Cards.MANA_SHARD) else 0.0)
					verify(is_equal_approx(magic.max_mana, expected) and is_equal_approx(magic.mana, expected), "level 3 raises maximum mana to 160 plus any Mana Shard bonus and refills it")
					if cards.has(Cards.IRON_SKIN):
						verify(actor.health.max_health == 120.0, "the level 2 card stays after level 3")
					key(KEY_R)
					key(KEY_ESCAPE)
				2:
					verify(current_scene.get_instance_id() == scene_id, "R does not restart while a card pick is open")
					verify(screen.active and paused and not game.paused, "R and Esc keep the card pick open")
				10:
					key(KEY_RIGHT)
				11:
					verify(screen.selected == 1, "Right moves to the second card")
					key(KEY_RIGHT)
				12:
					verify(screen.selected == 2, "Right moves to the third card")
					second_pick = cards.choices[2]
					key(KEY_ENTER)
				13:
					verify(cards.owned == [first_pick, second_pick], "Enter picks the selected level 3 card")
					verify(not cards.is_open() and not screen.active and not paused, "the level 3 pick resumes the game")
					verify_effect(second_pick)
					phase = 4
					t = 0
		4:
			freeze_enemies()
			if cards.is_open():
				verify(levels.xp == 205 and levels.level == 4, "the last wave enemy brings 205 XP and level 4")
				phase = 5
				t = 0
			else:
				kill_one()
				if tick > 3000:
					verify(false, "the run reaches level 4 in time")
					quit(1)
		5:
			t += 1
			freeze_enemies()
			match t:
				1:
					verify(cards.is_open() and cards.offer_level == 4, "level 4 opens the last card pick before the boss")
					verify(all_allowed(cards.choices, 4), "the level 4 offer holds three different allowed cards")
					verify(paused and not game.paused and screen.active and screen.level == 4, "the level 4 pick pauses the game and shows on the screen")
					var expected := 180.0 + (Cards.MANA_GAIN if cards.has(Cards.MANA_SHARD) else 0.0)
					verify(is_equal_approx(magic.max_mana, expected) and is_equal_approx(magic.mana, expected), "level 4 raises maximum mana to 180 plus any Mana Shard bonus and refills it")
					while cards.owned.has(cards.choices[0]):
						cards.offer_for(4)
					third_pick = cards.choices[0]
					verify(cards.pick(0), "the suite picks the first level 4 card")
				2:
					verify(cards.owned == [first_pick, second_pick, third_pick], "the third card joins the owned cards")
					verify_effect(third_pick)
					verify(not cards.is_open() and not screen.active and not paused, "the level 4 pick closes and resumes the game")
					stage.stop()
				3:
					verify(not cards.is_open() and cards.owned.is_empty(), "a stop clears the owned cards")
					verify(not magic.mod_siphon and not magic.mod_trail and not magic.mod_double_blink and not magic.mod_clone_long and not magic.mod_clone_fast, "a stop turns off every card modifier")
					verify(magic.step_charges == 1, "a stop restores the single Shadow Step charge")
					verify(is_equal_approx(magic.mana, 120.0) and is_equal_approx(magic.max_mana, 120.0), "a stop restores the 120 mana pool")
					verify(actor.health.max_health == 100.0 and actor.health.current_health <= 100.0, "a stop restores the base health")
					verify(is_equal_approx(actor.attack.damage_mult, 1.0) and is_equal_approx(actor.speed_mult, 1.0), "a stop restores the base damage and speed")
					verify(stage.upgrades.bonus_health == 0.0, "a stop clears the card health bonus")
					verify(not paused and not screen.active, "a stop leaves the game unpaused")
					reload(6)
		6:
			if t == 0 and current_scene.get_instance_id() == scene_id:
				return false
			t += 1
			if t == 1:
				setup()
				begin_run()
			elif t == 2:
				freeze_enemies()
				if stage.enemies.is_empty():
					t = 1
					return false
				verify(pick_card(3, Cards.PHANTOM_TRAIL), "the suite picks Phantom Trail")
				verify(cards.has(Cards.PHANTOM_TRAIL) and magic.mod_trail, "Phantom Trail turns on its bleed effect")
				verify(not paused and not screen.active, "the pick resumes the game")
				for enemy in stage.enemies:
					if is_instance_valid(enemy) and enemy.alive:
						step_enemy = enemy
						break
				actor.global_position = Vector3(step_enemy.global_position.x - 2.0, 0.0, step_enemy.global_position.z)
				actor.direction = Vector3.RIGHT
				actor.velocity = Vector3.ZERO
				magic.mana = 120.0
				verify(magic.cast(Magic.STEP), "Shadow Step casts on a grunt")
				verify(is_equal_approx(step_enemy.health.current_health, 50.0), "the grunt takes the 30 damage strike")
				verify(bleed_count() == 1, "Phantom Trail leaves one bleed zone")
				zone_seen = bleed_count() == 1
			elif t == 36:
				verify(zone_seen and bleed_count() == 1, "the bleed zone stays for its duration")
				verify(is_equal_approx(step_enemy.health.current_health, 44.0), "the first bleed tick deals 6 damage at 0.5 s")
			elif t == 145:
				verify(bleed_count() == 0, "the bleed zone frees itself after 2 s")
				verify(step_enemy.health.current_health <= 32.0 and step_enemy.health.current_health >= 26.0, "the zone deals its four 6 damage ticks")
				stage.stop()
				reload(7)
		7:
			if t == 0 and current_scene.get_instance_id() == scene_id:
				return false
			t += 1
			if t == 1:
				setup()
				begin_run()
			elif t == 2:
				freeze_enemies()
				if stage.enemies.is_empty():
					t = 1
					return false
				verify(pick_card(3, Cards.DOUBLE_BLINK), "the suite picks Double Blink")
				verify(cards.has(Cards.DOUBLE_BLINK) and magic.mod_double_blink, "Double Blink turns on its second charge")
				verify(magic.step_charges == 2 and magic.max_step_charges() == 2, "Shadow Step starts with two charges")
				verify(hud.spell_lines.size() == 2 and hud.spell_lines[0] == "E  SHADOW STEP  x2", "the HUD shows both Shadow Step charges")
				for enemy in stage.enemies:
					if is_instance_valid(enemy) and enemy.alive:
						step_enemy = enemy
						break
				actor.global_position = Vector3(step_enemy.global_position.x - 2.0, 0.0, step_enemy.global_position.z)
				actor.direction = Vector3.RIGHT
				actor.velocity = Vector3.ZERO
				magic.mana = 120.0
				magic.step_cooldown = 0.0
				verify(magic.cast(Magic.STEP), "the first Shadow Step casts")
				verify(magic.step_charges == 1, "one charge remains")
				verify(magic.step_cooldown == 0.0, "no cooldown starts while a charge remains")
				verify(magic.can_cast(Magic.STEP), "Shadow Step can cast again at once")
				verify(hud.spell_lines[0] == "E  SHADOW STEP  x1", "the HUD shows one charge left")
				verify(magic.cast(Magic.STEP), "the second Shadow Step casts in quick succession")
				verify(magic.step_charges == 0, "both charges are spent")
				verify(magic.step_cooldown > 3.4, "the 3.5 s cooldown starts after the second cast")
				verify(not magic.cast(Magic.STEP), "a third cast is refused on cooldown")
				verify(hud.spell_lines[0] == "E  SHADOW STEP  x0", "the HUD shows no charges left")
				verify(is_equal_approx(step_enemy.health.current_health, 20.0), "both steps strike the same grunt for 30 each")
				magic.step_cooldown = 0.02
			elif t == 8:
				verify(magic.step_charges == 2, "both charges return when the cooldown ends")
				verify(magic.can_cast(Magic.STEP), "Shadow Step can cast again after the refill")
				verify(hud.spell_lines[0] == "E  SHADOW STEP  x2", "the HUD shows both charges again")
				stage.stop()
				reload(8)
		8:
			if t == 0 and current_scene.get_instance_id() == scene_id:
				return false
			t += 1
			if t == 1:
				setup()
				begin_run()
			elif t == 2:
				freeze_enemies()
				if stage.enemies.is_empty():
					t = 1
					return false
				verify(pick_card(2, Cards.SHARPENED_EDGE), "the suite picks Sharpened Edge")
				verify(cards.has(Cards.SHARPENED_EDGE), "Sharpened Edge is owned")
				verify(absf(actor.attack.damage_mult - 1.12) < 0.0001, "Sharpened Edge raises attack damage by 12%")
				for enemy in stage.enemies:
					if is_instance_valid(enemy) and enemy.alive:
						step_enemy = enemy
						break
				actor.global_position = Vector3(step_enemy.global_position.x - 1.5, 0.0, step_enemy.global_position.z)
				actor.direction = Vector3.RIGHT
				actor.attack.clear_cooldown()
				verify(actor.attack.light(), "a light swing starts with Sharpened Edge")
				verify(absf(step_enemy.health.current_health - (80.0 - 12.0 * 1.12)) < 0.01, "a light hit deals 12 x 1.12 damage")
				var rank_rule := true
				var saw_upgrade := false
				for attempt in 40:
					if not cards.offer_for(2):
						rank_rule = false
						break
					for i in cards.choices.size():
						if cards.choices[i] == Cards.SHARPENED_EDGE:
							saw_upgrade = true
							if cards.choice_ranks[i] != 2:
								rank_rule = false
				verify(rank_rule and saw_upgrade, "an owned rank 1 card is offered again only at rank 2")
				verify(pick_card(2, Cards.SWIFT_SOLES), "the suite picks Swift Soles")
				verify(absf(actor.speed_mult - 1.12) < 0.0001, "Swift Soles raises movement speed by 12%")
				verify(pick_card(2, Cards.IRON_SKIN), "the suite picks Iron Skin")
				verify(actor.health.max_health == 120.0, "Iron Skin raises max HP to 120")
				stage.essence.add(30)
				verify(stage.upgrades.buy(&"iron"), "IRON SKIN can be bought after the card")
				verify(actor.health.max_health == 145.0 and actor.health.current_health == 145.0, "the bought IRON SKIN keeps the +20 card health")
				verify(stage.upgrades.bonus_health == 20.0, "Upgrades tracks the card health bonus")
				stage.stop()
				verify(cards.owned.is_empty(), "a stop clears all three stat cards")
				verify(is_equal_approx(actor.attack.damage_mult, 1.0), "a stop restores the base attack multiplier")
				verify(is_equal_approx(actor.speed_mult, 1.0), "a stop restores the base speed multiplier")
				verify(actor.health.max_health == 100.0 and stage.upgrades.bonus_health == 0.0, "a stop clears the card health bonus")
				verify(stage.upgrades.level_of(&"iron") == 0, "a stop clears the bought upgrade")
				verify(not paused and not screen.active, "the stopped game stays unpaused")
				reload(9)
		9:
			if t == 0 and current_scene.get_instance_id() == scene_id:
				return false
			t += 1
			if t == 1:
				setup()
				begin_run()
			elif t == 2:
				freeze_enemies()
				if stage.enemies.is_empty():
					t = 1
					return false
				verify(pick_card(2, Cards.MANA_SHARD), "the suite picks Mana Shard")
				verify(cards.has(Cards.MANA_SHARD), "Mana Shard is owned")
				verify(is_equal_approx(magic.max_mana, 150.0) and is_equal_approx(magic.mana, 150.0), "Mana Shard adds 30 max mana and restores 30 mana")
				verify(hud.mana_text == "MANA 150 / 150", "the HUD shows the larger mana pool")
				var upgrade_rule := true
				for attempt in 40:
					if not cards.offer_for(2):
						upgrade_rule = false
						break
					for i in cards.choices.size():
						if cards.choices[i] == Cards.MANA_SHARD and cards.choice_ranks[i] != 2:
							upgrade_rule = false
				verify(upgrade_rule, "Mana Shard is offered again only at rank 2 once owned")
				levels.add_xp(60)
				verify(levels.level == 2, "60 XP reaches level 2 with Mana Shard owned")
				verify(is_equal_approx(magic.max_mana, 170.0) and is_equal_approx(magic.mana, 170.0), "the level-up adds +20 mana on top of Mana Shard")
				verify(cards.is_open() and cards.offer_level == 2, "the level-up opens a pick")
				var new_index := -1
				for i in cards.choices.size():
					if cards.choice_ranks[i] == 1 and not cards.owned.has(cards.choices[i]):
						new_index = i
						break
				verify(new_index >= 0, "the level-up offer holds a new rank 1 card")
				verify(cards.pick(new_index), "the suite takes the new level-up card")
				verify(is_equal_approx(magic.max_mana, 170.0), "a second card pick keeps the Mana Shard bonus")
				stage.stop()
				verify(is_equal_approx(magic.max_mana, 120.0) and is_equal_approx(magic.mana, 120.0) and magic.bonus_mana == 0.0, "a stop clears Mana Shard and restores the 120 mana pool")
				verify(not paused and not screen.active, "the stopped game stays unpaused")
				reload(10)
		10:
			if t == 0 and current_scene.get_instance_id() == scene_id:
				return false
			t += 1
			if t == 1:
				setup()
				begin_run()
			elif t == 2:
				freeze_enemies()
				if stage.enemies.is_empty():
					t = 1
					return false
				verify(pick_card(4, Cards.LINGERING_SHADE), "level 4 can offer Lingering Shade")
				verify(cards.has(Cards.LINGERING_SHADE) and magic.mod_clone_long and not magic.mod_clone_fast, "Lingering Shade turns on the longer clone")
				levels.level = 3
				levels.xp = 160
				levels.changed.emit()
				magic.mana = 100.0
				magic.clone_cooldown = 0.0
				verify(magic.cast(Magic.CLONE), "Shadow Clone casts with Lingering Shade")
				verify(magic.clone_left > 4.9 and magic.clone_left <= 5.0, "Lingering Shade makes the clone taunt for 5 s")
				verify(magic.clone_cooldown > 8.9 and magic.clone_cooldown <= 9.0, "Lingering Shade keeps the 9 s cooldown")
				stage.stop()
				verify(is_equal_approx(magic.max_mana, 120.0) and not magic.mod_clone_long, "a stop clears Lingering Shade")
				reload(11)
		11:
			if t == 0 and current_scene.get_instance_id() == scene_id:
				return false
			t += 1
			if t == 1:
				setup()
				begin_run()
			elif t == 2:
				freeze_enemies()
				if stage.enemies.is_empty():
					t = 1
					return false
				verify(pick_card(4, Cards.VEILED_SHADE), "the suite picks Veiled Shade")
				verify(cards.has(Cards.VEILED_SHADE) and magic.mod_clone_fast and not magic.mod_clone_long, "Veiled Shade turns on the faster clone")
				levels.level = 3
				levels.xp = 160
				levels.changed.emit()
				magic.mana = 100.0
				magic.clone_cooldown = 0.0
				verify(magic.cast(Magic.CLONE), "Shadow Clone casts with Veiled Shade")
				verify(magic.clone_left > 2.9 and magic.clone_left <= 3.0, "Veiled Shade keeps the 3 s taunt")
				verify(magic.clone_cooldown > 4.9 and magic.clone_cooldown <= 5.0, "Veiled Shade cuts the cooldown to 5 s")
				stage.stop()
				verify(not magic.mod_clone_fast and is_equal_approx(magic.max_mana, 120.0), "a stop clears Veiled Shade")
				verify(not paused and not screen.active, "the game stays unpaused after Veiled Shade")
				reload(12)
		12:
			if t == 0 and current_scene.get_instance_id() == scene_id:
				return false
			t += 1
			if t == 1:
				setup()
				begin_run()
			elif t == 2:
				freeze_enemies()
				if stage.enemies.is_empty():
					t = 1
					return false
				# Hold the hunter at level 1 so the health and mana numbers are clean.
				levels.xp = 0
				levels.level = 1
				levels.changed.emit()
				cards.reset()
				var rank1_order := [Cards.SHARPENED_EDGE, Cards.SWIFT_SOLES, Cards.IRON_SKIN, Cards.MANA_SHARD, Cards.PHANTOM_TRAIL, Cards.DOUBLE_BLINK, Cards.SOUL_SIPHON, Cards.LINGERING_SHADE, Cards.VEILED_SHADE]
				var pick1_ok := true
				for id in rank1_order:
					if not pick_card_rank(4, id, 1):
						pick1_ok = false
				verify(pick1_ok and cards.owned.size() == 9, "all nine cards can be picked at rank 1")
				var all_rank1 := true
				for id in rank1_order:
					if cards.rank_of(id) != 1:
						all_rank1 = false
				verify(all_rank1, "every owned card starts at rank 1")
				verify(absf(actor.attack.damage_mult - 1.12) < 0.0001 and absf(actor.speed_mult - 1.12) < 0.0001, "rank 1 Sharpened Edge and Swift Soles give 1.12")
				verify(actor.health.max_health == 120.0 and is_equal_approx(magic.max_mana, 150.0), "rank 1 Iron Skin and Mana Shard give +20 HP and +30 mana")
				verify(magic.trail_damage == 6.0 and magic.trail_duration == 2.0 and magic.max_step_charges() == 2 and magic.siphon_heal == 8.0, "rank 1 spell cards use their first values")
				verify(magic.clone_long_bonus == 2.0 and magic.clone_fast_cooldown == 5.0, "rank 1 clone cards use their first values")
				var offers_ok := true
				for attempt in 10:
					if not cards.offer_for(4):
						offers_ok = false
						break
					for i in cards.choices.size():
						if cards.choice_ranks[i] != 2 or cards.rank_of(cards.choices[i]) != 1:
							offers_ok = false
				verify(offers_ok, "after all nine rank 1 cards every offer is a rank 2 upgrade")
				verify(cards.description_of(Cards.SHARPENED_EDGE) == Cards.CARDS[Cards.SHARPENED_EDGE]["description"], "an owned rank 1 card shows its rank 1 text")
				var pick2_ok := true
				for id in rank1_order:
					if not pick_card_rank(4, id, 2):
						pick2_ok = false
				verify(pick2_ok, "all nine cards can be upgraded to rank 2")
				var all_rank2 := true
				for id in rank1_order:
					if cards.rank_of(id) != 2:
						all_rank2 = false
				verify(all_rank2 and cards.owned.size() == 9, "rank 2 keeps nine owned cards")
				verify(absf(actor.attack.damage_mult - 1.24) < 0.0001 and absf(actor.speed_mult - 1.24) < 0.0001, "rank 2 Sharpened Edge and Swift Soles give 1.24")
				verify(actor.health.max_health == 140.0 and is_equal_approx(magic.max_mana, 180.0), "rank 2 Iron Skin and Mana Shard give +40 HP and +60 mana in total")
				verify(magic.trail_damage == 9.0 and magic.trail_duration == 2.5 and magic.max_step_charges() == 3 and magic.step_charges == 3, "rank 2 Phantom Trail uses 9 damage for 2.5 s and Double Blink holds three charges")
				verify(magic.siphon_heal == 16.0 and magic.clone_long_bonus == 4.0 and magic.clone_fast_cooldown == 3.0, "rank 2 Soul Siphon, Lingering Shade and Veiled Shade use their stronger values")
				verify(cards.description_of(Cards.SHARPENED_EDGE) == Cards.CARDS[Cards.SHARPENED_EDGE]["description2"], "an owned rank 2 card shows its rank 2 text")
				verify(not cards.offer_for(4), "no offer opens when every card is at max rank")
				stage.stop()
				verify(cards.owned.is_empty() and cards.ranks.is_empty(), "a stop clears every card and rank")
				verify(absf(actor.attack.damage_mult - 1.0) < 0.0001 and absf(actor.speed_mult - 1.0) < 0.0001, "a stop restores base damage and speed from rank 2")
				verify(actor.health.max_health == 100.0 and is_equal_approx(magic.max_mana, 120.0), "a stop restores base health and mana from rank 2")
				verify(not magic.mod_double_blink_rank2 and magic.max_step_charges() == 1 and magic.step_charges == 1, "a stop clears rank 2 charges")
				verify(magic.trail_damage == 6.0 and magic.trail_duration == 2.0 and magic.siphon_heal == 8.0 and magic.clone_long_bonus == 2.0 and magic.clone_fast_cooldown == 5.0, "a stop restores every spell value to rank 1 defaults")
				verify(not paused and not screen.active, "the game stays unpaused at the end of the suite")
				quit(1 if missed else 0)
	return false
