extends SceneTree

# Checks boss drops (rank tier odds, buff floor, unowned pool, tier step-down,
# Marks fallback) and shop stock and buying. Data-only.

var missed := 0


func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	test_drop_pool()
	test_drop_odds_and_buffs()
	test_step_down()
	test_shop_stock()
	test_buy()
	print("DROPS DONE: %d failed" % missed)
	quit(1 if missed else 0)


func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1


func rng_with(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func all_ids() -> Array:
	var ids := []
	for id in Weapons.IDS:
		ids.append(id)
	return ids


func test_drop_pool():
	var rng := rng_with(1)
	var full: Dictionary = Drops.roll_boss_drop(4, "S", all_ids(), rng)
	verify(full["item"].is_empty() and int(full["marks"]) == Drops.DUPLICATE_MARKS and Drops.DUPLICATE_MARKS == 25, "a full pool pays 25 Marks instead of a weapon")
	var zone1_full: Array = Weapons.ids_in_tier(1).duplicate()
	var zone1_result: Dictionary = Drops.roll_boss_drop(1, "S", zone1_full, rng)
	verify(zone1_result["item"].is_empty() and int(zone1_result["marks"]) == 25, "owning every tier 1 weapon pays 25 Marks in zone 1")
	# Owning a higher tier does not fill the zone pool.
	var tier1: Array = Weapons.ids_in_tier(1).duplicate()
	var zone2_partial: Dictionary = Drops.roll_boss_drop(2, "S", tier1, rng)
	verify(not zone2_partial["item"].is_empty() and int(zone2_partial["marks"]) == 0, "zone 2 still drops a weapon when only tier 1 is owned")
	var dropped: Dictionary = zone2_partial["item"]
	verify(int(Weapons.archetype(dropped["archetype"])["tier"]) <= 2 and not tier1.has(dropped["archetype"]), "a zone 2 drop is an unowned tier 1 or 2 weapon")
	verify(dropped["source"] == Drops.SOURCE_DROP and int(dropped["origin_zone"]) == 2, "a boss drop is marked drop with the zone as origin")
	# Never drops an owned archetype over many rolls.
	var owned: Array = [Weapons.SHADOW_KUNAI, Weapons.ALLEY_KNIVES, Weapons.CINDER_AXES, Weapons.RIME_FANGS, Weapons.PHASE_EDGE]
	var only_unowned := true
	var source_ok := true
	for rank in ["S", "A", "B", "C"]:
		for n in 60:
			var result: Dictionary = Drops.roll_boss_drop(4, rank, owned, rng)
			var item: Dictionary = result["item"]
			if item.is_empty():
				only_unowned = false
				continue
			var id: StringName = item["archetype"]
			if owned.has(id):
				only_unowned = false
			if int(Weapons.archetype(id)["tier"]) > 4:
				only_unowned = false
			if item["source"] != Drops.SOURCE_DROP or int(item["origin_zone"]) != 4:
				source_ok = false
	verify(only_unowned, "a boss drop never lands on an owned archetype or above the zone tier")
	verify(source_ok, "boss drop items keep the drop source and zone")
	verify(Drops.unowned_in_pool(2, [Weapons.SHADOW_KUNAI, Weapons.CINDER_AXES]).size() == 4, "unowned_in_pool counts unowned tier 1 and 2 weapons")


func test_drop_odds_and_buffs():
	var rng := rng_with(2222)
	var owned: Array = []
	var count := 0
	var top := 0
	var floors_ok := true
	var tiers_seen := {}
	for n in 2000:
		var result: Dictionary = Drops.roll_boss_drop(4, "S", owned, rng)
		if result["item"].is_empty():
			floors_ok = false
			continue
		var item: Dictionary = result["item"]
		var tier := int(Weapons.archetype(item["archetype"])["tier"])
		tiers_seen[tier] = true
		if tier == 4:
			top += 1
		count += 1
		for buff_id in item["buffs"].keys():
			var info: Dictionary = Weapons.BUFFS[buff_id]
			var span := float(info["max"]) - float(info["min"])
			var tol := 0.051 / span if int(info["decimals"]) > 0 else 0.51 / span
			var t := (absf(float(item["buffs"][buff_id])) - float(info["min"])) / span
			if t < 0.6 - tol:
				floors_ok = false
	var top_share := float(top) / float(count)
	verify(absf(top_share - 0.70) < 0.04, "S rank zone 4 drops the top tier about 70% of the time")
	verify(tiers_seen.size() == 4, "lower tiers all show up on the 30% part")
	verify(floors_ok, "S rank drop buffs stay in the top 40% of every range")
	# C rank buffs use the full range and drop the top tier less often.
	var rng_c := rng_with(3333)
	var top_c := 0
	var low_seen := false
	for n in 2000:
		var result: Dictionary = Drops.roll_boss_drop(4, "C", owned, rng_c)
		var item: Dictionary = result["item"]
		if Weapons.archetype(item["archetype"])["tier"] == 4:
			top_c += 1
		for buff_id in item["buffs"].keys():
			var info: Dictionary = Weapons.BUFFS[buff_id]
			var span := float(info["max"]) - float(info["min"])
			var t := (absf(float(item["buffs"][buff_id])) - float(info["min"])) / span
			if t < 0.35:
				low_seen = true
	verify(absf(float(top_c) / 2000.0 - 0.15) < 0.04, "C rank zone 4 drops the top tier about 15% of the time")
	verify(low_seen, "C rank drop buffs can reach the low part of a range")
	# A rank follows 50/50.
	var rng_a := rng_with(4444)
	var top_a := 0
	for n in 1500:
		var result: Dictionary = Drops.roll_boss_drop(4, "A", owned, rng_a)
		if Weapons.archetype(result["item"]["archetype"])["tier"] == 4:
			top_a += 1
	verify(absf(float(top_a) / 1500.0 - 0.5) < 0.05, "A rank zone 4 drops the top tier about half the time")
	# Zone 1 has only tier 1.
	var z1_item: Dictionary = Drops.roll_boss_drop(1, "C", [], rng_with(9))["item"]
	verify(int(Weapons.archetype(z1_item["archetype"])["tier"]) == 1, "zone 1 always drops tier 1")


func test_step_down():
	var rng := rng_with(55)
	# Zone 2: all tier 2 owned, only tier 1 has a few unowned left.
	var owned: Array = Weapons.ids_in_tier(2).duplicate()
	owned.append(Weapons.SHADOW_KUNAI)
	owned.append(Weapons.WATCHMANS_HAMMER)
	var only_knives := true
	for rank in ["S", "A", "B", "C"]:
		for n in 40:
			var item: Dictionary = Drops.roll_boss_drop(2, rank, owned, rng)["item"]
			if item.is_empty() or item["archetype"] != Weapons.ALLEY_KNIVES:
				only_knives = false
	verify(only_knives, "when the chosen tier is owned the drop steps down to the lower tier with an unowned weapon")
	# Zone 2: all tier 1 owned, tier 2 unowned. No lower tier has one, so the
	# highest unowned tier is used even on a C rank roll.
	var low_owned: Array = Weapons.ids_in_tier(1).duplicate()
	var top_only := true
	for n in 60:
		var item: Dictionary = Drops.roll_boss_drop(2, "C", low_owned, rng)["item"]
		if item.is_empty() or int(Weapons.archetype(item["archetype"])["tier"]) != 2:
			top_only = false
	verify(top_only, "when every lower tier is owned the drop uses the highest unowned tier in the pool")
	# Zone 3: only tier 2 has one unowned weapon left; every rank reaches it.
	var zone3_owned: Array = Weapons.ids_in_tier(1).duplicate()
	zone3_owned.append_array(Weapons.ids_in_tier(3))
	zone3_owned.append(Weapons.CINDER_AXES)
	zone3_owned.append(Weapons.SMOKE_NEEDLES)
	var last_one := true
	for rank in ["S", "A", "B", "C"]:
		for n in 30:
			var item: Dictionary = Drops.roll_boss_drop(3, rank, zone3_owned, rng)["item"]
			if item.is_empty() or item["archetype"] != Weapons.GLAIVE_OF_EMBERS:
				last_one = false
	verify(last_one, "tier step-down finds the single unowned archetype in the pool")


func test_shop_stock():
	var rng := rng_with(808)
	var full_stock: Array[Dictionary] = Drops.roll_shop_stock([], rng)
	verify(full_stock.size() == 12, "the shop lists every unowned archetype, one entry each")
	var order_ok := true
	for i in full_stock.size():
		if full_stock[i]["archetype"] != Weapons.IDS[i]:
			order_ok = false
	verify(order_ok, "shop stock follows the archetype order")
	var fields_ok := true
	var range_ok := true
	for item in full_stock:
		var id: StringName = item["archetype"]
		var zone := int(Weapons.archetype(id)["zone"])
		if item["source"] != Drops.SOURCE_SHOP or int(item["origin_zone"]) != zone:
			fields_ok = false
		if Weapons.serialize(item)["roll"].size() != 4 or item["buffs"].is_empty():
			fields_ok = false
		for buff_id in item["buffs"].keys():
			if not Weapons.BUFFS.has(buff_id):
				range_ok = false
				continue
			var info: Dictionary = Weapons.BUFFS[buff_id]
			var magnitude := absf(float(item["buffs"][buff_id]))
			if magnitude < float(info["min"]) - 0.051 or magnitude > float(info["max"]) + 0.051:
				range_ok = false
	verify(fields_ok, "shop entries carry shop source, origin zone, roll and buffs")
	verify(range_ok, "shop buffs stay inside their full ranges")
	# Owned archetypes leave the stock.
	var owned: Array = [Weapons.SHADOW_KUNAI, Weapons.GLAIVE_OF_EMBERS]
	var stock: Array[Dictionary] = Drops.roll_shop_stock(owned, rng)
	var owned_absent := true
	for item in stock:
		if owned.has(item["archetype"]):
			owned_absent = false
	verify(stock.size() == 10 and owned_absent, "owned archetypes are not listed in the shop")
	var fresh: Array[Dictionary] = Drops.roll_shop_stock([], rng)
	var shop_floor_full := false
	var low_buff := false
	for visit in 30:
		for item in Drops.roll_shop_stock([], rng):
			for buff_id in item["buffs"].keys():
				var info: Dictionary = Weapons.BUFFS[buff_id]
				var span := float(info["max"]) - float(info["min"])
				var t := (absf(float(item["buffs"][buff_id])) - float(info["min"])) / span
				if t > 0.55:
					shop_floor_full = true
				if t < 0.35:
					low_buff = true
	verify(fresh.size() == 12, "a fresh visit restocks all unowned archetypes")
	verify(shop_floor_full and low_buff, "shop rolls use the full buff range, not a rank floor")
	var empty: Array[Dictionary] = Drops.roll_shop_stock(all_ids(), rng)
	verify(empty.is_empty(), "the shop is empty when all 12 archetypes are owned")


func test_buy():
	verify(Drops.price_of(Weapons.roll_item(Weapons.SHADOW_KUNAI, rng_with(3))) == 40, "tier 1 price is 40 Marks")
	verify(Drops.price_of({"archetype": Weapons.NIGHTFALL_CLEAVER}) == 220 and Drops.price_of({"archetype": Weapons.GLAIVE_OF_EMBERS}) == 80 and Drops.price_of({"archetype": Weapons.FROST_TWINS}) == 140, "tier 2, 3 and 4 prices match")
	verify(Drops.price_of({"archetype": &"bogus"}) == -1 and Drops.price_of({}) == -1, "unknown items have no price")
	var rng := rng_with(606)
	var stock: Array[Dictionary] = Drops.roll_shop_stock([], rng)
	var kunai: Dictionary = {}
	var hammer: Dictionary = {}
	for item in stock:
		if item["archetype"] == Weapons.SHADOW_KUNAI:
			kunai = item
		elif item["archetype"] == Weapons.WATCHMANS_HAMMER:
			hammer = item
	verify(not kunai.is_empty() and not hammer.is_empty(), "stock holds the test items")
	var prog := Progression.new()
	prog.marks = 40
	verify(Drops.can_buy(prog, kunai), "a 40 Mark item can be bought with 40 Marks")
	verify(Drops.buy(prog, kunai), "the buy goes through")
	verify(prog.marks == 0 and prog.owns_archetype(Weapons.SHADOW_KUNAI) and prog.slot2 == Weapons.SHADOW_KUNAI, "the buy spends Marks, adds the weapon to the armory and fills slot 2")
	verify(prog.weapon(Weapons.SHADOW_KUNAI)["source"] == Drops.SOURCE_SHOP and prog.weapon(Weapons.SHADOW_KUNAI)["roll"] == kunai["roll"] and prog.weapon(Weapons.SHADOW_KUNAI)["buffs"] == kunai["buffs"], "the bought item keeps its shop roll and buffs")
	verify(not Drops.can_buy(prog, kunai) and not Drops.buy(prog, kunai), "an owned archetype cannot be bought again")
	prog.marks = 39
	verify(not Drops.can_buy(prog, hammer) and not Drops.buy(prog, hammer), "too few Marks refuses the buy")
	verify(prog.marks == 39 and not prog.owns_archetype(Weapons.WATCHMANS_HAMMER), "a refused buy spends nothing and adds nothing")
	prog.marks = 500
	verify(not Drops.can_buy(prog, Weapons.starter_item()) and not Drops.buy(prog, Weapons.starter_item()), "the starter cannot be bought")
	verify(not Drops.can_buy(prog, {"archetype": &"bogus"}) and not Drops.can_buy(prog, {}), "unknown items cannot be bought")
	verify(not Drops.can_buy(null, hammer) and not Drops.buy(null, hammer), "a missing progression refuses buys")
	verify(Drops.buy(prog, hammer), "a second archetype can be bought with enough Marks")
	verify(prog.marks == 500 - 40 and prog.owned.size() == 2, "the second buy spends its own price and adds one weapon")
	# Buy every remaining archetype and confirm the shop empties.
	for item in Drops.roll_shop_stock(prog.owned_archetypes(), rng):
		prog.marks = 500
		if not Drops.buy(prog, item):
			verify(false, "buying every archetype succeeds")
			return
	verify(prog.owned.size() == 12, "all 12 archetypes can be bought over time")
	verify(Drops.roll_shop_stock(prog.owned_archetypes(), rng).is_empty(), "the shop is empty after buying all 12")
