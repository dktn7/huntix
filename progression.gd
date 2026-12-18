class_name Progression
extends RefCounted

## Climb state saved between hub visits. See
## docs/stage-01/zone-progression.md and zone-progression-plan.md.
##
## - Marks: shop currency.
## - Owned rolled weapons, one per archetype, plus the two weapon slots and the
##   active slot. The starting weapon Twin Curved Daggers is always owned and
##   is not one of the 12 archetypes.
## - Level, XP, cards with ranks and cleared zones.
## Each owned weapon appears once, so one weapon can never sit in both slots.

const SLOT_1 := 1
const SLOT_2 := 2
const SLOT_EMPTY := &""
## Highest hunter level and zone number in the climb.
const MAX_LEVEL := 13
const MAX_ZONE := 4

## Shop currency.
var marks: int = 0
## Owned rolled weapons, one item per archetype, in pickup order.
var owned: Array[Dictionary] = []
## Item id in slot 1, or empty.
var slot1: StringName = SLOT_EMPTY
## Item id in slot 2, or empty.
var slot2: StringName = SLOT_EMPTY
## Active slot: 1 or 2. The active slot sets the weapon used in the zone run.
var active_slot: int = SLOT_1
## Hunter level, 1 to 13.
var level: int = 1
## Cumulative XP for the climb.
var xp: int = 0
## Owned card ids, in pick order. Each id appears once.
var cards_owned: Array[StringName] = []
## Card rank by id: 1 or 2. Missing ids are not owned.
var card_ranks := {}
## Cleared zone numbers, sorted, each zone once.
var cleared_zones: Array[int] = []


func _init() -> void:
	new_climb()


## Starts a new climb: starter in slot 1, active slot 1, no Marks, level 1,
## no XP, no cards and no cleared zones.
func new_climb() -> void:
	marks = 0
	owned.clear()
	slot1 = Weapons.STARTER
	slot2 = SLOT_EMPTY
	active_slot = SLOT_1
	level = 1
	xp = 0
	cards_owned.clear()
	card_ranks.clear()
	cleared_zones.clear()


## Adds Marks. Negative results clamp to 0.
func add_marks(amount: int) -> void:
	marks = maxi(0, marks + amount)


## Marks `zone` (1 to 4) as cleared. Returns true when it was newly added;
## duplicate or out-of-range zones return false.
func mark_cleared(zone: int) -> bool:
	if zone < 1 or zone > MAX_ZONE or cleared_zones.has(zone):
		return false
	cleared_zones.append(zone)
	cleared_zones.sort()
	return true


## True when `zone` is in the cleared list.
func is_cleared(zone: int) -> bool:
	return cleared_zones.has(zone)


## Highest zone the player can enter: the lowest uncleared zone, or zone 4
## when all are cleared.
func unlocked_zone() -> int:
	for zone in range(1, MAX_ZONE + 1):
		if not cleared_zones.has(zone):
			return zone
	return MAX_ZONE


## True when zone 4 is cleared.
func climb_complete() -> bool:
	return cleared_zones.has(MAX_ZONE)


## Stores an owned card at `rank`. Unknown cards are ignored. `rank` clamps to
## 1 and 2. A card keeps its first position in `cards_owned`.
func set_card(id: StringName, rank: int) -> bool:
	if not Cards.ALL.has(id):
		return false
	var use_rank := clampi(rank, 1, Cards.MAX_RANK)
	if not cards_owned.has(id):
		cards_owned.append(id)
	card_ranks[id] = use_rank
	return true


## Rank of `id`: 0 when not owned, 1 or 2 when owned.
func card_rank(id: StringName) -> int:
	return int(card_ranks.get(id, 0))


## Plain dictionary for saving. Uses strings and numbers only.
func to_dict() -> Dictionary:
	var items: Array = []
	for item in owned:
		items.append(Weapons.serialize(item))
	var card_ids: Array = []
	for id in cards_owned:
		card_ids.append(String(id))
	var ranks := {}
	for id in cards_owned:
		ranks[String(id)] = card_rank(id)
	return {
		"marks": marks,
		"owned": items,
		"slot1": String(slot1),
		"slot2": String(slot2),
		"active_slot": active_slot,
		"level": level,
		"xp": xp,
		"cards_owned": card_ids,
		"card_ranks": ranks,
		"cleared_zones": cleared_zones.duplicate(),
	}


## Loads saved data into this object. Bad or unknown values are dropped:
## unknown or duplicate weapons, unknown cards, ranks outside 1 to 2, zones
## outside 1 to 4, bad slots and a starter saved as an archetype. Missing
## required slots fall back to the slot rules.
func load_dict(data: Dictionary) -> void:
	new_climb()
	marks = maxi(0, int(data.get("marks", 0)))
	level = clampi(int(data.get("level", 1)), 1, MAX_LEVEL)
	xp = maxi(0, int(data.get("xp", 0)))
	var raw_owned = data.get("owned", [])
	if raw_owned is Array:
		for entry in raw_owned:
			if not (entry is Dictionary):
				continue
			var item := Weapons.deserialize(entry)
			var id: StringName = item.get("archetype", &"")
			if id == SLOT_EMPTY or not Weapons.is_archetype(id) or owns_archetype(id):
				continue
			owned.append(item)
	# Slots: accept the starter or an owned archetype. The same weapon cannot be
	# in both slots. Then repair the active slot with the normal rules.
	var raw1 := StringName(str(data.get("slot1", "")))
	var raw2 := StringName(str(data.get("slot2", "")))
	slot1 = raw1 if raw1 != SLOT_EMPTY and owns(raw1) else SLOT_EMPTY
	slot2 = raw2 if raw2 != SLOT_EMPTY and owns(raw2) and raw2 != slot1 else SLOT_EMPTY
	active_slot = int(data.get("active_slot", SLOT_1))
	if active_slot != SLOT_1 and active_slot != SLOT_2:
		active_slot = SLOT_1
	_fix_active()
	# Cards and ranks.
	var raw_cards = data.get("cards_owned", [])
	if raw_cards is Array:
		for entry in raw_cards:
			var id := StringName(str(entry))
			if Cards.ALL.has(id) and not cards_owned.has(id):
				cards_owned.append(id)
				card_ranks[id] = 1
	var raw_ranks = data.get("card_ranks", {})
	if raw_ranks is Dictionary:
		for key in raw_ranks.keys():
			var id := StringName(str(key))
			if cards_owned.has(id):
				card_ranks[id] = clampi(int(raw_ranks[key]), 1, Cards.MAX_RANK)
	# Cleared zones.
	var raw_zones = data.get("cleared_zones", [])
	if raw_zones is Array:
		for entry in raw_zones:
			var zone := int(entry)
			if zone >= 1 and zone <= MAX_ZONE and not cleared_zones.has(zone):
				cleared_zones.append(zone)
		cleared_zones.sort()


## Builds a new Progression from saved data.
static func from_dict(data: Dictionary) -> Progression:
	var prog := Progression.new()
	prog.load_dict(data)
	return prog


## Every weapon in the armory: the starter first, then owned archetypes. Each
## weapon appears once.
func armory() -> Array[Dictionary]:
	var list: Array[Dictionary] = [Weapons.starter_item()]
	for item in owned:
		list.append(item)
	return list


## Item id held in `slot` (1 or 2), or empty.
func slot_id(slot: int) -> StringName:
	if slot == SLOT_1:
		return slot1
	if slot == SLOT_2:
		return slot2
	return SLOT_EMPTY


## Owned item for `id`. Returns the starter item for the starter id and an
## empty dictionary when the weapon is not owned.
func weapon(id: StringName) -> Dictionary:
	if id == SLOT_EMPTY:
		return {}
	if id == Weapons.STARTER:
		return Weapons.starter_item()
	for item in owned:
		if item.get("archetype", &"") == id:
			return item
	return {}


## True when `id` is the starter or an owned archetype.
func owns(id: StringName) -> bool:
	return not weapon(id).is_empty()


## True only for an owned drop or shop archetype. The starter does not count.
func owns_archetype(id: StringName) -> bool:
	if id == Weapons.STARTER:
		return false
	for item in owned:
		if item.get("archetype", &"") == id:
			return true
	return false


## Archetype ids owned from drops or the shop, in pickup order.
func owned_archetypes() -> Array[StringName]:
	var list: Array[StringName] = []
	for item in owned:
		list.append(item.get("archetype", &""))
	return list


## The item in the active slot. Falls back to the starter if the active slot is
## somehow empty.
func active_weapon() -> Dictionary:
	var item := weapon(slot_id(active_slot))
	if item.is_empty():
		return Weapons.starter_item()
	return item


## Adds a rolled weapon from a drop or the shop. Rejects unknown archetypes,
## the starter and duplicates. Fills the first empty slot: slot 2 while slot 1
## holds the starter, or slot 1 when both are empty. If both slots are full the
## weapon stays in the armory. Returns true when the weapon was added.
func add_weapon(item: Dictionary) -> bool:
	var id: StringName = item.get("archetype", &"")
	if not Weapons.is_archetype(id) or owns_archetype(id):
		return false
	var copy := Weapons.deserialize(Weapons.serialize(item))
	owned.append(copy)
	_auto_place(id)
	return true


## Moves an owned weapon into `slot`. If the weapon sits in the other slot, the
## two slots swap. Otherwise the old occupant of `slot` returns to the armory.
## Returns false for an unowned weapon or a bad slot.
func place(id: StringName, slot: int) -> bool:
	if slot != SLOT_1 and slot != SLOT_2:
		return false
	if not owns(id):
		return false
	if slot_id(slot) == id:
		return true
	var other := SLOT_2 if slot == SLOT_1 else SLOT_1
	if slot_id(other) == id:
		var old_here := slot_id(slot)
		_store_slot(other, old_here)
		_store_slot(slot, id)
	else:
		_store_slot(slot, id)
	_fix_active()
	return true


## Empties `slot`. The weapon returns to the armory. The active slot can never
## stay empty: emptying it makes the other filled slot active. If both slots
## are empty, the starter fills slot 1 and becomes active. Returns false when
## the slot is already empty or `slot` is bad.
func clear_slot(slot: int) -> bool:
	if slot != SLOT_1 and slot != SLOT_2:
		return false
	if slot_id(slot) == SLOT_EMPTY:
		return false
	_store_slot(slot, SLOT_EMPTY)
	_fix_active()
	return true


## Sets the active slot. Returns false when `slot` is bad or empty.
func set_active(slot: int) -> bool:
	if slot != SLOT_1 and slot != SLOT_2:
		return false
	if slot_id(slot) == SLOT_EMPTY:
		return false
	active_slot = slot
	return true


func _auto_place(id: StringName) -> void:
	if slot1 == SLOT_EMPTY:
		_store_slot(SLOT_1, id)
	elif slot2 == SLOT_EMPTY:
		_store_slot(SLOT_2, id)
	_fix_active()


func _store_slot(slot: int, id: StringName) -> void:
	if slot == SLOT_1:
		slot1 = id
	elif slot == SLOT_2:
		slot2 = id


func _fix_active() -> void:
	if active_slot != SLOT_1 and active_slot != SLOT_2:
		active_slot = SLOT_1
	if slot_id(active_slot) != SLOT_EMPTY:
		return
	var other := SLOT_2 if active_slot == SLOT_1 else SLOT_1
	if slot_id(other) != SLOT_EMPTY:
		active_slot = other
		return
	# Both slots are empty: the starter is always available.
	slot1 = Weapons.STARTER
	slot2 = SLOT_EMPTY
	active_slot = SLOT_1
