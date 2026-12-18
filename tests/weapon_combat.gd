extends SceneTree

# Checks the active-slot weapon in the real scene: rolled stats, buffs and
# traits reach Attack (damage, cooldowns, reach, BLADES, card stacking), Magic
# (light-hit mana, Shadow Step damage, clone cooldown and its floor) and
# health (Void Reapers trait, Vital, Iron Skin card, IRON SKIN upgrade), and
# that the active slot from the saved climb picks the weapon.

var tick := 0
var missed := 0
var actor
var stage: Stage
var attack: Attack
var magic: Magic
var health: Health
var upgrades: Upgrades
var levels: Levels
var cards: Cards
var frozen := {}
var far_target: StaticBody3D
var near_target: StaticBody3D
var far_health: Health
var near_health: Health
var target_enemy: Enemy
var enemy_hp_before := 0.0


func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	change_scene_to_file("res://city_breach.tscn")


func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1


func near(a: float, b: float, tol: float = 0.001) -> bool:
	return absf(a - b) <= tol


func make_weapon(id: StringName, rolls: Dictionary = {}, buffs: Dictionary = {}) -> Dictionary:
	var roll := {}
	for key in Weapons.ROLL_KEYS:
		roll[key] = float(rolls.get(key, 0.0))
	var out_buffs := {}
	for key in buffs.keys():
		out_buffs[StringName(key)] = float(buffs[key])
	return {
		"archetype": id,
		"roll": roll,
		"buffs": out_buffs,
		"source": "drop",
		"origin_zone": int(Weapons.archetype(id).get("zone", 0)),
	}


func make_target(at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 0.6
	shape.shape = sphere
	shape.position = Vector3(0, 1.0, 0)
	body.add_child(shape)
	var body_health := Health.new()
	body_health.name = "Health"
	body_health.invulnerability_time = 0.0
	body.add_child(body_health)
	current_scene.add_child(body)
	body.global_position = at
	return body


func freeze_enemies():
	for enemy in stage.enemies:
		if not frozen.has(enemy):
			frozen[enemy] = true
			enemy.set_physics_process(false)


func setup():
	actor = current_scene.get_node("Dabik")
	stage = current_scene.get_node("Stage") as Stage
	attack = actor.get_node("Attack") as Attack
	magic = actor.get_node("Magic") as Magic
	health = actor.get_node("Health") as Health
	upgrades = stage.get_node("Upgrades") as Upgrades
	levels = stage.get_node("Levels") as Levels
	cards = stage.get_node("Cards") as Cards


func _physics_process(_delta):
	if not current_scene:
		return false
	tick += 1
	match tick:
		1:
			setup()
			current_scene.get_node("HUD/Title").begin()
			stage.max_deaths = 999
			stage.spawn_gap = 0.05
			stage.wave_gap = 0.1
		4:
			freeze_enemies()
			verify(attack is Attack and magic is Magic and health is Health and upgrades is Upgrades, "the scene has the combat nodes")
			verify(attack.weapon_item()["archetype"] == Weapons.STARTER, "the run starts on the starter weapon")
			verify(attack.light_damage == 12.0 and attack.heavy_damage == 26.0, "starter light and heavy damage")
			verify(near(attack.light_cooldown, 0.32) and near(attack.heavy_cooldown, 0.85), "starter cooldowns")
			verify(near(attack.light_reach, 1.9) and near(attack.heavy_reach, 2.4), "starter reach")
			verify(magic.weapon_item()["archetype"] == Weapons.STARTER and near(magic.light_hit_mana, 5.0) and near(magic.step_damage, 30.0), "starter light-hit mana and Shadow Step damage")
			verify(health.max_health == 100.0 and health.current_health == 100.0 and upgrades.weapon_hp_delta == 0.0, "starter maximum health")
			# Watchman's Hammer: tier 1 trait gives heavy reach x1.1. Rolled
			# stats and buffs cover damage, cooldowns, reach and BLADES order.
			var hammer := make_weapon(Weapons.WATCHMANS_HAMMER,
				{"light": 4.0, "heavy": -4.0, "light_cd": -5.0, "heavy_cd": 10.0},
				{Weapons.KEEN: 8.0, Weapons.WEIGHTED: 6.0, Weapons.QUICK: -5.0, Weapons.DRIVEN: -6.0, Weapons.LONG_REACH: 10.0})
			stage.apply_weapon(hammer)
			verify(attack.weapon_item()["archetype"] == Weapons.WATCHMANS_HAMMER, "the hammer becomes the active weapon")
			verify(near(attack.light_damage, 10.0 * 1.04 * 1.08) and near(attack.heavy_damage, 30.0 * 0.96 * 1.06), "roll and Keen and Weighted set the light and heavy damage")
			verify(near(attack.light_cooldown, 0.32 * 0.95 * 0.95) and near(attack.heavy_cooldown, 0.95 * 1.10 * 0.94), "roll and Quick and Driven set the cooldowns")
			verify(near(attack.light_reach, 1.9 * 1.10) and near(attack.heavy_reach, 2.4 * 1.1 * 1.10), "heavy reach trait and Long Reach stack")
			verify(health.max_health == 100.0 and near(magic.light_hit_mana, 5.0) and near(magic.step_damage, 30.0), "a hammer without health or spell buffs leaves them unchanged")
			stage.essence.add(20)
			verify(upgrades.buy(&"blades"), "BLADES can be bought with the hammer equipped")
			verify(near(attack.light_damage, 10.0 * 1.04 * 1.08 + 4.0) and near(attack.heavy_damage, 30.0 * 0.96 * 1.06 + 8.0), "BLADES flat damage is added after the roll and buffs")
			attack.damage_mult = Cards.SHARPENED_GAIN
			far_target = make_target(actor.global_position + Vector3(4.2, 0, 0))
			far_health = far_target.get_node("Health") as Health
		6:
			freeze_enemies()
			attack.clear_cooldown()
			verify(attack.heavy(), "heavy swing starts with the hammer")
			verify(near(far_health.current_health, 100.0 - (30.0 * 0.96 * 1.06 + 8.0) * Cards.SHARPENED_GAIN, 0.01), "heavy hit uses weapon, BLADES then Sharpened Edge and lands at the trait-extended reach")
			verify(near(attack.cooldown_left, 0.95 * 1.10 * 0.94), "the heavy cooldown uses the weapon roll and Driven")
			far_target.queue_free()
		8:
			freeze_enemies()
			near_target = make_target(actor.global_position + Vector3(1.6, 0, 0))
			near_health = near_target.get_node("Health") as Health
		10:
			freeze_enemies()
			attack.clear_cooldown()
			verify(attack.light(), "light swing starts with the hammer")
			verify(near(near_health.current_health, 100.0 - (10.0 * 1.04 * 1.08 + 4.0) * Cards.SHARPENED_GAIN, 0.01), "light hit uses weapon, BLADES then Sharpened Edge")
			verify(near(attack.cooldown_left, 0.32 * 0.95 * 0.95), "the light cooldown uses the weapon roll and Quick")
			near_target.queue_free()
		12:
			freeze_enemies()
			# Alley Knives: 8 mana per light hit plus Siphoning 4, plus
			# Umbral 7 on Shadow Step and Veiled -0.6 s on the clone.
			var knives := make_weapon(Weapons.ALLEY_KNIVES, {}, {Weapons.SIPHONING: 4.0, Weapons.UMBRAL: 7.0, Weapons.VEILED: -0.6})
			stage.apply_weapon(knives)
			attack.damage_mult = 1.0
			verify(attack.weapon_item()["archetype"] == Weapons.ALLEY_KNIVES and near(attack.light_damage, 11.0 + 4.0) and near(attack.heavy_damage, 25.0 + 8.0), "switching the weapon restacks it with the current BLADES level")
			verify(near(magic.light_hit_mana, 12.0) and near(magic.step_damage, 37.0), "Siphoning adds light-hit mana and Umbral adds Shadow Step damage")
			verify(health.max_health == 100.0, "Alley Knives has no maximum health change")
			var live: Array = stage.live_targets()
			verify(not live.is_empty(), "a live enemy exists for Shadow Step")
			if live.is_empty():
				return false
			target_enemy = live[0] as Enemy
			target_enemy.health.reset()
			enemy_hp_before = target_enemy.health.current_health
			actor.global_position = Vector3(target_enemy.global_position.x - 3.0, 0.0, target_enemy.global_position.z)
			actor.direction = Vector3.RIGHT
			actor.velocity = Vector3.ZERO
		14:
			freeze_enemies()
			magic.mana = 100.0
			magic.step_cooldown = 0.0
			magic.step_charges = 1
			verify(magic.cast(Magic.STEP), "Shadow Step casts with the weapon equipped")
			verify(near(target_enemy.health.current_health, enemy_hp_before - 37.0, 0.01), "Shadow Step deals 30 plus Umbral 7")
			verify(magic.mana > 84.8 and magic.mana < 85.4, "Shadow Step still costs 15 mana")
			# Reset to the start area for the light-hit mana check.
			actor.global_position = Vector3(0, 0, 0)
			actor.direction = Vector3.RIGHT
			actor.velocity = Vector3.ZERO
			near_target = make_target(Vector3(1.5, 0, 0))
			near_health = near_target.get_node("Health") as Health
		16:
			freeze_enemies()
			magic.mana = 40.0
			attack.clear_cooldown()
			verify(attack.light(), "a light swing lands with the knives")
			verify(near(near_health.current_health, 100.0 - 15.0, 0.01), "the knives deal 11 plus 4 BLADES on a light hit")
			verify(magic.mana > 51.95 and magic.mana < 52.4, "a light hit restores 8 plus Siphoning 4 mana")
			near_target.queue_free()
			# Clone cooldown starts from the card value and adds Veiled, floor 1 s.
			levels.level = 3
			levels.xp = 160
			magic.mod_clone_fast = false
			magic.clone_cooldown = 0.0
			magic.mana = 100.0
			verify(magic.cast(Magic.CLONE), "Shadow Clone casts with Veiled on the weapon")
			verify(near(magic.clone_cooldown, 9.0 - 0.6), "Veiled cuts the 9 s clone cooldown to 8.4 s")
			magic.end_clone()
			magic.mod_clone_fast = true
			magic.clone_fast_cooldown = 5.0
			magic.clone_cooldown = 0.0
			magic.mana = 100.0
			verify(magic.cast(Magic.CLONE), "Shadow Clone casts with Veiled Shade and Veiled")
			verify(near(magic.clone_cooldown, 5.0 - 0.6), "Veiled stacks on the 5 s Veiled Shade cooldown")
			magic.end_clone()
			var floor_item := make_weapon(Weapons.ALLEY_KNIVES, {}, {Weapons.SIPHONING: 4.0, Weapons.UMBRAL: 7.0, Weapons.VEILED: -20.0})
			stage.apply_weapon(floor_item)
			magic.clone_cooldown = 0.0
			magic.mana = 100.0
			verify(magic.cast(Magic.CLONE), "Shadow Clone casts with a huge Veiled value")
			verify(near(magic.clone_cooldown, Weapons.MIN_CLONE_COOLDOWN), "clone cooldown cannot drop below 1 s")
			magic.end_clone()
		18:
			freeze_enemies()
			stage.stop()
			verify(near(magic.light_hit_mana, 12.0) and near(magic.step_damage, 37.0), "a stop keeps the weapon-derived spell stats")
			verify(near(attack.light_damage, 11.0) and near(attack.heavy_damage, 25.0) and near(attack.damage_mult, 1.0), "a stop keeps the weapon and clears BLADES and card damage")
			verify(health.max_health == 100.0 and upgrades.weapon_hp_delta == 0.0, "Alley Knives leaves base health after the stop")
			# Void Reapers trait: -15 max HP. Vital adds 10 to 25.
			var void_only := make_weapon(Weapons.VOID_REAPERS)
			stage.apply_weapon(void_only)
			verify(health.max_health == 85.0 and health.current_health == 85.0, "Void Reapers cuts max HP to 85")
			verify(upgrades.weapon_hp_delta == -15.0, "the -15 health trait is tracked")
			var void_vital := make_weapon(Weapons.VOID_REAPERS, {}, {Weapons.VITAL: 25.0})
			stage.apply_weapon(void_vital)
			verify(health.max_health == 110.0 and health.current_health == 110.0, "Vital 25 stacks with the -15 trait for 110 max HP")
			verify(upgrades.weapon_hp_delta == 10.0, "the weapon health delta is trait plus Vital")
			verify(near(magic.light_hit_mana, 5.0) and near(magic.step_damage, 30.0), "Void Reapers has no spell buffs")
			# Start a new run with the weapon still equipped.
			stage.start()
		20:
			freeze_enemies()
			verify(stage.state == Stage.RUNNING and health.max_health == 110.0 and health.current_health == 110.0, "a new run keeps the equipped weapon health")
			stage.essence.add(20)
			verify(upgrades.buy(&"iron"), "IRON SKIN can be bought with the weapon equipped")
			verify(health.max_health == 135.0 and health.current_health == 135.0, "IRON SKIN adds 25 on top of trait and Vital")
			upgrades.add_max_health_bonus(Cards.IRON_GAIN)
			verify(health.max_health == 155.0 and health.current_health == 155.0, "Iron Skin card health stacks on top of weapon and IRON SKIN")
			verify(upgrades.weapon_hp_delta == 10.0, "the weapon health delta survives cards and upgrades")
			# The active slot of the saved climb selects the weapon.
			var prog := Progression.new()
			var shadow := make_weapon(Weapons.SHADOW_KUNAI, {}, {Weapons.SIPHONING: 4.0, Weapons.VITAL: 20.0})
			verify(prog.add_weapon(shadow) and prog.slot2 == Weapons.SHADOW_KUNAI, "a new weapon fills slot 2")
			verify(prog.set_active(2), "slot 2 becomes active")
			SaveData.progression = prog
			stage.apply_active_weapon()
			verify(attack.weapon_item()["archetype"] == Weapons.SHADOW_KUNAI, "the active slot weapon reaches Attack")
			verify(near(attack.light_damage, 13.0) and near(attack.heavy_damage, 24.0), "Shadow Kunai damage comes from its weapon row")
			verify(near(magic.light_hit_mana, 9.0) and near(magic.step_damage, 30.0), "Siphoning 4 on Shadow Kunai raises light-hit mana to 9")
			verify(health.max_health == 165.0 and health.current_health == 165.0, "Vital 20 stacks with Iron Skin card and IRON SKIN on health")
			verify(prog.set_active(1), "slot 1 becomes active again")
			stage.apply_active_weapon()
			verify(attack.weapon_item()["archetype"] == Weapons.STARTER, "switching the active slot back to slot 1 restores the starter")
			verify(near(attack.light_damage, 12.0) and near(attack.heavy_damage, 26.0), "starter damage returns")
			verify(near(magic.light_hit_mana, 5.0) and near(magic.step_damage, 30.0), "starter spell stats return")
			verify(health.max_health == 145.0 and health.current_health == 145.0, "starter health drops the Vital bonus but keeps Iron Skin and IRON SKIN")
			stage.apply_weapon({"archetype": &"bogus"})
			verify(attack.weapon_item()["archetype"] == Weapons.STARTER and health.max_health == 145.0, "an unknown weapon falls back to the starter")
			stage.stop()
			verify(health.max_health == 100.0 and health.current_health <= 100.0, "a stop resets health to the starter base")
			verify(near(attack.light_damage, 12.0) and near(attack.heavy_damage, 26.0), "a stop resets attack damage to the starter")
			verify(near(magic.light_hit_mana, 5.0) and near(magic.step_damage, 30.0), "a stop resets spell stats to the starter")
			verify(upgrades.level_of(&"blades") == 0 and upgrades.level_of(&"iron") == 0 and upgrades.bonus_health == 0.0 and upgrades.weapon_hp_delta == 0.0, "a stop clears upgrades, card health and weapon health")
			quit(1 if missed else 0)
	return false
