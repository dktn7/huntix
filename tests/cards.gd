extends SceneTree

# Checks the level-up card pick in the real scene: level 2 and level 3 open a
# pick of cards, the card screen pauses the game, Esc and R wait while it is
# open, Left/Right/A/D and Enter pick a card, and each card changes the run
# (Iron Skin, Soul Siphon, Phantom Trail, Double Blink, Sharpened Edge, Swift
# Soles). Also checks that a later upgrade keeps the card's health bonus and
# that a stop clears every card effect.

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
var first_card_offer := 0
var step_enemy: Enemy
var cast_tick := 0
var zone_seen := false
var xp_130_checked := false
var xp_145_checked := false
var elapsed_paused := 0.0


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
	stage.walk_between_waves = false  # Isolate the timed arena fixture.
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


func key_down(code: Key):
	var down := InputEventKey.new()
	down.physical_keycode = code
	down.keycode = code
	down.pressed = true
	Input.parse_input_event(down)
	Input.flush_buffered_events()


func key_up(code: Key):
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
				verify(cards.OFFERS[2].size() == 3 and cards.OFFERS[3].size() == 3, "each card level offers three cards")
				verify(cards.title_of(Cards.SHARPENED_EDGE) == "Sharpened Edge" and cards.title_of(Cards.PHANTOM_TRAIL) == "Phantom Trail", "the cards keep the legacy names")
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
					first_card_offer = tick
					verify(cards.is_open() and cards.offer_level == 2, "level 2 opens a card pick")
					verify(cards.choices == [Cards.SHARPENED_EDGE, Cards.SWIFT_SOLES, Cards.IRON_SKIN], "level 2 offers the three stat cards")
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
					key(KEY_ENTER)
				15:
					verify(cards.owned == [Cards.IRON_SKIN], "Enter picks the selected Iron Skin card")
					verify(not cards.is_open() and not screen.active and not paused, "the pick closes the screen and resumes the game")
					verify(audio.count_of(&"menu_confirm") == 1, "picking a card plays the confirm sound")
					verify(actor.health.max_health == 120.0 and actor.health.current_health == 120.0, "Iron Skin adds 20 max HP and restores 20 HP")
					verify(hud.health_text == "120 / 120", "the HUD shows the new health")
					verify(cards.has(Cards.IRON_SKIN), "the card is marked as owned")
					verify(levels.level == 2 and not paused, "the run carries on at level 2")
					phase = 2
					t = 0
		2:
			freeze_enemies()
			if cards.is_open():
				verify(levels.xp == 160 and levels.level == 3, "ten kills reach 160 XP and level 3")
				xp_130_checked = true
				xp_145_checked = true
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
				if tick > 2000:
					verify(false, "the run reaches level 3 in time")
					quit(1)
		3:
			t += 1
			freeze_enemies()
			match t:
				1:
					verify(cards.is_open() and cards.offer_level == 3, "level 3 opens the spell card pick")
					verify(cards.choices == [Cards.PHANTOM_TRAIL, Cards.DOUBLE_BLINK, Cards.SOUL_SIPHON], "level 3 offers the three Shadow Step cards")
					verify(screen.active and paused and not game.paused, "the level 3 pick pauses the tree")
					verify(levels.is_max() and magic.is_unlocked(Magic.CLONE), "level 3 still unlocks Shadow Clone")
					verify(is_equal_approx(magic.max_mana, 160.0), "level 3 still raises the mana pool")
					verify(actor.health.max_health == 120.0, "the level 2 card stays after level 3")
					key(KEY_R)
					key(KEY_ESCAPE)
				2:
					verify(current_scene.get_instance_id() == scene_id, "R does not restart while a card pick is open")
					verify(screen.active and paused and not game.paused, "R and Esc keep the card pick open")
				10:
					key(KEY_RIGHT)
				11:
					verify(screen.selected == 1, "Right moves to the second spell card")
					key(KEY_RIGHT)
				12:
					verify(screen.selected == 2, "Right moves to the third spell card")
					key(KEY_ENTER)
				13:
					verify(cards.owned == [Cards.IRON_SKIN, Cards.SOUL_SIPHON], "Enter picks Soul Siphon")
					verify(not cards.is_open() and not screen.active and not paused, "the level 3 pick resumes the game")
					verify(magic.mod_siphon and not magic.mod_trail and not magic.mod_double_blink, "Soul Siphon turns on its Shadow Step heal")
					phase = 4
					t = 0
		4:
			t += 1
			freeze_enemies()
			match t:
				1:
					# Soul Siphon: a Shadow Step on a live bruiser heals 8 HP.
					for enemy in stage.enemies:
						if is_instance_valid(enemy) and enemy.alive:
							step_enemy = enemy
					if step_enemy == null:
						t = 0
						return false
					actor.global_position = Vector3(step_enemy.global_position.x - 2.0, 0.0, step_enemy.global_position.z)
					actor.direction = Vector3.RIGHT
					actor.velocity = Vector3.ZERO
					actor.health.set_health(50.0)
					magic.mana = 100.0
					magic.step_cooldown = 0.0
					magic.step_charges = 1
					key_down(KEY_E)
				2:
					key_up(KEY_E)
				4:
					verify(is_equal_approx(step_enemy.health.current_health, 170.0), "Shadow Step still strikes the bruiser for 30")
					verify(actor.health.current_health == 58.0, "Soul Siphon heals 8 HP on Shadow Step")
					verify(actor.health.max_health == 120.0, "the heal does not raise max HP")
					verify(magic.step_charges == 0 and magic.step_cooldown > 3.0, "Shadow Step takes its charge and starts the cooldown")
					stage.stop()
				5:
					verify(not cards.is_open() and cards.owned.is_empty(), "a stop clears the owned cards")
					verify(not magic.mod_siphon and not magic.mod_trail and not magic.mod_double_blink, "a stop turns off the spell cards")
					verify(magic.step_charges == 1, "a stop restores the single Shadow Step charge")
					verify(is_equal_approx(magic.mana, 120.0) and is_equal_approx(magic.max_mana, 120.0), "a stop restores the 120 mana pool")
					verify(actor.health.max_health == 100.0 and actor.health.current_health <= 100.0, "a stop restores the base health")
					verify(not paused and not screen.active, "a stop leaves the game unpaused")
					reload(5)
		5:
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
				verify(cards.offer_for(3), "Phantom Trail can be offered at level 3")
				verify(cards.pick(0), "the suite picks Phantom Trail")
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
				cast_tick = tick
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
				verify(cards.offer_for(3) and cards.pick(1), "the suite picks Double Blink")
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
				verify(cards.offer_for(2) and cards.pick(0), "the suite picks Sharpened Edge")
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
				verify(cards.offer_for(2) and cards.choices == [Cards.SWIFT_SOLES, Cards.IRON_SKIN], "owned cards leave the pool")
				verify(cards.pick(0), "the suite picks Swift Soles")
				verify(absf(actor.speed_mult - 1.12) < 0.0001, "Swift Soles raises movement speed by 12%")
				verify(cards.offer_for(2) and cards.choices == [Cards.IRON_SKIN], "only the unowned stat card remains")
				verify(cards.pick(0), "the suite picks Iron Skin")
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
				preload("res://tests/finish_run.gd").finish(self, bool(missed))
	return false
