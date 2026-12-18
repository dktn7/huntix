class_name Cards
extends Node

## Level-up cards. The card pool holds 9 cards and each card has rank 1 and
## rank 2, 18 ranks for 12 picks across the climb (see
## docs/stage-01/zone-progression.md).
##
## - Every pick offers up to three different cards the hunter can use at that
##   level: an unowned card at rank 1, or an owned rank 1 card at rank 2.
## - Picking an offered rank 1 card adds it to `owned`. Picking an offered
##   rank 2 card raises that card from rank 1 to rank 2 and applies the stronger
##   effect.
## - Stat cards (from level 1): Sharpened Edge, Swift Soles, Iron Skin, Mana
##   Shard. Shadow Step cards: Phantom Trail, Double Blink, Soul Siphon.
##   Shadow Clone cards (from level 3): Lingering Shade, Veiled Shade.
##
## `Stage` owns the node. It listens to `leveled` and opens `offered`.
## `CardScreen` shows the offer, pauses the game and calls `pick`. `reset()`
## clears the cards and ranks and puts the base stats back.

## A pick opened. `choices` holds up to three card ids, in screen order.
signal offered(choices: Array, level: int)
## The player picked a card. `id` is the card id.
signal picked(id: StringName, level: int)
## The owned cards, their ranks or the open offer changed.
signal changed

## Card ids.
const SHARPENED_EDGE := &"stat-sharpened-edge"
const SWIFT_SOLES := &"stat-swift-soles"
const IRON_SKIN := &"stat-iron-skin"
const PHANTOM_TRAIL := &"dabik-phantom-trail"
const DOUBLE_BLINK := &"dabik-double-blink"
const SOUL_SIPHON := &"dabik-soul-siphon"
const MANA_SHARD := &"stat-mana-shard"
const LINGERING_SHADE := &"dabik-lingering-shade"
const VEILED_SHADE := &"dabik-veiled-shade"

## Card text and kind. `description` is rank 1, `description2` is rank 2.
const CARDS := {
	SHARPENED_EDGE: {
		"name": "Sharpened Edge",
		"kind": "POWER",
		"description": "+12% attack damage this climb.",
		"description2": "+24% attack damage this climb.",
	},
	SWIFT_SOLES: {
		"name": "Swift Soles",
		"kind": "MOBILITY",
		"description": "+12% movement speed this climb.",
		"description2": "+24% movement speed this climb.",
	},
	IRON_SKIN: {
		"name": "Iron Skin",
		"kind": "SURVIVAL",
		"description": "+20 max HP and restore 20 HP.",
		"description2": "+40 max HP and restore 40 HP.",
	},
	PHANTOM_TRAIL: {
		"name": "Phantom Trail",
		"kind": "SPELL MOD",
		"description": "Shadow Step leaves a bleed zone at the landing spot for 2 s. Enemies inside take 6 damage every 0.5 s.",
		"description2": "Shadow Step leaves a bleed zone at the landing spot for 2.5 s. Enemies inside take 9 damage every 0.5 s.",
	},
	DOUBLE_BLINK: {
		"name": "Double Blink",
		"kind": "SPELL MOD",
		"description": "Shadow Step holds two charges. Cast twice before the 3.5 s cooldown starts.",
		"description2": "Shadow Step holds three charges. Cast three times before the 3.5 s cooldown starts.",
	},
	SOUL_SIPHON: {
		"name": "Soul Siphon",
		"kind": "SPELL MOD",
		"description": "Each Shadow Step restores 8 HP.",
		"description2": "Each Shadow Step restores 16 HP.",
	},
	MANA_SHARD: {
		"name": "Mana Shard",
		"kind": "ARCANE",
		"description": "+30 max mana and restore 30 mana.",
		"description2": "+60 max mana and restore 60 mana.",
	},
	LINGERING_SHADE: {
		"name": "Lingering Shade",
		"kind": "SPELL MOD",
		"description": "Shadow Clone taunts for 2 s longer (5 s total).",
		"description2": "Shadow Clone taunts for 4 s longer (7 s total).",
	},
	VEILED_SHADE: {
		"name": "Veiled Shade",
		"kind": "SPELL MOD",
		"description": "Shadow Clone cooldown drops from 9 s to 5 s.",
		"description2": "Shadow Clone cooldown drops from 9 s to 3 s.",
	},
}
## Every card id, in the order used for draws.
const ALL: Array[StringName] = [
	SHARPENED_EDGE, SWIFT_SOLES, IRON_SKIN, MANA_SHARD,
	PHANTOM_TRAIL, DOUBLE_BLINK, SOUL_SIPHON,
	LINGERING_SHADE, VEILED_SHADE,
]
## Cards that only enter the offer pool at this hunter level. Cards not listed
## are available from level 1.
const MIN_LEVEL := {
	LINGERING_SHADE: 3,
	VEILED_SHADE: 3,
}
## Cards shown in one pick.
const OFFER_SIZE := 3
## Highest card rank.
const MAX_RANK := 2
## Attack damage multipliers of Sharpened Edge rank 1 and rank 2.
const SHARPENED_GAIN := 1.12
const SHARPENED_GAIN_2 := 1.24
## Movement speed multipliers of Swift Soles rank 1 and rank 2.
const SWIFT_GAIN := 1.12
const SWIFT_GAIN_2 := 1.24
## Maximum and restored health added per Iron Skin rank (20, then 40 total).
## The legacy card adds 120 of 900 base HP (13%); this build uses 20 of 100.
const IRON_GAIN := 20.0
## Maximum and restored mana added per Mana Shard rank (30, then 60 total).
const MANA_GAIN := 30.0

## Random source for the offer draws. Seeded by `randomize()` at ready.
var rng := RandomNumberGenerator.new()
## Card ids owned this climb, in pick order. Each id appears once.
var owned: Array[StringName] = []
## Card rank by id: 1 or 2. Missing ids are not owned.
var ranks := {}
## Cards in the open offer. Empty when no pick is open.
var choices: Array[StringName] = []
## Rank offered for each card in `choices`, in the same order: 1 or 2.
var choice_ranks: Array[int] = []
## Level of the open offer, 0 when no pick is open.
var offer_level := 0

var stage: Stage
var levels: Levels
var actor: CharacterBody3D
var attack: Attack
var health: Health
var magic: Magic


func _ready() -> void:
	stage = get_parent() as Stage
	levels = get_node_or_null("../Levels") as Levels
	actor = get_node_or_null("../../Dabik") as CharacterBody3D
	if actor:
		attack = actor.get_node_or_null("Attack") as Attack
		health = actor.get_node_or_null("Health") as Health
		magic = actor.get_node_or_null("Magic") as Magic
	if levels:
		levels.leveled.connect(_on_leveled)
	rng.randomize()
	reset()


func _on_leveled(level: int) -> void:
	offer_for(level)


## Opens a pick for `level` with up to three random legal choices. An unowned
## eligible card is offered at rank 1; an owned rank 1 eligible card is offered
## at rank 2. Returns true when an offer opened.
func offer_for(level: int) -> bool:
	var candidate_ids: Array[StringName] = []
	var candidate_ranks: Array[int] = []
	for id in ALL:
		if level < int(MIN_LEVEL.get(id, 1)):
			continue
		var current := rank_of(id)
		if current <= 0:
			candidate_ids.append(id)
			candidate_ranks.append(1)
		elif current < MAX_RANK:
			candidate_ids.append(id)
			candidate_ranks.append(current + 1)
	if candidate_ids.is_empty():
		return false
	# Fisher-Yates with the node's own generator, so a seed repeats a draw
	# without touching the global RNG. The ids and their ranks swap together.
	for i in range(candidate_ids.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap_id: StringName = candidate_ids[i]
		candidate_ids[i] = candidate_ids[j]
		candidate_ids[j] = swap_id
		var swap_rank: int = candidate_ranks[i]
		candidate_ranks[i] = candidate_ranks[j]
		candidate_ranks[j] = swap_rank
	var take := mini(OFFER_SIZE, candidate_ids.size())
	choices = candidate_ids.slice(0, take)
	choice_ranks = candidate_ranks.slice(0, take)
	offer_level = level
	offered.emit(choices.duplicate(), level)
	changed.emit()
	return true


## True while a pick is open.
func is_open() -> bool:
	return not choices.is_empty()


## True when `id` was picked at least at rank 1.
func has(id: StringName) -> bool:
	return owned.has(id)


## Rank of `id`: 0 when not owned, 1 or 2 when owned.
func rank_of(id: StringName) -> int:
	return int(ranks.get(id, 0))


## Rank offered at `index` of the open offer. Defaults to 1.
func choice_rank(index: int) -> int:
	if index < 0 or index >= choice_ranks.size():
		return 1
	return choice_ranks[index]


## Name of `id` for the HUD, card screen and tests.
func title_of(id: StringName) -> String:
	return str(CARDS.get(id, {}).get("name", String(id)))


## Pick-one-of-three label of `id`.
func kind_of(id: StringName) -> String:
	return str(CARDS.get(id, {}).get("kind", ""))


## Effect text of `id`. `rank` selects the rank text; 0 uses the owned rank
## (or rank 1 when not owned).
func description_of(id: StringName, rank: int = 0) -> String:
	var use_rank := rank
	if use_rank <= 0:
		use_rank = maxi(rank_of(id), 1)
	var info: Dictionary = CARDS.get(id, {})
	if use_rank >= 2:
		return str(info.get("description2", info.get("description", "")))
	return str(info.get("description", ""))


## Picks the card at `index` of the open offer. A rank 1 choice adds a new
## card; a rank 2 choice upgrades an owned rank 1 card. Returns true when the
## pick landed.
func pick(index: int) -> bool:
	if not is_open() or index < 0 or index >= choices.size():
		return false
	var id: StringName = choices[index]
	var rank := choice_rank(index)
	var current := rank_of(id)
	if current == 0:
		if rank != 1:
			return false
		owned.append(id)
		ranks[id] = 1
	elif current < MAX_RANK:
		if rank != current + 1:
			return false
		ranks[id] = rank
	else:
		return false
	var level := offer_level
	choices.clear()
	choice_ranks.clear()
	offer_level = 0
	_apply(id, rank)
	picked.emit(id, level)
	changed.emit()
	return true


## Clears the climb's cards and ranks and restores the base stats and spells.
func reset() -> void:
	owned.clear()
	ranks.clear()
	choices.clear()
	choice_ranks.clear()
	offer_level = 0
	if attack:
		attack.damage_mult = 1.0
	if actor:
		actor.speed_mult = 1.0
	if magic:
		magic.mod_trail = false
		magic.mod_double_blink = false
		magic.mod_double_blink_rank2 = false
		magic.mod_siphon = false
		magic.mod_clone_long = false
		magic.mod_clone_fast = false
		magic.trail_damage = 6.0
		magic.trail_duration = 2.0
		magic.siphon_heal = Magic.SIPHON_HEAL
		magic.clone_long_bonus = Magic.CLONE_LONG_BONUS
		magic.clone_fast_cooldown = Magic.CLONE_FAST_COOLDOWN
		magic.bonus_mana = 0.0
		magic.step_charges = magic.max_step_charges()
	if stage and stage.upgrades:
		stage.upgrades.bonus_health = 0.0
		if stage.upgrades.health:
			stage.upgrades.call("_apply")
	elif health:
		health.set_max_health(health.max_health - _bonus_health)
	_bonus_health = 0.0
	changed.emit()


var _bonus_health := 0.0


func _apply(id: StringName, rank: int) -> void:
	match id:
		SHARPENED_EDGE:
			if attack:
				if rank >= 2:
					attack.damage_mult *= SHARPENED_GAIN_2 / SHARPENED_GAIN
				else:
					attack.damage_mult *= SHARPENED_GAIN
		SWIFT_SOLES:
			if actor:
				if rank >= 2:
					actor.speed_mult *= SWIFT_GAIN_2 / SWIFT_GAIN
				else:
					actor.speed_mult *= SWIFT_GAIN
		IRON_SKIN:
			_apply_iron_skin(IRON_GAIN)
		PHANTOM_TRAIL:
			if magic:
				magic.mod_trail = true
				magic.trail_damage = 9.0 if rank >= 2 else 6.0
				magic.trail_duration = 2.5 if rank >= 2 else 2.0
		DOUBLE_BLINK:
			if magic:
				magic.mod_double_blink = true
				if rank >= 2:
					magic.mod_double_blink_rank2 = true
				magic.step_charges = magic.max_step_charges()
		SOUL_SIPHON:
			if magic:
				magic.mod_siphon = true
				magic.siphon_heal = 16.0 if rank >= 2 else 8.0
		MANA_SHARD:
			if magic:
				magic.add_max_mana_bonus(MANA_GAIN)
		LINGERING_SHADE:
			if magic:
				magic.mod_clone_long = true
				magic.clone_long_bonus = 4.0 if rank >= 2 else 2.0
		VEILED_SHADE:
			if magic:
				magic.mod_clone_fast = true
				magic.clone_fast_cooldown = 3.0 if rank >= 2 else 5.0


func _apply_iron_skin(amount: float) -> void:
	_bonus_health += amount
	if stage and stage.upgrades:
		# Add the health through `Upgrades`, so a later IRON SKIN buy keeps it.
		stage.upgrades.add_max_health_bonus(amount)
	elif health:
		health.set_max_health(health.max_health + amount)
		health.heal(amount)
