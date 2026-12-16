class_name Cards
extends Node

## Level-up cards for one run, adapted from the legacy card screen and
## `ProgressionData`. Stage 01 has two levels that give a pick:
##
## - Level 2: one of three stat cards (Sharpened Edge, Swift Soles, Iron Skin).
## - Level 3: one of three Shadow Step cards (Phantom Trail, Double Blink,
##   Soul Siphon). Shadow Clone unlocks at the same level.
##
## The node sits under `Stage`, next to `Levels`. It listens to `leveled`,
## builds three distinct cards the hunter does not own yet and emits
## `offered`. `CardScreen` shows the offer, pauses the game and calls `pick`.
## A card can be owned once per run; `reset()` clears the cards and puts the
## attack, movement, health and spell modifiers back to their base values.

## A pick opened. `choices` holds three card ids, in screen order.
signal offered(choices: Array, level: int)
## The player picked a card. `id` is the card id.
signal picked(id: StringName, level: int)
## The owned cards or the open offer changed.
signal changed

## Card ids.
const SHARPENED_EDGE := &"stat-sharpened-edge"
const SWIFT_SOLES := &"stat-swift-soles"
const IRON_SKIN := &"stat-iron-skin"
const PHANTOM_TRAIL := &"dabik-phantom-trail"
const DOUBLE_BLINK := &"dabik-double-blink"
const SOUL_SIPHON := &"dabik-soul-siphon"

## Card text and kind. `kind` is the small label at the top of the card.
const CARDS := {
	SHARPENED_EDGE: {
		"name": "Sharpened Edge",
		"kind": "POWER",
		"description": "+12% attack damage this run.",
	},
	SWIFT_SOLES: {
		"name": "Swift Soles",
		"kind": "MOBILITY",
		"description": "+12% movement speed this run.",
	},
	IRON_SKIN: {
		"name": "Iron Skin",
		"kind": "SURVIVAL",
		"description": "+20 max HP and restore 20 HP.",
	},
	PHANTOM_TRAIL: {
		"name": "Phantom Trail",
		"kind": "SPELL MOD",
		"description": "Shadow Step leaves a bleed zone at the landing spot for 2 s. Enemies inside take 6 damage every 0.5 s.",
	},
	DOUBLE_BLINK: {
		"name": "Double Blink",
		"kind": "SPELL MOD",
		"description": "Shadow Step holds two charges. Cast twice before the 3.5 s cooldown starts.",
	},
	SOUL_SIPHON: {
		"name": "Soul Siphon",
		"kind": "SPELL MOD",
		"description": "Each Shadow Step restores 8 HP.",
	},
}
## Cards offered at each level that gives a pick.
const OFFERS := {
	2: [SHARPENED_EDGE, SWIFT_SOLES, IRON_SKIN],
	3: [PHANTOM_TRAIL, DOUBLE_BLINK, SOUL_SIPHON],
}
## Attack damage gain of Sharpened Edge.
const SHARPENED_GAIN := 1.12
## Movement speed gain of Swift Soles.
const SWIFT_GAIN := 1.12
## Maximum and restored health of Iron Skin. The legacy card adds 120 of 900
## base HP (13%); this build uses 20 of 100 for a similar share.
const IRON_GAIN := 20.0

## Card ids owned this run, in pick order.
var owned: Array[StringName] = []
## Cards in the open offer. Empty when no pick is open.
var choices: Array[StringName] = []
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
	reset()


func _on_leveled(level: int) -> void:
	offer_for(level)


## Opens a pick for `level` when the pool has at least one unowned card.
## Returns true when an offer opened.
func offer_for(level: int) -> bool:
	if not OFFERS.has(level):
		return false
	var pool: Array = OFFERS[level]
	var available: Array[StringName] = []
	for id in pool:
		if not owned.has(id):
			available.append(id)
	if available.is_empty():
		return false
	# No duplicate cards in one pick; the pool is the three legacy choices.
	choices = available.slice(0, 3)
	offer_level = level
	offered.emit(choices.duplicate(), level)
	changed.emit()
	return true


## True while a pick is open.
func is_open() -> bool:
	return not choices.is_empty()


## True when `id` was picked this run.
func has(id: StringName) -> bool:
	return owned.has(id)


## Name of `id` for the HUD, card screen and tests.
func title_of(id: StringName) -> String:
	return str(CARDS.get(id, {}).get("name", String(id)))


## Pick-one-of-three label of `id`.
func kind_of(id: StringName) -> String:
	return str(CARDS.get(id, {}).get("kind", ""))


## Effect text of `id`.
func description_of(id: StringName) -> String:
	return str(CARDS.get(id, {}).get("description", ""))


## Picks the card at `index` of the open offer. Returns true when it landed.
func pick(index: int) -> bool:
	if not is_open() or index < 0 or index >= choices.size():
		return false
	var id: StringName = choices[index]
	var level := offer_level
	owned.append(id)
	choices.clear()
	offer_level = 0
	_apply(id)
	picked.emit(id, level)
	changed.emit()
	return true


## Clears the run's cards and restores the base stats and spell behavior.
func reset() -> void:
	owned.clear()
	choices.clear()
	offer_level = 0
	if attack:
		attack.damage_mult = 1.0
	if actor:
		actor.speed_mult = 1.0
	if magic:
		magic.mod_trail = false
		magic.mod_double_blink = false
		magic.mod_siphon = false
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


func _apply(id: StringName) -> void:
	match id:
		SHARPENED_EDGE:
			if attack:
				attack.damage_mult *= SHARPENED_GAIN
		SWIFT_SOLES:
			if actor:
				actor.speed_mult *= SWIFT_GAIN
		IRON_SKIN:
			_apply_iron_skin()
		PHANTOM_TRAIL:
			if magic:
				magic.mod_trail = true
		DOUBLE_BLINK:
			if magic:
				magic.mod_double_blink = true
				magic.step_charges = magic.max_step_charges()
		SOUL_SIPHON:
			if magic:
				magic.mod_siphon = true


func _apply_iron_skin() -> void:
	_bonus_health += IRON_GAIN
	if stage and stage.upgrades:
		# Add the health through `Upgrades`, so a later IRON SKIN buy keeps it.
		stage.upgrades.add_max_health_bonus(IRON_GAIN)
	elif health:
		health.set_max_health(health.max_health + IRON_GAIN)
		health.heal(IRON_GAIN)
