class_name WorldState
extends RefCounted

## What the hunter's runs have done to the world. A zone is not a place you visit
## and forget: clearing one is recorded, and the portal at the end of it is the
## proof that something above changed.
##
## Kept in `user://world.json`, alongside the run records SaveData already holds,
## so it survives a restart and can be read by anything that wants to show progress.

const PATH := "user://world.json"


static func load_state() -> Dictionary:
	if not FileAccess.file_exists(PATH):
		return {"cleared": {}, "bosses": {}}
	var text := FileAccess.get_file_as_string(PATH)
	var parsed: Variant = JSON.parse_string(text)
	return parsed if parsed is Dictionary else {"cleared": {}, "bosses": {}}


static func save_state(state: Dictionary) -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file == null:
		push_warning("WorldState: could not write " + PATH)
		return
	file.store_string(JSON.stringify(state, "  "))
	file.close()


## Marks a zone cleared and returns the state afterwards. Clearing the same zone
## again counts, because the world is not finished with it either.
static func record_clear(zone: int) -> Dictionary:
	var state := load_state()
	var cleared: Dictionary = state.get("cleared", {})
	var key := str(zone)
	cleared[key] = int(cleared.get(key, 0)) + 1
	state["cleared"] = cleared
	save_state(state)
	return state


## How many times this zone has been cleared. Zero means it never has.
static func clears(zone: int) -> int:
	var cleared: Dictionary = load_state().get("cleared", {})
	return int(cleared.get(str(zone), 0))


## True once any zone has been cleared, for anything that wants to open up.
static func any_cleared() -> bool:
	var cleared: Dictionary = load_state().get("cleared", {})
	for key in cleared:
		if int(cleared[key]) > 0:
			return true
	return false
