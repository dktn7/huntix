extends SceneTree

# Checks the saved climb state in Progression and SaveData: Marks, owned
# weapons, slots, active slot, level, XP, cards with ranks and cleared zones.
# Data-only suite: it writes its own test save file and removes it at the end.

const TEST_PATH := "user://save_test_progression.cfg"

var missed := 0


func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	test_defaults()
	test_round_trip()
	test_settings_and_records()
	test_validation()
	test_old_save_without_progression()
	remove_file()
	print("PROGRESSION_SAVE DONE: %d failed" % missed)
	quit(1 if missed else 0)


func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1


func remove_file():
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_PATH))


func start_fresh():
	remove_file()
	SaveData.path = TEST_PATH
	SaveData.loaded = false
	SaveData.load_save()


func reload_save() -> Progression:
	SaveData.loaded = false
	SaveData.load_save()
	return SaveData.progression


func file_value(section: String, key: String, default = null):
	var file := ConfigFile.new()
	if file.load(TEST_PATH) != OK:
		return default
	return file.get_value(section, key, default)


## Compares saved data with a small float tolerance, because a JSON round trip
## can change the last bits of a float.
func saved_equal(a, b) -> bool:
	if typeof(a) == TYPE_INT or typeof(a) == TYPE_FLOAT:
		if typeof(b) != TYPE_INT and typeof(b) != TYPE_FLOAT:
			return false
		return absf(float(a) - float(b)) < 0.0001
	if typeof(a) != typeof(b):
		return false
	if a is Dictionary:
		if a.size() != b.size():
			return false
		for key in a.keys():
			if not b.has(key) or not saved_equal(a[key], b[key]):
				return false
		return true
	if a is Array:
		if a.size() != b.size():
			return false
		for i in a.size():
			if not saved_equal(a[i], b[i]):
				return false
		return true
	return a == b


func make_item(id: StringName, seed_value: int, rank := "C", source := "drop", zone := 0) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	if zone <= 0:
		zone = int(Weapons.archetype(id).get("zone", 1))
	return Weapons.roll_item(id, rng, rank, source, zone)


func test_defaults():
	start_fresh()
	verify(SaveData.progression != null, "loading a missing save creates a fresh climb")
	var p := SaveData.get_progression()
	verify(p == SaveData.progression, "get_progression returns the loaded climb")
	verify(p.marks == 0 and p.level == 1 and p.xp == 0, "a fresh climb starts with no Marks, level 1 and 0 XP")
	verify(p.owned.is_empty() and p.cards_owned.is_empty() and p.card_ranks.is_empty() and p.cleared_zones.is_empty(), "a fresh climb has no weapons, cards or cleared zones")
	verify(p.slot1 == Weapons.STARTER and p.slot2 == Progression.SLOT_EMPTY and p.active_slot == 1, "a fresh climb puts the starter in slot 1 as the active slot")
	verify(SaveData.default_path() == SaveData.HEADLESS_PATH, "headless runs use the headless save path")

	# Zone, Marks and card helpers.
	verify(p.unlocked_zone() == 1 and not p.climb_complete(), "zone 1 is open at the start")
	verify(not p.mark_cleared(0) and not p.mark_cleared(5), "bad zone numbers are refused")
	verify(p.mark_cleared(2) and not p.mark_cleared(2), "a zone is added once")
	verify(p.unlocked_zone() == 1 and p.is_cleared(2), "clearing zone 2 still leaves zone 1 as the next open zone")
	verify(p.mark_cleared(1) and p.cleared_zones == [1, 2] and p.unlocked_zone() == 3, "cleared zones stay sorted and open the next zone")
	verify(not p.climb_complete(), "zone 4 not cleared means the climb is not complete")
	verify(p.mark_cleared(3) and p.mark_cleared(4) and p.climb_complete() and p.unlocked_zone() == 4, "clearing zone 4 completes the climb")
	p.add_marks(-50)
	verify(p.marks == 0, "Marks clamp at 0")
	p.add_marks(75)
	verify(p.marks == 75, "Marks add up")
	verify(not p.set_card(&"not-a-card", 1), "unknown cards are refused")
	verify(p.set_card(Cards.IRON_SKIN, 9) and p.card_rank(Cards.IRON_SKIN) == 2, "card ranks clamp to 2")
	verify(p.set_card(Cards.IRON_SKIN, 1) and p.cards_owned.size() == 1 and p.card_rank(Cards.IRON_SKIN) == 1, "a card keeps one entry when its rank changes")

	verify(SaveData.store_progression(p), "store_progression writes the file")
	verify(file_value("progression", "marks") == 75, "the file holds Marks")
	verify(file_value("progression", "cleared_zones") == [1, 2, 3, 4], "the file holds cleared zones")
	verify(file_value("progression", "cards_owned") == [String(Cards.IRON_SKIN)], "the file holds card ids")
	verify(int(file_value("progression", "card_ranks", {}).get(String(Cards.IRON_SKIN), 0)) == 1, "the file holds card ranks")
	var q := reload_save()
	verify(q.marks == 75 and q.cleared_zones == [1, 2, 3, 4] and q.climb_complete(), "Marks and cleared zones load back")
	verify(q.cards_owned == [Cards.IRON_SKIN] and q.card_rank(Cards.IRON_SKIN) == 1, "cards and ranks load back")
	# A new climb resets progression.
	q.new_climb()
	verify(q.marks == 0 and q.cards_owned.is_empty() and q.cleared_zones.is_empty() and q.slot1 == Weapons.STARTER, "new_climb clears the climb state")
	verify(SaveData.store_progression(q), "the reset climb saves")
	var r := reload_save()
	verify(r.marks == 0 and r.cards_owned.is_empty() and r.cleared_zones.is_empty() and r.level == 1 and r.xp == 0, "a new climb loads back empty")


func test_round_trip():
	start_fresh()
	var p := Progression.new()
	p.marks = 315
	p.level = 8
	p.xp = 612
	p.mark_cleared(1)
	p.mark_cleared(2)
	p.set_card(Cards.SHARPENED_EDGE, 2)
	p.set_card(Cards.PHANTOM_TRAIL, 1)
	p.set_card(Cards.VEILED_SHADE, 2)
	var a := make_item(Weapons.SHADOW_KUNAI, 11, "B", "drop", 1)
	var b := make_item(Weapons.GLAIVE_OF_EMBERS, 22, "A", "shop", 2)
	var c := make_item(Weapons.FROST_TWINS, 33, "S", "drop", 3)
	p.add_weapon(a)
	p.add_weapon(b)
	p.add_weapon(c)
	p.place(c["archetype"], 1)
	p.place(b["archetype"], 2)
	p.set_active(2)
	verify(p.owned.size() == 3 and p.slot1 == Weapons.FROST_TWINS and p.slot2 == Weapons.GLAIVE_OF_EMBERS and p.active_slot == 2, "the setup places three weapons and makes slot 2 active")
	verify(SaveData.store_progression(p), "the climb saves")

	verify(file_value("progression", "marks") == 315 and file_value("progression", "level") == 8 and file_value("progression", "xp") == 612, "the file holds Marks, level and XP")
	verify(file_value("progression", "active_slot") == 2, "the file holds the active slot")
	verify(file_value("progression", "slot1") == String(Weapons.FROST_TWINS) and file_value("progression", "slot2") == String(Weapons.GLAIVE_OF_EMBERS), "the file holds both slots")
	var stored_owned = file_value("progression", "owned", [])
	verify(stored_owned is Array and stored_owned.size() == 3, "the file holds all owned weapons")
	var stored_ranks = file_value("progression", "card_ranks", {})
	verify(int(stored_ranks.get(String(Cards.SHARPENED_EDGE), 0)) == 2 and int(stored_ranks.get(String(Cards.VEILED_SHADE), 0)) == 2 and int(stored_ranks.get(String(Cards.PHANTOM_TRAIL), 0)) == 1, "the file holds card ranks")

	var q := reload_save()
	verify(q.marks == 315 and q.level == 8 and q.xp == 612, "Marks, level and XP load back")
	verify(q.cleared_zones == [1, 2] and q.unlocked_zone() == 3 and not q.climb_complete(), "cleared zones load back and open zone 3")
	verify(q.cards_owned == [Cards.SHARPENED_EDGE, Cards.PHANTOM_TRAIL, Cards.VEILED_SHADE], "card order loads back")
	verify(q.card_rank(Cards.SHARPENED_EDGE) == 2 and q.card_rank(Cards.PHANTOM_TRAIL) == 1 and q.card_rank(Cards.VEILED_SHADE) == 2, "card ranks load back")
	verify(q.slot1 == Weapons.FROST_TWINS and q.slot2 == Weapons.GLAIVE_OF_EMBERS and q.active_slot == 2, "slots and the active slot load back")
	verify(q.active_weapon()["archetype"] == Weapons.GLAIVE_OF_EMBERS, "the active weapon is the saved active slot weapon")
	verify(q.owned.size() == 3 and q.armory().size() == 4, "owned weapons load once each plus the starter")
	verify(not q.owns_archetype(Weapons.STARTER), "the starter is not loaded as an archetype")
	var items_ok := true
	for id in [Weapons.SHADOW_KUNAI, Weapons.GLAIVE_OF_EMBERS, Weapons.FROST_TWINS]:
		var before: Dictionary = p.weapon(id)
		var after: Dictionary = q.weapon(id)
		if before.is_empty() or after.is_empty():
			items_ok = false
			continue
		if before["archetype"] != after["archetype"] or before["source"] != after["source"] or int(before["origin_zone"]) != int(after["origin_zone"]):
			items_ok = false
		if before["roll"] != after["roll"] or before["buffs"] != after["buffs"]:
			items_ok = false
	verify(items_ok, "weapon roll, buffs, source and origin zone load back exactly")
	verify(q.weapon(Weapons.GLAIVE_OF_EMBERS)["source"] == "shop" and int(q.weapon(Weapons.GLAIVE_OF_EMBERS)["origin_zone"]) == 2, "a shop weapon keeps its source and origin zone")
	verify(q.weapon(Weapons.SHADOW_KUNAI)["source"] == "drop" and int(q.weapon(Weapons.SHADOW_KUNAI)["origin_zone"]) == 1, "a drop weapon keeps its source and origin zone")
	# Saving the reloaded climb gives the same data.
	var before_dict := q.to_dict()
	SaveData.store_progression(q)
	var again := reload_save()
	verify(saved_equal(again.to_dict(), before_dict), "a reload and save cycle keeps the same saved data")


func test_settings_and_records():
	start_fresh()
	SaveData.set_volume(0.5)
	SaveData.set_fullscreen(true)
	SaveData.record_run(true, 5, 20.0, 40)
	var p := SaveData.get_progression()
	p.marks = 150
	p.level = 4
	p.xp = 205
	p.mark_cleared(1)
	p.set_card(Cards.SWIFT_SOLES, 2)
	p.add_weapon(make_item(Weapons.ALLEY_KNIVES, 44, "C", "shop", 1))
	verify(SaveData.store_progression(p), "the climb saves next to settings and records")

	var q := reload_save()
	verify(absf(SaveData.master_volume - 0.5) < 0.001 and SaveData.fullscreen, "settings still load with a saved climb")
	verify(SaveData.runs == 1 and SaveData.clears == 1 and SaveData.best_kills == 5 and absf(SaveData.best_time - 20.0) < 0.001 and SaveData.best_essence == 40, "records still load with a saved climb")
	verify(q.marks == 150 and q.level == 4 and q.xp == 205 and q.cleared_zones == [1], "the climb loads with settings and records")
	verify(q.card_rank(Cards.SWIFT_SOLES) == 2 and q.slot2 == Weapons.ALLEY_KNIVES, "cards and slots load with settings and records")
	verify(q.weapon(Weapons.ALLEY_KNIVES)["source"] == "shop" and int(q.weapon(Weapons.ALLEY_KNIVES)["origin_zone"]) == 1, "the shop weapon keeps its source and zone")

	# A later settings change must keep the climb in the file.
	SaveData.set_volume(0.6)
	var r := reload_save()
	verify(absf(SaveData.master_volume - 0.6) < 0.001, "a later volume change saves")
	verify(r.marks == 150 and r.card_rank(Cards.SWIFT_SOLES) == 2 and r.slot2 == Weapons.ALLEY_KNIVES, "a later settings save keeps the climb")


func test_validation():
	var kunai := make_item(Weapons.SHADOW_KUNAI, 1, "C", "drop", 1)
	var glaive := make_item(Weapons.GLAIVE_OF_EMBERS, 2, "A", "drop", 2)
	var bad := {
		"marks": -40,
		"level": 99,
		"xp": -10,
		"cleared_zones": [0, 3, 9, 3, 1],
		"owned": [Weapons.serialize(kunai), Weapons.serialize(kunai), Weapons.serialize(Weapons.starter_item()), {"archetype": "bogus"}, Weapons.serialize(glaive)],
		"slot1": "not-owned",
		"slot2": String(Weapons.GLAIVE_OF_EMBERS),
		"active_slot": 9,
		"cards_owned": [String(Cards.SHARPENED_EDGE), String(Cards.SHARPENED_EDGE), "not-a-card", String(Cards.PHANTOM_TRAIL), String(Cards.VEILED_SHADE)],
		"card_ranks": {
			String(Cards.SHARPENED_EDGE): 9,
			String(Cards.PHANTOM_TRAIL): 0,
			String(Cards.VEILED_SHADE): -3,
			"not-a-card": 2,
			String(Cards.SWIFT_SOLES): 2,
		},
	}
	var p := Progression.from_dict(bad)
	verify(p.marks == 0 and p.level == 13 and p.xp == 0, "bad Marks, level and XP clamp to legal values")
	verify(p.cleared_zones == [1, 3] and p.unlocked_zone() == 2 and not p.climb_complete(), "bad and duplicate zones are dropped")
	verify(p.owned.size() == 2 and p.owns_archetype(Weapons.SHADOW_KUNAI) and p.owns_archetype(Weapons.GLAIVE_OF_EMBERS), "unknown, starter and duplicate weapons are dropped")
	verify(p.slot1 == Progression.SLOT_EMPTY and p.slot2 == Weapons.GLAIVE_OF_EMBERS, "an unowned slot weapon is dropped")
	verify(p.active_slot == 2, "an empty active slot moves to the other filled slot")
	verify(p.cards_owned == [Cards.SHARPENED_EDGE, Cards.PHANTOM_TRAIL, Cards.VEILED_SHADE], "duplicate and unknown cards are dropped")
	verify(p.card_rank(Cards.SHARPENED_EDGE) == 2 and p.card_rank(Cards.PHANTOM_TRAIL) == 1 and p.card_rank(Cards.VEILED_SHADE) == 1, "bad card ranks clamp and missing ranks default to 1")
	verify(not p.card_ranks.has(Cards.SWIFT_SOLES), "a rank for an unowned card is ignored")

	# Same weapon in both slots and both slots empty.
	var both := Progression.from_dict({
		"owned": [Weapons.serialize(kunai)],
		"slot1": String(Weapons.SHADOW_KUNAI),
		"slot2": String(Weapons.SHADOW_KUNAI),
		"active_slot": 2,
	})
	verify(both.slot1 == Weapons.SHADOW_KUNAI and both.slot2 == Progression.SLOT_EMPTY and both.active_slot == 1, "the same weapon cannot sit in both slots and the active slot recovers")
	var empty_slots := Progression.from_dict({"slot1": "", "slot2": "", "active_slot": 2})
	verify(empty_slots.slot1 == Weapons.STARTER and empty_slots.slot2 == Progression.SLOT_EMPTY and empty_slots.active_slot == 1, "both slots empty refills slot 1 with the starter")
	var cap := Progression.from_dict({"owned": [Weapons.serialize(kunai), Weapons.serialize(kunai), Weapons.serialize(kunai)]})
	verify(cap.owned.size() == 1, "duplicate archetypes are capped on load")

	# JSON round trip of the saved shape.
	var p2 := Progression.new()
	p2.marks = 42
	p2.level = 6
	p2.xp = 400
	p2.mark_cleared(2)
	p2.set_card(Cards.MANA_SHARD, 2)
	p2.set_card(Cards.DOUBLE_BLINK, 1)
	p2.add_weapon(kunai)
	p2.add_weapon(glaive)
	p2.set_active(2)
	var parsed = JSON.parse_string(JSON.stringify(p2.to_dict()))
	var back := Progression.from_dict(parsed)
	verify(saved_equal(back.to_dict(), p2.to_dict()), "the saved dictionary survives JSON")


func test_old_save_without_progression():
	remove_file()
	var file := ConfigFile.new()
	file.set_value("settings", "volume", 0.3)
	file.set_value("settings", "fullscreen", false)
	file.set_value("records", "runs", 2)
	file.set_value("records", "clears", 1)
	file.set_value("records", "best_time", 12.5)
	file.set_value("records", "best_kills", 4)
	file.set_value("records", "best_essence", 80)
	verify(file.save(TEST_PATH) == OK, "an old-style save file is written")
	SaveData.path = TEST_PATH
	SaveData.loaded = false
	SaveData.load_save()
	verify(absf(SaveData.master_volume - 0.3) < 0.001 and not SaveData.fullscreen, "an old save keeps its settings")
	verify(SaveData.runs == 2 and SaveData.clears == 1 and absf(SaveData.best_time - 12.5) < 0.001 and SaveData.best_kills == 4 and SaveData.best_essence == 80, "an old save keeps its records")
	var p := SaveData.progression
	verify(p != null and p.marks == 0 and p.level == 1 and p.xp == 0, "an old save loads a fresh climb")
	verify(p.owned.is_empty() and p.cards_owned.is_empty() and p.cleared_zones.is_empty() and p.slot1 == Weapons.STARTER and p.active_slot == 1, "an old save starts with the starter in slot 1 and no cards")
