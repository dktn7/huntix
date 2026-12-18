class_name SaveData
extends RefCounted

## Local save data for Stage 01: the player's settings (Master volume and
## fullscreen), the best run records (clears, fastest clear, most kills and
## most essence earned in one run) and the climb progression (Marks, owned
## weapons, slots, active slot, level, XP, cards with ranks and cleared zones).
## The data lives in a ConfigFile under `user://`. Headless runs (tests, bots)
## use their own file so they never touch a player's save. Every setter writes
## the file at once.

const DEFAULT_PATH := "user://save.cfg"
const HEADLESS_PATH := "user://save_headless.cfg"
const DEFAULT_VOLUME := 0.8
const VOLUME_STEP := 0.1

static var path := ""
static var loaded := false
static var master_volume := DEFAULT_VOLUME
static var fullscreen := false
static var runs := 0
static var clears := 0
static var best_time := 0.0
static var best_kills := 0
static var best_essence := 0
## Current climb state. Always set after `reset_values()` or `load_save()`.
static var progression: Progression = null


static func default_path() -> String:
	return HEADLESS_PATH if DisplayServer.get_name() == "headless" else DEFAULT_PATH


static func reset_values() -> void:
	master_volume = DEFAULT_VOLUME
	fullscreen = false
	runs = 0
	clears = 0
	best_time = 0.0
	best_kills = 0
	best_essence = 0
	if progression == null:
		progression = Progression.new()
	else:
		progression.new_climb()


static func ensure_loaded() -> void:
	if loaded:
		return
	load_save()


## Reads the save file, or resets the defaults when no file exists yet.
static func load_save() -> void:
	if path == "":
		path = default_path()
	reset_values()
	var file := ConfigFile.new()
	if file.load(path) == OK:
		master_volume = clampf(float(file.get_value("settings", "volume", DEFAULT_VOLUME)), 0.0, 1.0)
		fullscreen = bool(file.get_value("settings", "fullscreen", false))
		runs = maxi(0, int(file.get_value("records", "runs", 0)))
		clears = maxi(0, int(file.get_value("records", "clears", 0)))
		best_time = maxf(0.0, float(file.get_value("records", "best_time", 0.0)))
		best_kills = maxi(0, int(file.get_value("records", "best_kills", 0)))
		best_essence = maxi(0, int(file.get_value("records", "best_essence", 0)))
		if file.has_section("progression"):
			progression.load_dict({
				"marks": file.get_value("progression", "marks", 0),
				"owned": file.get_value("progression", "owned", []),
				"slot1": file.get_value("progression", "slot1", ""),
				"slot2": file.get_value("progression", "slot2", ""),
				"active_slot": file.get_value("progression", "active_slot", 1),
				"level": file.get_value("progression", "level", 1),
				"xp": file.get_value("progression", "xp", 0),
				"cards_owned": file.get_value("progression", "cards_owned", []),
				"card_ranks": file.get_value("progression", "card_ranks", {}),
				"cleared_zones": file.get_value("progression", "cleared_zones", []),
			})
	loaded = true


## Writes the current values to `path`.
static func save() -> bool:
	ensure_loaded()
	if path == "":
		path = default_path()
	var file := ConfigFile.new()
	file.set_value("settings", "volume", master_volume)
	file.set_value("settings", "fullscreen", fullscreen)
	file.set_value("records", "runs", runs)
	file.set_value("records", "clears", clears)
	file.set_value("records", "best_time", best_time)
	file.set_value("records", "best_kills", best_kills)
	file.set_value("records", "best_essence", best_essence)
	if progression == null:
		progression = Progression.new()
	var data := progression.to_dict()
	file.set_value("progression", "marks", data["marks"])
	file.set_value("progression", "owned", data["owned"])
	file.set_value("progression", "slot1", data["slot1"])
	file.set_value("progression", "slot2", data["slot2"])
	file.set_value("progression", "active_slot", data["active_slot"])
	file.set_value("progression", "level", data["level"])
	file.set_value("progression", "xp", data["xp"])
	file.set_value("progression", "cards_owned", data["cards_owned"])
	file.set_value("progression", "card_ranks", data["card_ranks"])
	file.set_value("progression", "cleared_zones", data["cleared_zones"])
	return file.save(path) == OK


## Returns the loaded climb state, loading the save first when needed.
static func get_progression() -> Progression:
	ensure_loaded()
	if progression == null:
		progression = Progression.new()
	return progression


## Replaces the climb state and writes the save file at once. Use on hub entry
## and after every hub change.
static func store_progression(value: Progression) -> bool:
	ensure_loaded()
	if value == null:
		return false
	progression = value
	return save()


## Adds a finished run to the records: every run counts, a clear also updates
## the fastest clear time, and kills and essence update the best of each.
static func record_run(won: bool, kill_count: int, elapsed: float, essence_earned: int) -> bool:
	ensure_loaded()
	runs += 1
	best_kills = maxi(best_kills, maxi(kill_count, 0))
	best_essence = maxi(best_essence, maxi(essence_earned, 0))
	if won:
		clears += 1
		var time := maxf(elapsed, 0.0)
		if best_time <= 0.0 or time < best_time:
			best_time = time
	return save()


static func set_volume(value: float) -> void:
	ensure_loaded()
	master_volume = clampf(snappedf(value, VOLUME_STEP), 0.0, 1.0)
	apply_audio()
	save()


static func set_fullscreen(value: bool) -> void:
	ensure_loaded()
	fullscreen = value
	apply_fullscreen()
	save()


static func apply_settings() -> void:
	ensure_loaded()
	apply_audio()
	apply_fullscreen()


static func apply_audio() -> void:
	var bus := AudioServer.get_bus_index("Master")
	if bus < 0:
		return
	if master_volume <= 0.0001:
		AudioServer.set_bus_mute(bus, true)
		return
	AudioServer.set_bus_mute(bus, false)
	AudioServer.set_bus_volume_db(bus, linear_to_db(clampf(master_volume, 0.0001, 1.0)))


static func apply_fullscreen() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
