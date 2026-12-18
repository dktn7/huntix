extends SceneTree

# Checks the weapon data model, rolls, buffs, effective stats, serialization,
# drop tier pick and the two weapon slots with the starting weapon rule.
# Data-only suite: it needs no scene.

var missed := 0


func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	test_archetypes()
	test_rolls()
	test_buff_floors()
	test_effective()
	test_serialize()
	test_slots()
	test_tier_pick()
	print("WEAPONS DONE: %d failed" % missed)
	quit(1 if missed else 0)


func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1


func near(a: float, b: float, eps: float = 0.0001) -> bool:
	return absf(a - b) <= eps


func item_with(id: StringName, roll := {}, buffs := {}) -> Dictionary:
	var roll_all := {"light": 0.0, "heavy": 0.0, "light_cd": 0.0, "heavy_cd": 0.0}
	for key in roll.keys():
		roll_all[key] = float(roll[key])
	return {
		"archetype": id,
		"roll": roll_all,
		"buffs": buffs.duplicate(),
		"source": "drop",
		"origin_zone": int(Weapons.archetype(id).get("zone", 0)),
	}


func test_archetypes():
	var expected := {
		Weapons.SHADOW_KUNAI: [1, 1, 40, 13.0, 24.0, 0.30, 0.85, 5.0],
		Weapons.WATCHMANS_HAMMER: [1, 1, 40, 10.0, 30.0, 0.32, 0.95, 5.0],
		Weapons.ALLEY_KNIVES: [1, 1, 40, 11.0, 25.0, 0.30, 0.85, 8.0],
		Weapons.CINDER_AXES: [2, 2, 80, 14.0, 28.0, 0.34, 0.95, 5.0],
		Weapons.SMOKE_NEEDLES: [2, 2, 80, 11.0, 22.0, 0.24, 0.85, 5.0],
		Weapons.GLAIVE_OF_EMBERS: [2, 2, 80, 12.0, 29.0, 0.32, 0.90, 5.0],
		Weapons.FROST_TWINS: [3, 3, 140, 11.0, 25.0, 0.32, 0.85, 10.0],
		Weapons.GLACIAL_MAUL: [3, 3, 140, 9.0, 34.0, 0.36, 1.05, 5.0],
		Weapons.RIME_FANGS: [3, 3, 140, 14.0, 23.0, 0.29, 0.85, 5.0],
		Weapons.VOID_REAPERS: [4, 4, 220, 16.0, 30.0, 0.35, 0.95, 5.0],
		Weapons.PHASE_EDGE: [4, 4, 220, 13.0, 28.0, 0.26, 0.90, 5.0],
		Weapons.NIGHTFALL_CLEAVER: [4, 4, 220, 11.0, 38.0, 0.34, 1.10, 5.0],
	}
	verify(Weapons.IDS.size() == 12 and Weapons.ARCHETYPES.size() == 13, "12 archetypes plus the starting weapon")
	verify(Weapons.ids_in_tier(1).size() == 3 and Weapons.ids_in_tier(2).size() == 3 and Weapons.ids_in_tier(3).size() == 3 and Weapons.ids_in_tier(4).size() == 3, "three archetypes in each tier")
	var rows_ok := true
	for id in expected.keys():
		var row: Dictionary = Weapons.archetype(id)
		var want: Array = expected[id]
		if row.is_empty():
			rows_ok = false
			continue
		if int(row["tier"]) != want[0] or int(row["zone"]) != want[1] or int(row["price"]) != want[2]:
			rows_ok = false
		if not near(float(row["light"]), want[3]) or not near(float(row["heavy"]), want[4]):
			rows_ok = false
		if not near(float(row["light_cd"]), want[5]) or not near(float(row["heavy_cd"]), want[6]):
			rows_ok = false
		if not near(float(row["mana"]), want[7]):
			rows_ok = false
	verify(rows_ok, "every archetype row matches the design table")
	verify(Weapons.archetype(Weapons.SHADOW_KUNAI)["name"] == "Shadow Kunai" and Weapons.archetype(Weapons.GLAIVE_OF_EMBERS)["name"] == "Glaive of Embers" and Weapons.archetype(Weapons.PHASE_EDGE)["name"] == "Phase Edge", "the three legacy names are used")
	verify(Weapons.is_starter(Weapons.STARTER) and not Weapons.is_archetype(Weapons.STARTER), "the starter is not one of the 12 archetypes")
	verify(Weapons.ids_in_tier(0).is_empty(), "no drop tier for the starter")
	var starter: Dictionary = Weapons.starter_item()
	verify(starter["archetype"] == Weapons.STARTER and starter["source"] == "starter" and starter["buffs"].is_empty(), "the starter item has no roll and no buffs")
	var traits_ok := near(float(Weapons.archetype(Weapons.WATCHMANS_HAMMER)["heavy_reach"]), 1.1) \
		and near(float(Weapons.archetype(Weapons.GLAIVE_OF_EMBERS)["heavy_reach"]), 1.1) \
		and near(float(Weapons.archetype(Weapons.GLACIAL_MAUL)["heavy_reach"]), 1.1) \
		and near(float(Weapons.archetype(Weapons.NIGHTFALL_CLEAVER)["heavy_reach"]), 1.1) \
		and near(float(Weapons.archetype(Weapons.SMOKE_NEEDLES)["light_reach"]), 0.9) \
		and near(float(Weapons.archetype(Weapons.PHASE_EDGE)["light_reach"]), 0.9) \
		and near(float(Weapons.archetype(Weapons.VOID_REAPERS)["max_hp"]), -15.0)
	verify(traits_ok, "heavy reach, light reach and Void Reapers health traits match")
	verify(Weapons.price_for_tier(1) == 40 and Weapons.price_for_tier(2) == 80 and Weapons.price_for_tier(3) == 140 and Weapons.price_for_tier(4) == 220, "tier shop prices match")


func test_rolls():
	var rng := RandomNumberGenerator.new()
	rng.seed = 12345
	verify(Weapons.roll_item(Weapons.STARTER, rng).is_empty(), "the starter cannot be rolled")
	verify(Weapons.roll_item(&"no-such-weapon", rng).is_empty(), "unknown archetypes return no item")
	var offsets_ok := true
	var spread_ok := true
	var count_ok := true
	var buffs_ok := true
	var ranges_ok := true
	for tier in [1, 2, 3, 4]:
		var id: StringName = Weapons.ids_in_tier(tier)[0]
		var spread := float(Weapons.TIER_ROLL[tier]) * 100.0
		var counts: Array = Weapons.TIER_BUFFS[tier]
		var seen_counts := {}
		for n in 250:
			var item: Dictionary = Weapons.roll_item(id, rng, "C", "drop", tier)
			if item.is_empty():
				offsets_ok = false
				continue
			if int(item["origin_zone"]) != tier or item["source"] != "drop":
				offsets_ok = false
			var roll: Dictionary = item["roll"]
			if roll.size() != 4:
				offsets_ok = false
			for key in Weapons.ROLL_KEYS:
				var value := float(roll[key])
				if absf(value) > spread + 0.051:
					spread_ok = false
				if absf(value * 10.0 - roundf(value * 10.0)) > 0.0001:
					offsets_ok = false
			var buffs: Dictionary = item["buffs"]
			var count := buffs.size()
			seen_counts[count] = true
			if count < int(counts[0]) or count > int(counts[1]):
				count_ok = false
			for buff_id in buffs.keys():
				if not Weapons.BUFFS.has(buff_id):
					buffs_ok = false
					continue
				var info: Dictionary = Weapons.BUFFS[buff_id]
				var value := float(buffs[buff_id])
				var magnitude := absf(value)
				if signf(value) != float(info["sign"]):
					ranges_ok = false
				if magnitude < float(info["min"]) - 0.051 or magnitude > float(info["max"]) + 0.051:
					ranges_ok = false
				if int(info["decimals"]) <= 0 and absf(value - roundf(value)) > 0.0001:
					ranges_ok = false
				if int(info["decimals"]) > 0 and absf(value * 10.0 - roundf(value * 10.0)) > 0.0001:
					ranges_ok = false
		if tier == 1 or tier == 3:
			if not (seen_counts.has(int(counts[0])) and seen_counts.size() == 1):
				count_ok = false
		else:
			if seen_counts.size() < 2:
				count_ok = false
	verify(offsets_ok, "rolls hold the four keys, round to 0.1 and keep source and zone")
	verify(spread_ok, "stat offsets stay inside the tier spread: 4, 6, 8 and 10 percent")
	verify(count_ok, "buff count is 1, 1 to 2, 2 and 2 to 3 by tier")
	verify(buffs_ok, "buff ids come from the buff table")
	verify(ranges_ok, "buff values stay in range with the right sign and rounding")
	# Same seed gives the same item.
	rng.seed = 99
	var first: Dictionary = Weapons.roll_item(Weapons.CINDER_AXES, rng, "S")
	rng.seed = 99
	var second: Dictionary = Weapons.roll_item(Weapons.CINDER_AXES, rng, "S")
	verify(first == second, "the same seed gives the same item roll")
	# No duplicate buff on one item over many drops.
	var no_dupes := true
	for n in 200:
		var item: Dictionary = Weapons.roll_item(Weapons.NIGHTFALL_CLEAVER, rng, "C")
		if item["buffs"].size() < 2 or item["buffs"].size() > 3:
			no_dupes = false
	verify(no_dupes, "tier 4 items hold 2 to 3 different buffs")


func test_buff_floors():
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	verify(Weapons.RANK_BUFF_FLOOR["C"] == 0.0 and Weapons.RANK_BUFF_FLOOR["B"] == 0.2 and Weapons.RANK_BUFF_FLOOR["A"] == 0.4 and Weapons.RANK_BUFF_FLOOR["S"] == 0.6, "buff floors match the rank table")
	var floors_ok := true
	var s_top_ok := true
	for buff_id in Weapons.BUFF_IDS:
		var info: Dictionary = Weapons.BUFFS[buff_id]
		var low := float(info["min"])
		var high := float(info["max"])
		var span := high - low
		for rank in ["C", "B", "A", "S"]:
			var floor := float(Weapons.RANK_BUFF_FLOOR[rank])
			var tol := 0.051 / span if int(info["decimals"]) > 0 else 0.51 / span
			var worst := 1.0
			var best := 0.0
			for n in 300:
				var value: float = Weapons.roll_buff_value(buff_id, floor, rng)
				if signf(value) != float(info["sign"]):
					floors_ok = false
				var t := (absf(value) - low) / span
				if t < floor - tol or t > 1.0 + 0.001:
					floors_ok = false
				worst = minf(worst, t)
				best = maxf(best, t)
			if rank == "S" and (worst < 0.6 - tol or best < 0.85):
				s_top_ok = false
	verify(floors_ok, "every buff roll stays inside its range and above the rank floor")
	verify(s_top_ok, "S rank rolls in the top 40% of each buff range")
	# Shop style roll uses the full range.
	var low_seen := false
	var high_seen := false
	for n in 300:
		var value: float = Weapons.roll_buff_value(Weapons.KEEN, 0.0, rng)
		if value <= 5.0:
			low_seen = true
		if value >= 9.0:
			high_seen = true
	verify(low_seen and high_seen, "a 0% floor roll covers the full buff range")


func test_effective():
	var starter_stats: Dictionary = Weapons.effective(Weapons.starter_item())
	verify(near(starter_stats["light_damage"], 12.0) and near(starter_stats["heavy_damage"], 26.0), "starter light and heavy damage are the base profile")
	verify(near(starter_stats["light_cooldown"], 0.32) and near(starter_stats["heavy_cooldown"], 0.85), "starter cooldowns are the base profile")
	verify(near(starter_stats["light_reach"], 1.9) and near(starter_stats["heavy_reach"], 2.4), "starter reach matches Attack")
	verify(near(starter_stats["mana"], 5.0) and near(starter_stats["step_bonus"], 0.0) and near(starter_stats["clone_cooldown_delta"], 0.0) and near(starter_stats["max_hp_delta"], 0.0), "starter mana is 5 and no bonuses")
	verify(Weapons.effective({}).is_empty(), "unknown weapon gives no stats")
	# Full stack: roll, buffs, flat BLADES, then Sharpened Edge multiplier.
	var item := item_with(Weapons.SHADOW_KUNAI,
		{"light": 5.0, "heavy": -2.0, "light_cd": -4.0, "heavy_cd": 2.0},
		{Weapons.KEEN: 10.0, Weapons.QUICK: -8.0, Weapons.SIPHONING: 4.0,
		 Weapons.LONG_REACH: 12.0, Weapons.UMBRAL: 7.0, Weapons.VEILED: -0.5,
		 Weapons.VITAL: 20.0})
	var stats: Dictionary = Weapons.effective(item, 2, 1.24)
	verify(near(stats["light_damage"], (13.0 * 1.05 * 1.10 + 8.0) * 1.24, 0.001), "light damage stacks roll, Keen, BLADES flat then Sharpened Edge")
	verify(near(stats["heavy_damage"], (24.0 * 0.98 + 16.0) * 1.24, 0.001), "heavy damage stacks roll, Weighted, BLADES flat then Sharpened Edge")
	verify(near(stats["light_cooldown"], 0.30 * 0.96 * 0.92, 0.0001), "light cooldown stacks roll then Quick")
	verify(near(stats["heavy_cooldown"], 0.85 * 1.02, 0.0001), "heavy cooldown uses its roll")
	verify(near(stats["light_reach"], 1.9 * 1.12, 0.0001) and near(stats["heavy_reach"], 2.4 * 1.12, 0.0001), "Long Reach raises both reaches")
	verify(near(stats["mana"], 9.0), "Siphoning adds to mana per light hit")
	verify(near(stats["step_bonus"], 7.0) and near(stats["clone_cooldown_delta"], -0.5) and near(stats["max_hp_delta"], 20.0), "Umbral, Veiled and Vital pass through")
	# Traits.
	var hammer: Dictionary = Weapons.effective(Weapons.starter_item())
	verify(near(hammer["heavy_reach"], 2.4), "starter heavy reach is plain")
	var hammer_item := item_with(Weapons.WATCHMANS_HAMMER, {}, {Weapons.LONG_REACH: 10.0})
	var hammer_stats: Dictionary = Weapons.effective(hammer_item)
	verify(near(hammer_stats["heavy_reach"], 2.4 * 1.1 * 1.1, 0.0001) and near(hammer_stats["light_reach"], 1.9 * 1.1, 0.0001), "heavy reach trait stacks with Long Reach on heavy only")
	var needles_stats: Dictionary = Weapons.effective(item_with(Weapons.SMOKE_NEEDLES))
	verify(near(needles_stats["light_reach"], 1.9 * 0.9, 0.0001) and near(needles_stats["heavy_reach"], 2.4, 0.0001), "light reach -10% trait applies to light only")
	var reaper_stats: Dictionary = Weapons.effective(item_with(Weapons.VOID_REAPERS, {}, {Weapons.VITAL: 20.0}))
	verify(near(reaper_stats["max_hp_delta"], 5.0), "Void Reapers -15 HP adds to Vital")
	# Floors.
	var fast_item := item_with(Weapons.SHADOW_KUNAI, {"light": -99.0, "heavy": -99.0}, {Weapons.QUICK: -99.0, Weapons.DRIVEN: -99.0})
	var fast_stats: Dictionary = Weapons.effective(fast_item)
	verify(near(fast_stats["light_cooldown"], 0.1) and near(fast_stats["heavy_cooldown"], 0.1), "cooldowns floor at 0.1 s")
	verify(near(Weapons.clone_cooldown(9.0, item), 8.5) and near(Weapons.clone_cooldown(5.0, item), 4.5), "Veiled lowers the clone cooldown")
	var deep_veiled := item_with(Weapons.SHADOW_KUNAI, {}, {Weapons.VEILED: -20.0})
	verify(near(Weapons.clone_cooldown(3.0, deep_veiled), 1.0), "clone cooldown floors at 1.0 s")


func test_serialize():
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var item: Dictionary = Weapons.roll_item(Weapons.PHASE_EDGE, rng, "S", "shop", 4)
	item["buffs"][Weapons.VEILED] = -0.6
	item["roll"]["light"] = -3.4
	var plain := Weapons.serialize(item)
	verify(plain["archetype"] is String and plain["buffs"].keys()[0] is String and plain["roll"]["light"] == -3.4, "serialize gives plain strings and numbers")
	var json := JSON.stringify(plain)
	var parsed = JSON.parse_string(json)
	var back: Dictionary = Weapons.deserialize(parsed)
	verify(back["archetype"] == Weapons.PHASE_EDGE and back["source"] == "shop" and back["origin_zone"] == 4, "item round trips through JSON with source and zone")
	verify(near(float(back["roll"]["light"]), -3.4) and near(float(back["roll"]["heavy_cd"]), float(item["roll"]["heavy_cd"])), "roll round trips")
	verify(back["buffs"].size() == item["buffs"].size() and back["buffs"].has(Weapons.VEILED) and near(float(back["buffs"][Weapons.VEILED]), -0.6), "buffs round trip with StringName keys")
	verify(Weapons.deserialize({"archetype": "nope"}).is_empty(), "unknown saved archetype gives an empty item")
	var starter_back: Dictionary = Weapons.deserialize(Weapons.serialize(Weapons.starter_item()))
	verify(starter_back["archetype"] == Weapons.STARTER and starter_back["buffs"].is_empty(), "starter serializes and deserializes")


func test_slots():
	var prog := Progression.new()
	verify(prog.slot1 == Weapons.STARTER and prog.slot2 == Progression.SLOT_EMPTY and prog.active_slot == 1, "a new climb puts the starter in slot 1 and makes slot 1 active")
	verify(prog.owns(Weapons.STARTER) and not prog.owns_archetype(Weapons.STARTER), "the starter is owned but does not count as an archetype")
	verify(prog.owned_archetypes().is_empty() and prog.armory().size() == 1, "the armory starts with only the starter")
	verify(prog.active_weapon()["archetype"] == Weapons.STARTER, "the starter is the active weapon at the start")
	verify(prog.slot_id(3) == Progression.SLOT_EMPTY and not prog.set_active(2) and not prog.set_active(3), "empty or bad slots cannot become active")
	verify(not prog.place(Weapons.SHADOW_KUNAI, 1), "an unowned weapon cannot be placed")
	verify(not prog.place(Weapons.SHADOW_KUNAI, 3), "a bad slot number is refused")

	var a := Weapons.roll_item(Weapons.SHADOW_KUNAI, _rng(), "C", "drop", 1)
	var b := Weapons.roll_item(Weapons.WATCHMANS_HAMMER, _rng(), "A", "drop", 1)
	var c := Weapons.roll_item(Weapons.ALLEY_KNIVES, _rng(), "B", "shop", 1)
	verify(prog.add_weapon(a), "the first archetype is added")
	verify(prog.slot1 == Weapons.STARTER and prog.slot2 == Weapons.SHADOW_KUNAI, "the first weapon fills slot 2 while slot 1 holds the starter")
	verify(prog.active_slot == 1 and prog.active_weapon()["archetype"] == Weapons.STARTER, "the active slot stays slot 1")
	verify(prog.add_weapon(b), "the second archetype is added")
	verify(prog.slot1 == Weapons.STARTER and prog.slot2 == Weapons.SHADOW_KUNAI, "a full pair of slots keeps its weapons")
	verify(prog.add_weapon(c), "the third archetype is added")
	verify(prog.owned.size() == 3 and prog.armory().size() == 4, "all weapons sit in the armory once each")
	verify(prog.owned_archetypes().size() == 3 and prog.owned_archetypes().has(Weapons.ALLEY_KNIVES), "owned archetypes exclude the starter")
	verify(not prog.add_weapon(Weapons.roll_item(Weapons.SHADOW_KUNAI, _rng())), "a duplicate archetype is refused")
	verify(not prog.add_weapon(Weapons.starter_item()), "the starter cannot be added as an archetype")
	verify(not prog.add_weapon({"archetype": &"nope"}), "an unknown archetype is refused")
	verify(prog.owns_archetype(Weapons.SHADOW_KUNAI) and not prog.owns_archetype(Weapons.FROST_TWINS), "owns_archetype reports owned archetypes only")

	verify(prog.set_active(2) and prog.active_slot == 2, "slot 2 can be made active")
	verify(prog.active_weapon()["archetype"] == Weapons.SHADOW_KUNAI, "the active weapon is the slot 2 weapon")
	verify(prog.place(Weapons.ALLEY_KNIVES, 1), "an armory weapon moves into slot 1")
	verify(prog.slot1 == Weapons.ALLEY_KNIVES and prog.slot2 == Weapons.SHADOW_KUNAI, "slot 1 swaps its old weapon back to the armory")
	verify(prog.active_slot == 2 and prog.active_weapon()["archetype"] == Weapons.SHADOW_KUNAI, "placing into the other slot keeps the active slot")
	verify(prog.owns(Weapons.STARTER), "the starter stays in the armory after it leaves a slot")
	verify(prog.place(Weapons.ALLEY_KNIVES, 2), "moving a slotted weapon to the other slot swaps them")
	verify(prog.slot1 == Weapons.SHADOW_KUNAI and prog.slot2 == Weapons.ALLEY_KNIVES, "both weapons swap slots")
	verify(prog.active_slot == 2 and prog.active_weapon()["archetype"] == Weapons.ALLEY_KNIVES, "the active slot stays slot 2 after the swap")
	verify(prog.place(Weapons.WATCHMANS_HAMMER, 2), "an armory weapon replaces slot 2")
	verify(prog.slot1 == Weapons.SHADOW_KUNAI and prog.slot2 == Weapons.WATCHMANS_HAMMER, "the old slot 2 weapon returns to the armory")
	verify(prog.active_slot == 2 and prog.active_weapon()["archetype"] == Weapons.WATCHMANS_HAMMER, "the active weapon follows slot 2")

	# Emptying the active slot makes the other filled slot active.
	verify(prog.clear_slot(2), "the active slot can be emptied")
	verify(prog.slot2 == Progression.SLOT_EMPTY and prog.active_slot == 1, "emptying the active slot activates the other filled slot")
	verify(prog.active_weapon()["archetype"] == Weapons.SHADOW_KUNAI, "the active weapon is the remaining slot")
	verify(not prog.clear_slot(2), "an empty slot cannot be cleared again")
	# Emptying the inactive slot keeps the active slot.
	prog.place(Weapons.WATCHMANS_HAMMER, 2)
	verify(prog.clear_slot(2) and prog.active_slot == 1, "emptying an inactive slot keeps the active slot")
	# Emptying the last slot refills slot 1 with the starter.
	verify(prog.clear_slot(1), "the last filled slot can be emptied")
	verify(prog.slot1 == Weapons.STARTER and prog.slot2 == Progression.SLOT_EMPTY and prog.active_slot == 1, "with both slots empty the starter fills slot 1 and becomes active")
	verify(prog.active_weapon()["archetype"] == Weapons.STARTER, "the starter is active again")
	# Starter can move to slot 2 and back to the armory.
	prog.place(Weapons.ALLEY_KNIVES, 2)
	prog.clear_slot(1)
	# Clearing slot 1 (starter, active) activates slot 2.
	verify(prog.active_slot == 2 and prog.slot1 == Progression.SLOT_EMPTY and prog.slot_id(2) == Weapons.ALLEY_KNIVES, "clearing the starter from the active slot activates the other slot")
	verify(prog.place(Weapons.STARTER, 1) and prog.slot1 == Weapons.STARTER and prog.active_slot == 2, "the starter can return to slot 1")
	verify(prog.set_active(1) and prog.active_weapon()["archetype"] == Weapons.STARTER, "the starter can be the active weapon again")

	# All 12 archetypes fill the armory once.
	var all := Progression.new()
	var rng := _rng()
	var added := 0
	for id in Weapons.IDS:
		if all.add_weapon(Weapons.roll_item(id, rng, "C", "shop", int(Weapons.archetype(id)["zone"]))):
			added += 1
	verify(added == 12 and all.owned.size() == 12 and all.armory().size() == 13, "all 12 archetypes plus the starter fit in the armory")
	verify(all.slot1 == Weapons.STARTER and all.slot2 == Weapons.SHADOW_KUNAI and all.active_slot == 1, "only the first weapon takes the empty slot; the other 11 stay in the armory")
	verify(not all.add_weapon(Weapons.roll_item(Weapons.IDS[0], rng)), "the 12 archetype cap refuses a duplicate")


func test_tier_pick():
	var rng := _rng()
	var zone1_ok := true
	for n in 50:
		if Weapons.pick_tier(1, "S", rng) != 1:
			zone1_ok = false
	verify(zone1_ok, "zone 1 always drops tier 1")
	var counts := {}
	var trials := 4000
	for n in trials:
		var tier: int = Weapons.pick_tier(4, "S", rng)
		counts[tier] = int(counts.get(tier, 0)) + 1
	var top := float(counts.get(4, 0)) / float(trials)
	var lower_even := true
	for tier in [1, 2, 3]:
		var share := float(counts.get(tier, 0)) / float(trials)
		if absf(share - 0.10) > 0.035:
			lower_even = false
	verify(absf(top - 0.70) < 0.04, "S rank drops the top tier about 70% of the time in zone 4")
	verify(lower_even, "the 30% lower part splits evenly across the lower tiers")
	counts.clear()
	for n in trials:
		var tier: int = Weapons.pick_tier(3, "C", rng)
		counts[tier] = int(counts.get(tier, 0)) + 1
	var top_c := float(counts.get(3, 0)) / float(trials)
	var low_c := float(counts.get(1, 0)) / float(trials)
	verify(absf(top_c - 0.15) < 0.04 and absf(low_c - 0.425) < 0.04, "C rank drops the top tier about 15% and splits the rest evenly")
	verify(Weapons.zone_tier(0) == 1 and Weapons.zone_tier(9) == 4, "zone tier clamps to 1 to 4")


var _shared_rng: RandomNumberGenerator


func _rng() -> RandomNumberGenerator:
	if _shared_rng == null:
		_shared_rng = RandomNumberGenerator.new()
		_shared_rng.seed = 4242
	return _shared_rng
