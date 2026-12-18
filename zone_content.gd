class_name ZoneContent
extends RefCounted

## What differs between the four zones: the waves that arrive, the boss that ends
## them and where it walks in. Everything else about a zone lives where it always
## did — `Stage.ELEMENT_BY_ZONE`, `ZONE_HAZARD`, `HUSKS_BY_ZONE`,
## `CORRUPTED_BY_ZONE` and the `ZoneCurve` rows.
##
## Zone 1 is the authored set and must not drift: its row is exactly the waves the
## design notes wrote, so a run in zone 1 plays as it always has.
##
## Zones 2 to 4 are transcribed from `huntix-legacy/docs/zones/*.md`, which names
## bodies this build does not have yet. Until they exist, each is carried by the
## closest body the game has, and the mapping is written down here rather than
## guessed at each call site:
##
## - Ruin Den: Rubble Shard is the melee grunt, Debris Caster the ranged body and
##   Foundation Block the bruiser. Direct maps, no stand-ins.
## - Shadow Core: Shade Wisp is the melee grunt. Lumen Hound is carried by the
##   grunt too, being mobile pressure that circles; Null Choir is carried by the
##   ranged body, being the one that projects across the floor. Two real bodies are
##   still owed here.
## - Thunder Spire: Surge Runner is the grunt, Storm Caster the ranged body and
##   Thunder Hulk the bruiser. Direct maps.
##
## A zone whose boss is empty falls back to `Stage.BOSS_SCENE`, which is VRAEL:
## ZARTH, KIBAD and THYXIS are designed in the legacy zone files and not built, so
## the plumbing for a per-zone boss exists and the content does not.

## Zone rows. `name` is what a player would read, `waves` the kinds that arrive in
## order, `boss` a scene path or empty to fall back, and `boss_spawn` a point or
## null to fall back. `total` is summed from the waves by `kill_total`, never
## written by hand.
const ZONES := {
	1: {
		"name": "City Breach",
		"waves": [
			[&"grunt", &"grunt", &"grunt", &"grunt"],
			[&"grunt", &"grunt", &"grunt", &"ranged"],
			[&"grunt", &"grunt", &"bruiser"],
		],
		"boss": "res://vrael.tscn",
		"boss_spawn": Vector3(11.2, 0.0, -0.6),
	},
	2: {
		"name": "Ruin Den",
		"waves": [
			[&"grunt", &"grunt", &"grunt", &"ranged", &"ranged"],
			[&"bruiser", &"bruiser"],
			[&"grunt", &"grunt", &"grunt", &"grunt", &"bruiser", &"ranged"],
		],
		"boss": "",
		"boss_spawn": Vector3(11.2, 0.0, -0.6),
	},
	3: {
		"name": "Shadow Core",
		"waves": [
			[&"grunt", &"grunt", &"grunt", &"grunt", &"grunt"],
			[&"grunt", &"grunt", &"grunt", &"grunt"],
			[&"ranged", &"ranged", &"grunt", &"grunt"],
		],
		"boss": "",
		"boss_spawn": Vector3(11.2, 0.0, -0.6),
	},
	4: {
		"name": "Thunder Spire",
		"waves": [
			[&"grunt", &"grunt", &"grunt", &"grunt", &"ranged", &"ranged"],
			[&"bruiser", &"bruiser", &"bruiser"],
			[&"bruiser", &"bruiser", &"ranged", &"ranged", &"ranged", &"grunt"],
		],
		"boss": "",
		"boss_spawn": Vector3(11.2, 0.0, -0.6),
	},
}


## Row for `zone`, or zone 1's row when the number is unknown.
static func row(zone: int) -> Dictionary:
	return ZONES.get(zone, ZONES[1])


## Waves of `zone`, in order. Each wave is a list of body kinds.
static func waves_for(zone: int) -> Array:
	return row(zone)["waves"]


## Player-facing name of `zone`.
static func name_for(zone: int) -> String:
	return str(row(zone)["name"])


## Boss scene of `zone`, or null when its own boss is not built yet — the caller
## falls back to `Stage.BOSS_SCENE`.
static func boss_scene_for(zone: int) -> PackedScene:
	var path := str(row(zone).get("boss", ""))
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	return load(path) as PackedScene


## Where the boss of `zone` walks in, or null when it uses the shared spawn.
static func boss_spawn_for(zone: int) -> Variant:
	return row(zone).get("boss_spawn")


## Kills a zone asks for: every body in its waves, plus `husks` added to each of
## them, plus the boss.
static func kill_total(zone: int, husks: int) -> int:
	var bodies := 0
	var waves: Array = waves_for(zone)
	for wave in waves:
		bodies += wave.size() + husks
	return bodies + 1
