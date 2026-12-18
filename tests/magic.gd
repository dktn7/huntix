extends SceneTree

# Checks Dabik's shadow magic and hunter levels in the real scene: mana regen
# and the light-hit mana gain, Shadow Step (tap E) teleport, strike and cost,
# refusals for cooldown, short mana and no target, XP per kill, the level 2 and
# level 3 thresholds, Shadow Clone staying locked until level 3, the hold-E
# clone cast, enemy taunt, clone expiry, the stop reset and a fresh reload.

var tick := 0
var phase := 0
var t := 0
var missed := 0
var first_id := 0
var stage: Stage
var actor
var hud
var magic: Magic
var levels: Levels
var casts: Array = []
var frozen := {}
var bruiser: Enemy
var saved_decoy: Decoy
var cast_tick := 0
var hold_t := 0
var holding := false
var freed_wait := 0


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
	magic = actor.get_node("Magic") as Magic
	levels = stage.get_node("Levels") as Levels
	casts.clear()
	frozen.clear()
	saved_decoy = null
	hold_t = 0
	holding = false
	bruiser = null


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


func tap_key(code: Key):
	key_down(code)
	key_up(code)


func on_cast(id: StringName):
	casts.append(id)
	cast_tick = tick
	if id == Magic.CLONE:
		saved_decoy = magic.decoy


func action_has_key(action: StringName, code: Key) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey and (event.physical_keycode == code or event.keycode == code):
			return true
	return false


func action_has_button(action: StringName, button: int) -> bool:
	for event in InputMap.action_get_events(action):
		if event is InputEventJoypadButton and event.button_index == button:
			return true
	return false


func async_freeze():
	for enemy in stage.enemies:
		enemy.set_physics_process(false)
		frozen[enemy] = true


func freeze_enemies():
	for enemy in stage.enemies:
		if not frozen.has(enemy):
			frozen[enemy] = true
			enemy.set_physics_process(false)


func kill_one() -> bool:
	freeze_enemies()
	for enemy in stage.enemies.duplicate():
		if is_instance_valid(enemy) and enemy.alive:
			enemy.health.damage(999.0, actor)
			return true
	return false


func _physics_process(_delta):
	if not current_scene:
		return false
	tick += 1
	match phase:
		0:
			if tick == 1:
				first_id = current_scene.get_instance_id()
				setup()
				magic.spell_cast.connect(on_cast)
				current_scene.get_node("HUD/Title").begin()
				stage.max_deaths = 999
				stage.spawn_gap = 0.05
				stage.walk_between_waves = false  # Isolate the timed arena fixture.
				stage.wave_gap = 0.1
			elif tick == 4:
				verify(magic is Magic and levels is Levels, "the scene has the Magic and Levels nodes")
				verify(stage.magic == magic and stage.levels == levels, "stage finds the Magic and Levels nodes")
				verify(is_equal_approx(magic.mana, 120.0) and is_equal_approx(magic.max_mana, 120.0), "mana starts at 120 of 120")
				verify(magic.step_cooldown == 0.0 and magic.clone_cooldown == 0.0 and magic.decoy == null, "both spells start ready with no clone")
				verify(levels.level == 1 and levels.xp == 0, "level starts at 1 with zero XP")
				verify(levels.next_threshold() == 60 and levels.progress() == 0.0, "level 2 needs 60 XP")
				verify(hud.mana_text == "MANA 120 / 120", "hud shows the mana")
				verify(hud.mana_ratio == 1.0, "hud mana bar starts full")
				verify(hud.level_text == "LEVEL 1   XP 0 / 60", "hud shows the level and XP")
				verify(hud.xp_ratio == 0.0, "hud XP bar starts empty")
				verify(hud.spell_lines.size() == 2 and hud.spell_lines[0] == "E  SHADOW STEP", "hud lists Shadow Step")
				verify(hud.spell_lines.size() == 2 and hud.spell_lines[1] == "HOLD E  SHADOW CLONE  LV 3", "hud shows Shadow Clone locked until level 3")
				verify(hud.level_flash_time == 0.0, "no level-up flash at the start")
				verify(InputMap.has_action("spell") and action_has_key(&"spell", KEY_E) and action_has_button(&"spell", JOY_BUTTON_RIGHT_SHOULDER), "the spell action is E and RB")
				verify(magic.is_unlocked(Magic.STEP) and not magic.is_unlocked(Magic.CLONE), "only Shadow Step is unlocked at level 1")
				verify(magic.can_cast(Magic.STEP) and not magic.can_cast(Magic.CLONE), "only Shadow Step can cast at level 1")
				verify(magic.cost_of(Magic.STEP) == 15.0 and magic.cost_of(Magic.CLONE) == 40.0, "spell costs are 15 and 40 mana")
				phase = 1
				t = 0
		1:
			t += 1
			match t:
				1:
					verify(stage.enemies.size() >= 1, "wave 1 has an enemy")
					if stage.enemies.is_empty():
						return false
					freeze_enemies()
					var enemy: Enemy = stage.enemies[0]
					actor.global_position = Vector3(enemy.global_position.x - 3.0, 0.0, enemy.global_position.z)
					actor.direction = Vector3.RIGHT
					actor.velocity = Vector3.ZERO
				2:
					key_down(KEY_E)
				3:
					key_up(KEY_E)
				5:
					if stage.enemies.is_empty():
						return false
					var enemy: Enemy = stage.enemies[0]
					verify(is_equal_approx(enemy.health.current_health, 50.0), "Shadow Step strikes the nearest enemy for 30")
					verify(actor.global_position.x > enemy.global_position.x and absf(actor.global_position.x - enemy.global_position.x - Magic.STEP_BEHIND) < 0.06, "Shadow Step lands behind the target")
					verify(absf(actor.global_position.z - enemy.global_position.z) < 0.06, "Shadow Step keeps the target lane")
					verify(actor.direction.x < -0.9, "Dabik turns back toward the target")
					verify(absf(magic.mana - 105.0) < 1.0, "Shadow Step costs 15 mana")
					verify(magic.step_cooldown > 3.0, "Shadow Step starts its 3.5 s cooldown")
					verify(casts.size() == 1 and casts[0] == Magic.STEP, "the cast signal fires for Shadow Step")
					verify(not magic.cast(Magic.STEP), "Shadow Step refuses a second cast on cooldown")
					verify(is_equal_approx(enemy.health.current_health, 50.0) and absf(magic.mana - 105.0) < 1.5, "the refused cast changes nothing")
					phase = 2
					t = 0
		2:
			t += 1
			match t:
				1:
					# Regen: 8 mana per second. The step cooldown ticks down too.
					actor.global_position = Vector3(0.0, 0.0, 0.0)
				2:
					magic.mana = 80.0
				39:
					verify(magic.mana > 84.5 and magic.mana < 85.5, "mana regenerates 8 per second")
					verify(magic.step_cooldown > 2.6 and magic.step_cooldown < 3.0, "the step cooldown counts down")
				40:
					# Light hit adds 5 mana; heavy does not.
					freeze_enemies()
					if stage.enemies.is_empty():
						return false
					var enemy: Enemy = stage.enemies[0]
					actor.global_position = Vector3(enemy.global_position.x + 1.5, 0.0, enemy.global_position.z)
					actor.direction = Vector3.LEFT
					actor.velocity = Vector3.ZERO
					magic.mana = 40.0
					actor.attack.clear_cooldown()
					actor.attack.light()
				42:
					var enemy: Enemy = stage.enemies[0]
					verify(is_equal_approx(enemy.health.current_health, 38.0), "the light hit lands")
					verify(magic.mana > 44.5 and magic.mana < 46.0, "a light hit restores 5 mana")
					magic.mana = 40.0
					actor.attack.clear_cooldown()
					actor.attack.heavy()
				44:
					var enemy: Enemy = stage.enemies[0]
					verify(is_equal_approx(enemy.health.current_health, 12.0), "the heavy hit lands")
					verify(magic.mana < 40.5 and magic.mana >= 40.0, "a heavy hit restores no mana")
					# A wallet short of 15 refuses Shadow Step.
					magic.mana = 5.0
					magic.step_cooldown = 0.0
					key_down(KEY_E)
				45:
					key_up(KEY_E)
				47:
					var enemy: Enemy = stage.enemies[0]
					verify(magic.mana < 5.5 and magic.step_cooldown == 0.0, "Shadow Step refuses a short mana pool")
					verify(is_equal_approx(enemy.health.current_health, 12.0), "the refused step deals no damage")
					# No enemy within 6 m refuses Shadow Step and keeps the mana.
					for other in stage.enemies:
						other.global_position = Vector3(-15.0, 0.2, 4.0)
					async_freeze()
					actor.global_position = Vector3(15.4, 0.0, -4.0)
					magic.mana = 100.0
					magic.step_cooldown = 0.0
					key_down(KEY_E)
				48:
					key_up(KEY_E)
				50:
					verify(magic.mana > 99.0, "Shadow Step with no target keeps the mana")
					verify(magic.step_cooldown == 0.0, "Shadow Step with no target starts no cooldown")
					phase = 3
					t = 0
		3:
			t += 1
			if holding:
				hold_t += 1
				freeze_enemies()
				if hold_t == 25:
					key_up(KEY_E)
				elif hold_t >= 28:
					verify(magic.decoy == null and magic.clone_cooldown == 0.0, "holding E at level 2 casts nothing")
					verify(is_equal_approx(magic.mana, 140.0), "the refused clone keeps the mana")
					verify(magic.clone_cooldown == 0.0, "the refused clone starts no cooldown")
					holding = false
					phase = 4
					t = 0
			elif t == 1:
				verify(kill_one(), "the weakened enemy is killed")
				verify(levels.xp == 15 and levels.level == 1, "a grunt pays 15 XP")
				verify(hud.level_text == "LEVEL 1   XP 15 / 60", "hud shows the new XP")
				verify(absf(hud.xp_ratio - 0.25) < 0.01, "hud XP bar follows the XP")
			elif levels.level < 2:
				kill_one()
				if levels.level == 2:
					verify(levels.xp == 60, "four grunts reach 60 XP")
					verify(levels.level == 2 and levels.next_threshold() == 160, "60 XP reaches level 2 with 160 XP for level 3")
					verify(is_equal_approx(magic.max_mana, 140.0) and is_equal_approx(magic.mana, 140.0), "level 2 raises maximum mana to 140 and refills it")
					verify(hud.level_text == "LEVEL 2   XP 60 / 160", "hud shows level 2")
					verify(hud.mana_text == "MANA 140 / 140", "hud shows the larger mana pool")
					verify(hud.level_flash_time == 0.0 and hud.level_flash_title == "LEVEL 2", "the level 2 card pick replaces the flash")
					verify(hud.level_flash_sub == "+20 MAX MANA", "the level 2 flash names the mana gain")
					var cards := stage.get_node("Cards") as Cards
					verify(cards.is_open() and cards.offer_level == 2, "level 2 opens the card pick")
					# Take a card that changes neither mana, damage nor clone timing.
					var neutral := [Cards.SWIFT_SOLES, Cards.IRON_SKIN, Cards.PHANTOM_TRAIL, Cards.DOUBLE_BLINK, Cards.SOUL_SIPHON]
					var pick_index := -1
					for attempt in 64:
						for i in cards.choices.size():
							if neutral.has(cards.choices[i]):
								pick_index = i
								break
						if pick_index >= 0:
							break
						cards.offer_for(2)
					verify(pick_index >= 0 and cards.pick(pick_index), "the magic suite takes a neutral level 2 card")
					verify(not cards.is_open() and not paused, "picking the card closes the pick and resumes")
					verify(not magic.is_unlocked(Magic.CLONE) and not magic.can_cast(Magic.CLONE), "Shadow Clone stays locked at level 2")
					verify(not magic.cast(Magic.CLONE) and magic.decoy == null, "Shadow Clone refuses to cast at level 2")
					key_down(KEY_E)
					holding = true
					hold_t = 0
		4:
			t += 1
			freeze_enemies()
			if levels.level < 3:
				kill_one()
				if levels.level == 3:
					verify(levels.xp == 160 and stage.kills == 10, "ten kills reach 160 XP")
					verify(not levels.is_max() and levels.next_threshold() == 205 and levels.progress() == 0.0, "level 3 is followed by level 4 at 205 XP")
					verify(is_equal_approx(magic.max_mana, 160.0) and is_equal_approx(magic.mana, 160.0), "level 3 raises maximum mana to 160 and refills it")
					verify(hud.level_text == "LEVEL 3   XP 160 / 205" and absf(hud.xp_ratio) < 0.001, "hud shows level 3 and the next threshold")
					verify(hud.mana_text == "MANA 160 / 160", "hud shows the 160 mana pool")
					verify(hud.level_flash_title == "LEVEL 3" and hud.level_flash_sub == "SHADOW CLONE UNLOCKED", "the level 3 flash names Shadow Clone")
					var cards := stage.get_node("Cards") as Cards
					verify(cards.is_open() and cards.offer_level == 3, "level 3 opens the spell card pick")
					var neutral := [Cards.SHARPENED_EDGE, Cards.SWIFT_SOLES, Cards.IRON_SKIN, Cards.PHANTOM_TRAIL, Cards.DOUBLE_BLINK, Cards.SOUL_SIPHON]
					var pick_index := -1
					for attempt in 64:
						for i in cards.choices.size():
							if neutral.has(cards.choices[i]):
								pick_index = i
								break
						if pick_index >= 0:
							break
						cards.offer_for(3)
					verify(pick_index >= 0 and cards.pick(pick_index), "the magic suite takes a neutral level 3 card")
					verify(not cards.is_open() and not paused, "picking the spell card resumes the stage")
					verify(magic.is_unlocked(Magic.CLONE) and magic.can_cast(Magic.CLONE), "level 3 unlocks Shadow Clone")
					verify(hud.spell_lines.size() == 2 and hud.spell_lines[1] == "HOLD E  SHADOW CLONE", "hud drops the lock from Shadow Clone")
					phase = 5
					t = 0
		5:
			t += 1
			freeze_enemies()
			if holding:
				hold_t += 1
				if hold_t == 25:
					key_up(KEY_E)
				elif hold_t >= 28:
					verify_clone_cast()
					holding = false
					phase = 6
					t = 0
			elif stage.enemies.size() > 0:
				bruiser = stage.enemies[0]
				actor.global_position = Vector3(bruiser.global_position.x - 2.5, 0.0, bruiser.global_position.z)
				actor.direction = Vector3.RIGHT
				actor.velocity = Vector3.ZERO
				key_down(KEY_E)
				holding = true
				hold_t = 0
			elif t > 120:
				verify(false, "a bruiser spawns for the clone check")
				phase = 7
				t = 0
		6:
			t += 1
			freeze_enemies()
			if magic.decoy == null:
				if freed_wait == 0:
					verify(t > 170 and t < 215, "Shadow Clone lasts about three seconds")
					verify(saved_decoy != null and is_instance_valid(saved_decoy) and not saved_decoy.alive, "the dismissed clone stops being a target")
					verify(magic.taunt_position() == null, "no taunt point remains")
					verify(is_instance_valid(bruiser) and bruiser.target == actor, "the taunted enemy targets Dabik again")
					freed_wait = 1
				else:
					freed_wait += 1
					if freed_wait >= 20:
						verify(not is_instance_valid(saved_decoy), "the clone body is freed after it fades")
						verify(magic.clone_cooldown < 7.0, "the clone cooldown keeps counting down")
						freed_wait = 0
						phase = 7
						t = 0
			elif t > 230:
				verify(false, "Shadow Clone ends on time")
				phase = 7
				t = 0
		7:
			t += 1
			if t == 1:
				stage.stop()
				verify(stage.state == Stage.IDLE, "the stage stops for the reset")
				verify(levels.level == 1 and levels.xp == 0, "a stop resets the level and XP")
				verify(is_equal_approx(magic.mana, 120.0) and is_equal_approx(magic.max_mana, 120.0), "a stop restores the 120 mana pool")
				verify(magic.step_cooldown == 0.0 and magic.clone_cooldown == 0.0 and magic.decoy == null, "a stop clears cooldowns and the clone")
				verify(hud.level_text == "LEVEL 1   XP 0 / 60" and hud.mana_text == "MANA 120 / 120", "hud resets with the stop")
				verify(hud.spell_lines.size() == 2 and hud.spell_lines[1] == "HOLD E  SHADOW CLONE  LV 3", "hud locks Shadow Clone again")
				verify(not magic.can_cast(Magic.STEP) and not magic.cast(Magic.STEP), "a stopped stage refuses a cast")
			elif t == 3:
				phase = 8
				t = 0
				change_scene_to_file("res://city_breach.tscn")
		8:
			if current_scene.get_instance_id() == first_id:
				return false
			t += 1
			if t == 1:
				setup()
			elif t == 4:
				verify(levels.level == 1 and levels.xp == 0, "a loaded scene starts at level 1")
				verify(is_equal_approx(magic.mana, 120.0) and is_equal_approx(magic.max_mana, 120.0), "a loaded scene starts with 120 mana")
				verify(magic.decoy == null and casts.is_empty(), "a loaded scene starts with no clone and no casts")
				verify(hud.level_text == "LEVEL 1   XP 0 / 60" and hud.mana_text == "MANA 120 / 120", "the hud starts fresh")
				verify(hud.spell_lines.size() == 2 and hud.spell_lines[1] == "HOLD E  SHADOW CLONE  LV 3", "the hud relocks Shadow Clone")
				preload("res://tests/finish_run.gd").finish(self,missed > 0)
	return false


func verify_clone_cast():
	verify(saved_decoy != null and saved_decoy is Decoy and saved_decoy.alive, "holding E casts Shadow Clone")
	verify(magic.decoy == saved_decoy, "the clone is the live decoy")
	if saved_decoy:
		verify(absf(saved_decoy.global_position.x - (actor.global_position.x + 1.2)) < 0.06, "the clone appears in front of Dabik")
	verify(magic.mana > 119.5 and magic.mana < 121.5, "Shadow Clone costs 40 mana")
	verify(magic.clone_cooldown > 8.5, "Shadow Clone starts its 9 s cooldown")
	verify(magic.clone_left > 2.8 and magic.clone_left <= 3.0, "the clone starts with a 3 s timer")
	verify(casts.size() == 2 and casts[1] == Magic.CLONE, "the cast signal fires for Shadow Clone")
	verify(magic.taunt_position() == saved_decoy.global_position, "the clone exposes a taunt point")
	verify(is_instance_valid(bruiser) and bruiser.target == saved_decoy, "the enemy is taunted to the clone")
	verify(not magic.cast(Magic.CLONE), "Shadow Clone refuses a second cast on cooldown")
