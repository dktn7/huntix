class_name Drops
extends RefCounted

## Boss drops and shop stock. See docs/stage-01/zone-progression.md.
##
## - Boss drop: one rolled weapon on the kill, or 25 Marks when every archetype
##   in the zone pool is owned. Tier comes from Weapons.pick_tier. The roll
##   picks only unowned archetypes; if the chosen tier has none left it steps
##   down to the next lower tier with one, then to the highest unowned tier.
## - Shop stock: every unowned archetype, one rolled entry each, rolled once per
##   hub visit with the full buff range (0% floor) and source "shop".
## - Buy: spends Marks for a stock item, adds it to the armory and rejects
##   owned archetypes or too few Marks.

## Marks paid when a boss drop has no unowned archetype left.
const DUPLICATE_MARKS := 25
## Item source labels.
const SOURCE_DROP := "drop"
const SOURCE_SHOP := "shop"


## Unowned archetype ids in the pool of `zone` (tiers 1 to zone).
static func unowned_in_pool(zone: int, owned: Array) -> Array[StringName]:
	var result: Array[StringName] = []
	var top := Weapons.zone_tier(zone)
	for tier in range(1, top + 1):
		for id in Weapons.ids_in_tier(tier):
			if not owned.has(id):
				result.append(id)
	return result


## Rolls one boss drop for `zone` and boss `rank` (`HuntGrade`: S, A, B or C).
## `owned` holds owned archetype ids. Returns {"item": item, "marks": int}. A
## weapon drop has marks 0; a full pool returns an empty item and 25 Marks.
static func roll_boss_drop(zone: int, boss_rank: String, owned: Array, rng: RandomNumberGenerator) -> Dictionary:
	var top := Weapons.zone_tier(zone)
	if unowned_in_pool(top, owned).is_empty():
		return {"item": {}, "marks": DUPLICATE_MARKS}
	var tier := Weapons.pick_tier(top, boss_rank, rng)
	var choices := _unowned_in_tier(tier, owned)
	# Step down to the next lower tier with an unowned archetype.
	while choices.is_empty() and tier > 1:
		tier -= 1
		choices = _unowned_in_tier(tier, owned)
	# No lower tier has one: use the highest unowned tier in the pool.
	if choices.is_empty():
		for candidate in range(top, 0, -1):
			choices = _unowned_in_tier(candidate, owned)
			if not choices.is_empty():
				break
	if choices.is_empty():
		return {"item": {}, "marks": DUPLICATE_MARKS}
	var id: StringName = choices[rng.randi_range(0, choices.size() - 1)]
	var item := Weapons.roll_item(id, rng, boss_rank, SOURCE_DROP, top)
	return {"item": item, "marks": 0}


## Shop stock for one hub visit: every unowned archetype, in tier order, each
## rolled once with the full buff range. Empty when all 12 are owned.
static func roll_shop_stock(owned: Array, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var stock: Array[Dictionary] = []
	for id in Weapons.IDS:
		if owned.has(id):
			continue
		var zone := int(Weapons.archetype(id).get("zone", 1))
		var item := Weapons.roll_item(id, rng, "C", SOURCE_SHOP, zone, 0.0)
		if not item.is_empty():
			stock.append(item)
	return stock


## Shop price in Marks for an item's archetype, or -1 for an unknown item.
static func price_of(item: Dictionary) -> int:
	var row: Dictionary = Weapons.archetype(item.get("archetype", &""))
	if row.is_empty():
		return -1
	return int(row["price"])


## True when `item` can be bought: a real unowned archetype and enough Marks.
static func can_buy(prog: Progression, item: Dictionary) -> bool:
	if prog == null:
		return false
	var id: StringName = item.get("archetype", &"")
	if not Weapons.is_archetype(id) or prog.owns_archetype(id):
		return false
	var price := price_of(item)
	return price > 0 and prog.marks >= price


## Buys `item` for `prog`: checks the cost, adds the weapon and then spends the
## Marks. Returns true when the buy went through.
static func buy(prog: Progression, item: Dictionary) -> bool:
	if not can_buy(prog, item):
		return false
	var price := price_of(item)
	if not prog.add_weapon(item):
		return false
	prog.add_marks(-price)
	return true


static func _unowned_in_tier(tier: int, owned: Array) -> Array[StringName]:
	var result: Array[StringName] = []
	for id in Weapons.ids_in_tier(tier):
		if not owned.has(id):
			result.append(id)
	return result
