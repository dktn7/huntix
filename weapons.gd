class_name Weapons
extends RefCounted

## Weapon archetypes, random rolls, buffs and effective stats.
## See docs/stage-01/zone-progression.md for the source table.
## The starting weapon Twin Curved Daggers has no roll and is not one of the
## 12 archetypes. A rolled item is a plain Dictionary:
##   {"archetype": StringName, "roll": {"light": float, "heavy": float,
##    "light_cd": float, "heavy_cd": float}, "buffs": {StringName: float},
##    "source": String, "origin_zone": int}
## Roll values are percent offsets rounded to 0.1 (for example -2.7 means
## -2.7%). Buff values are rounded by their own buff table (`decimals`).

const STARTER := &"twin-curved-daggers"
const SHADOW_KUNAI := &"shadow-kunai"
const WATCHMANS_HAMMER := &"watchmans-hammer"
const ALLEY_KNIVES := &"alley-knives"
const CINDER_AXES := &"cinder-axes"
const SMOKE_NEEDLES := &"smoke-needles"
const GLAIVE_OF_EMBERS := &"glaive-of-embers"
const FROST_TWINS := &"frost-twins"
const GLACIAL_MAUL := &"glacial-maul"
const RIME_FANGS := &"rime-fangs"
const VOID_REAPERS := &"void-reapers"
const PHASE_EDGE := &"phase-edge"
const NIGHTFALL_CLEAVER := &"nightfall-cleaver"

## Attack base reach values, same as `Attack`.
const BASE_LIGHT_REACH := 1.9
const BASE_HEAVY_REACH := 2.4
## Flat BLADES upgrade bonuses per level, same as `Upgrades`.
const BLADE_LIGHT_BONUS := 4.0
const BLADE_HEAVY_BONUS := 8.0
## Lowest cooldown allowed after buffs.
const MIN_COOLDOWN := 0.1
## Lowest Shadow Clone cooldown allowed after Veiled.
const MIN_CLONE_COOLDOWN := 1.0

## Random stat roll spread per tier, as a fraction (0.04 = +/-4%).
const TIER_ROLL := {1: 0.04, 2: 0.06, 3: 0.08, 4: 0.10}
## Buff count per tier: [lowest, highest].
const TIER_BUFFS := {1: [1, 1], 2: [1, 2], 3: [2, 2], 4: [2, 3]}
## Shop price per tier in Marks.
const TIER_PRICE := {1: 40, 2: 80, 3: 140, 4: 220}
## Buff value floors by boss rank. 0.6 on S is the top 40% of every range.
const RANK_BUFF_FLOOR := {"C": 0.0, "B": 0.2, "A": 0.4, "S": 0.6}
## Top-tier chance by boss rank. The rest goes to even lower tiers.
const RANK_TOP_CHANCE := {"S": 0.7, "A": 0.5, "B": 0.3, "C": 0.15}

## Buff ids.
const KEEN := &"keen"
const WEIGHTED := &"weighted"
const QUICK := &"quick"
const DRIVEN := &"driven"
const SIPHONING := &"siphoning"
const LONG_REACH := &"long-reach"
const UMBRAL := &"umbral"
const VEILED := &"veiled"
const VITAL := &"vital"
## Buff table. `min` and `max` are magnitudes. `sign` gives the direction, so
## Quick 3 to 8 with sign -1 rolls between -8% and -3% cooldown. `floor` 0.6
## gives the strongest 40% of the range.
const BUFFS := {
	KEEN: {"name": "Keen", "min": 4.0, "max": 10.0, "sign": 1.0, "decimals": 1},
	WEIGHTED: {"name": "Weighted", "min": 5.0, "max": 12.0, "sign": 1.0, "decimals": 1},
	QUICK: {"name": "Quick", "min": 3.0, "max": 8.0, "sign": -1.0, "decimals": 1},
	DRIVEN: {"name": "Driven", "min": 3.0, "max": 8.0, "sign": -1.0, "decimals": 1},
	SIPHONING: {"name": "Siphoning", "min": 1.0, "max": 4.0, "sign": 1.0, "decimals": 0},
	LONG_REACH: {"name": "Long Reach", "min": 5.0, "max": 12.0, "sign": 1.0, "decimals": 1},
	UMBRAL: {"name": "Umbral", "min": 4.0, "max": 10.0, "sign": 1.0, "decimals": 0},
	VEILED: {"name": "Veiled", "min": 0.3, "max": 0.8, "sign": -1.0, "decimals": 1},
	VITAL: {"name": "Vital", "min": 10.0, "max": 25.0, "sign": 1.0, "decimals": 0},
}
## Every archetype row. `tier` 0 is the starting weapon. Reach multipliers are
## traits. `max_hp` is a flat health change (Void Reapers).
const ARCHETYPES := {
	STARTER: {"name": "Twin Curved Daggers", "tier": 0, "zone": 0, "price": 0,
		"light": 12.0, "heavy": 26.0, "light_cd": 0.32, "heavy_cd": 0.85,
		"mana": 5.0, "light_reach": 1.0, "heavy_reach": 1.0, "max_hp": 0.0,
		"sprite": "res://art/weapons/twin-curved-daggers.png"},
	SHADOW_KUNAI: {"name": "Shadow Kunai", "tier": 1, "zone": 1, "price": 40,
		"light": 13.0, "heavy": 24.0, "light_cd": 0.30, "heavy_cd": 0.85,
		"mana": 5.0, "light_reach": 1.0, "heavy_reach": 1.0, "max_hp": 0.0,
		"sprite": "res://art/weapons/shadow-kunai.png"},
	WATCHMANS_HAMMER: {"name": "Watchman's Hammer", "tier": 1, "zone": 1, "price": 40,
		"light": 10.0, "heavy": 30.0, "light_cd": 0.32, "heavy_cd": 0.95,
		"mana": 5.0, "light_reach": 1.0, "heavy_reach": 1.1, "max_hp": 0.0,
		"sprite": "res://art/weapons/watchmans-hammer.png"},
	ALLEY_KNIVES: {"name": "Alley Knives", "tier": 1, "zone": 1, "price": 40,
		"light": 11.0, "heavy": 25.0, "light_cd": 0.30, "heavy_cd": 0.85,
		"mana": 8.0, "light_reach": 1.0, "heavy_reach": 1.0, "max_hp": 0.0,
		"sprite": "res://art/weapons/alley-knives.png"},
	CINDER_AXES: {"name": "Cinder Axes", "tier": 2, "zone": 2, "price": 80,
		"light": 14.0, "heavy": 28.0, "light_cd": 0.34, "heavy_cd": 0.95,
		"mana": 5.0, "light_reach": 1.0, "heavy_reach": 1.0, "max_hp": 0.0,
		"sprite": "res://art/weapons/cinder-axes.png"},
	SMOKE_NEEDLES: {"name": "Smoke Needles", "tier": 2, "zone": 2, "price": 80,
		"light": 11.0, "heavy": 22.0, "light_cd": 0.24, "heavy_cd": 0.85,
		"mana": 5.0, "light_reach": 0.9, "heavy_reach": 1.0, "max_hp": 0.0,
		"sprite": "res://art/weapons/smoke-needles.png"},
	GLAIVE_OF_EMBERS: {"name": "Glaive of Embers", "tier": 2, "zone": 2, "price": 80,
		"light": 12.0, "heavy": 29.0, "light_cd": 0.32, "heavy_cd": 0.90,
		"mana": 5.0, "light_reach": 1.0, "heavy_reach": 1.1, "max_hp": 0.0,
		"sprite": "res://art/weapons/glaive-of-embers.png"},
	FROST_TWINS: {"name": "Frost Twins", "tier": 3, "zone": 3, "price": 140,
		"light": 11.0, "heavy": 25.0, "light_cd": 0.32, "heavy_cd": 0.85,
		"mana": 10.0, "light_reach": 1.0, "heavy_reach": 1.0, "max_hp": 0.0,
		"sprite": "res://art/weapons/frost-twins.png"},
	GLACIAL_MAUL: {"name": "Glacial Maul", "tier": 3, "zone": 3, "price": 140,
		"light": 9.0, "heavy": 34.0, "light_cd": 0.36, "heavy_cd": 1.05,
		"mana": 5.0, "light_reach": 1.0, "heavy_reach": 1.1, "max_hp": 0.0,
		"sprite": "res://art/weapons/glacial-maul.png"},
	RIME_FANGS: {"name": "Rime Fangs", "tier": 3, "zone": 3, "price": 140,
		"light": 14.0, "heavy": 23.0, "light_cd": 0.29, "heavy_cd": 0.85,
		"mana": 5.0, "light_reach": 1.0, "heavy_reach": 1.0, "max_hp": 0.0,
		"sprite": "res://art/weapons/rime-fangs.png"},
	VOID_REAPERS: {"name": "Void Reapers", "tier": 4, "zone": 4, "price": 220,
		"light": 16.0, "heavy": 30.0, "light_cd": 0.35, "heavy_cd": 0.95,
		"mana": 5.0, "light_reach": 1.0, "heavy_reach": 1.0, "max_hp": -15.0,
		"sprite": "res://art/weapons/void-reapers.png"},
	PHASE_EDGE: {"name": "Phase Edge", "tier": 4, "zone": 4, "price": 220,
		"light": 13.0, "heavy": 28.0, "light_cd": 0.26, "heavy_cd": 0.90,
		"mana": 5.0, "light_reach": 0.9, "heavy_reach": 1.0, "max_hp": 0.0,
		"sprite": "res://art/weapons/phase-edge.png"},
	NIGHTFALL_CLEAVER: {"name": "Nightfall Cleaver", "tier": 4, "zone": 4, "price": 220,
		"light": 11.0, "heavy": 38.0, "light_cd": 0.34, "heavy_cd": 1.10,
		"mana": 5.0, "light_reach": 1.0, "heavy_reach": 1.1, "max_hp": 0.0,
		"sprite": "res://art/weapons/nightfall-cleaver.png"},
}
## The 12 drop and shop archetypes in tier order.
const IDS: Array[StringName] = [
	SHADOW_KUNAI, WATCHMANS_HAMMER, ALLEY_KNIVES,
	CINDER_AXES, SMOKE_NEEDLES, GLAIVE_OF_EMBERS,
	FROST_TWINS, GLACIAL_MAUL, RIME_FANGS,
	VOID_REAPERS, PHASE_EDGE, NIGHTFALL_CLEAVER,
]
## All buff ids in draw order.
const BUFF_IDS: Array[StringName] = [
	KEEN, WEIGHTED, QUICK, DRIVEN, SIPHONING, LONG_REACH, UMBRAL, VEILED, VITAL,
]
## Roll keys.
const ROLL_KEYS := ["light", "heavy", "light_cd", "heavy_cd"]


## Row for `id`, or an empty dictionary when unknown.
static func archetype(id: StringName) -> Dictionary:
	return ARCHETYPES.get(id, {})


## True when `id` is the starting weapon.
static func is_starter(id: StringName) -> bool:
	return id == STARTER


## True when `id` is one of the 12 drop and shop archetypes.
static func is_archetype(id: StringName) -> bool:
	return IDS.has(id)


## All archetypes of `tier`, in table order.
static func ids_in_tier(tier: int) -> Array[StringName]:
	var result: Array[StringName] = []
	for id in IDS:
		if int(ARCHETYPES[id]["tier"]) == tier:
			result.append(id)
	return result


## Unrolled starting weapon item. Always owned, never rolled.
static func starter_item() -> Dictionary:
	return {
		"archetype": STARTER,
		"roll": {"light": 0.0, "heavy": 0.0, "light_cd": 0.0, "heavy_cd": 0.0},
		"buffs": {},
		"source": "starter",
		"origin_zone": 0,
	}


## Rolls a buff value for `buff_id`. `floor` 0.0 rolls the full range; 0.6
## rolls the strongest 40% of it.
static func roll_buff_value(buff_id: StringName, floor: float, rng: RandomNumberGenerator) -> float:
	var info: Dictionary = BUFFS.get(buff_id, {})
	if info.is_empty():
		return 0.0
	var low := float(info["min"])
	var high := float(info["max"])
	var f := clampf(floor, 0.0, 1.0)
	var mag := low + (high - low) * lerpf(f, 1.0, rng.randf())
	var value := mag * float(info["sign"])
	if int(info["decimals"]) <= 0:
		return float(roundi(value))
	return snappedf(value, 0.1)


## Rolls a full item for `archetype_id`. `rank` sets the buff floor (C, B, A,
## S). Shop rolls pass `buff_floor_override` 0.0. Unknown or starter ids return
## an empty dictionary.
static func roll_item(archetype_id: StringName, rng: RandomNumberGenerator, rank: String = "C", source: String = "drop", origin_zone: int = 0, buff_floor_override: float = -1.0) -> Dictionary:
	var row: Dictionary = archetype(archetype_id)
	if row.is_empty() or not is_archetype(archetype_id):
		return {}
	var tier := int(row["tier"])
	var spread := float(TIER_ROLL.get(tier, 0.04)) * 100.0
	var roll := {}
	for key in ROLL_KEYS:
		roll[key] = snappedf(rng.randf_range(-spread, spread), 0.1)
	var floor := buff_floor_override if buff_floor_override >= 0.0 else float(RANK_BUFF_FLOOR.get(rank, 0.0))
	var count_range: Array = TIER_BUFFS.get(tier, [1, 1])
	var count := rng.randi_range(int(count_range[0]), int(count_range[1]))
	var pool: Array = BUFF_IDS.duplicate()
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap = pool[i]
		pool[i] = pool[j]
		pool[j] = swap
	var buffs := {}
	for i in count:
		var buff_id: StringName = pool[i]
		buffs[buff_id] = roll_buff_value(buff_id, floor, rng)
	return {
		"archetype": archetype_id,
		"roll": roll,
		"buffs": buffs,
		"source": source,
		"origin_zone": origin_zone,
	}


## Buff value on `item`, or 0.0 when absent.
static func buff(item: Dictionary, buff_id: StringName) -> float:
	return float(item.get("buffs", {}).get(buff_id, 0.0))


## Roll percent on `item` for `key`, or 0.0 when absent.
static func roll_offset(item: Dictionary, key: String) -> float:
	return float(item.get("roll", {}).get(key, 0.0))


## Effective weapon stats after roll, buffs and traits, then `blade_level` flat
## BLADES damage and `damage_mult` (Sharpened Edge). Returns an empty dictionary
## for an unknown archetype.
static func effective(item: Dictionary, blade_level: int = 0, damage_mult: float = 1.0) -> Dictionary:
	var id: StringName = item.get("archetype", &"")
	var row: Dictionary = archetype(id)
	if row.is_empty():
		return {}
	var light_roll := 1.0 + roll_offset(item, "light") / 100.0
	var heavy_roll := 1.0 + roll_offset(item, "heavy") / 100.0
	var light_cd_roll := 1.0 + roll_offset(item, "light_cd") / 100.0
	var heavy_cd_roll := 1.0 + roll_offset(item, "heavy_cd") / 100.0
	var keen := 1.0 + buff(item, KEEN) / 100.0
	var weighted := 1.0 + buff(item, WEIGHTED) / 100.0
	var quick := 1.0 + buff(item, QUICK) / 100.0
	var driven := 1.0 + buff(item, DRIVEN) / 100.0
	var long_reach := 1.0 + buff(item, LONG_REACH) / 100.0
	var light_base := float(row["light"])
	var heavy_base := float(row["heavy"])
	var light_damage := (light_base * light_roll * keen + float(blade_level) * BLADE_LIGHT_BONUS) * damage_mult
	var heavy_damage := (heavy_base * heavy_roll * weighted + float(blade_level) * BLADE_HEAVY_BONUS) * damage_mult
	var light_cooldown := maxf(MIN_COOLDOWN, float(row["light_cd"]) * light_cd_roll * quick)
	var heavy_cooldown := maxf(MIN_COOLDOWN, float(row["heavy_cd"]) * heavy_cd_roll * driven)
	return {
		"light_damage": light_damage,
		"heavy_damage": heavy_damage,
		"light_cooldown": light_cooldown,
		"heavy_cooldown": heavy_cooldown,
		"light_reach": BASE_LIGHT_REACH * float(row["light_reach"]) * long_reach,
		"heavy_reach": BASE_HEAVY_REACH * float(row["heavy_reach"]) * long_reach,
		"mana": float(row["mana"]) + buff(item, SIPHONING),
		"step_bonus": buff(item, UMBRAL),
		"clone_cooldown_delta": buff(item, VEILED),
		"max_hp_delta": float(row["max_hp"]) + buff(item, VITAL),
	}


## Shadow Clone cooldown after Veiled, from the card cooldown `base_cooldown`.
static func clone_cooldown(base_cooldown: float, item: Dictionary) -> float:
	return maxf(MIN_CLONE_COOLDOWN, base_cooldown + buff(item, VEILED))


## Tier of `zone` for a boss drop or shop row, clamped to 1 to 4.
static func zone_tier(zone: int) -> int:
	return clampi(zone, 1, 4)


## Picks a drop tier for `zone` and boss `rank`. Top tier chance comes from
## `RANK_TOP_CHANCE`; the lower tiers share the rest evenly.
static func pick_tier(zone: int, rank: String, rng: RandomNumberGenerator) -> int:
	var top := zone_tier(zone)
	if top <= 1:
		return 1
	var chance := float(RANK_TOP_CHANCE.get(rank, 0.15))
	if rng.randf() < chance:
		return top
	var lower := rng.randi_range(1, top - 1)
	return lower


## Price for a tier row, or 0 when the tier has no price.
static func price_for_tier(tier: int) -> int:
	return int(TIER_PRICE.get(tier, 0))


## Plain JSON-friendly dictionary for saving.
static func serialize(item: Dictionary) -> Dictionary:
	var roll := {}
	for key in ROLL_KEYS:
		roll[key] = float(item.get("roll", {}).get(key, 0.0))
	var buffs := {}
	for buff_id in item.get("buffs", {}).keys():
		buffs[String(buff_id)] = float(item["buffs"][buff_id])
	return {
		"archetype": String(item.get("archetype", STARTER)),
		"roll": roll,
		"buffs": buffs,
		"source": String(item.get("source", "")),
		"origin_zone": int(item.get("origin_zone", 0)),
	}


## Rebuilds an item from `serialize`, or returns an empty dictionary when the
## archetype is unknown.
static func deserialize(data: Dictionary) -> Dictionary:
	var raw := StringName(str(data.get("archetype", "")))
	if archetype(raw).is_empty():
		return {}
	var roll_in: Dictionary = data.get("roll", {})
	var roll := {}
	for key in ROLL_KEYS:
		roll[key] = float(roll_in.get(key, 0.0))
	var buffs_in: Dictionary = data.get("buffs", {})
	var buffs := {}
	for key in buffs_in.keys():
		var buff_id := StringName(str(key))
		if BUFFS.has(buff_id):
			buffs[buff_id] = float(buffs_in[key])
	return {
		"archetype": raw,
		"roll": roll,
		"buffs": buffs,
		"source": String(data.get("source", "")),
		"origin_zone": int(data.get("origin_zone", 0)),
	}
