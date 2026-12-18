class_name Upgrades
extends Node

## Spends the essence of a run on upgrades for the player. It expects an
## `Essence` sibling and the player at `../../Dabik` with an `Attack` child
## named "Attack" and a `Health` child named "Health"; each missing piece just
## turns off the part that needs it.
##
## Two upgrades exist. BLADES raises the light and heavy attack damage of the
## player. IRON SKIN raises the maximum health and adds the same amount to the
## current health. Each has five levels and costs 20, 25, 30, 30 and 30 essence
## (135 for a full track, the full wave clear of Stage 01). Keys 1 and 2 buy
## them during a running stage. `reset()` restores the base values and clears
## the levels, so every run starts fresh.

## An upgrade was bought. `level` is the new level, 1-based.
signal bought(id: StringName, level: int)
## A level or an affordability changed.
signal changed

## Upgrade ids, in hint and key order. Key 1 is the first, key 2 the second.
const IDS: Array[StringName] = [&"blades", &"iron"]
## Short titles shown in the HUD.
const TITLES := {&"blades": "BLADES", &"iron": "IRON SKIN"}
## Price of level 1. Kept for callers that only need the starting price.
const BASE_COST := 20
## Price of each level, in order. The sum is 135, the wave essence of one run.
const COSTS: Array[int] = [20, 25, 30, 30, 30]
## Highest level of each upgrade.
const MAX_LEVEL := 5
## Light attack damage added by each BLADES level.
const BLADE_LIGHT_BONUS := 4.0
## Heavy attack damage added by each BLADES level.
const BLADE_HEAVY_BONUS := 8.0
## Maximum health added by each IRON SKIN level.
const IRON_HEALTH_BONUS := 25.0

## Wallet the upgrades spend from.
var essence: Essence
## Player attack whose damage the upgrades raise.
var attack: Attack
## Player health whose maximum the upgrades raise.
var health: Health
## Flat maximum-health bonus from level-up cards (Iron Skin).
var bonus_health: float = 0.0
## Maximum-health change from the active weapon: trait (Void Reapers -15)
## plus Vital.
var weapon_hp_delta: float = 0.0
## Current level of each upgrade id. Starts at zero.
var levels := {}

var _base_health := 0.0


func _ready() -> void:
	essence = get_node_or_null("../Essence") as Essence
	attack = get_node_or_null("../../Dabik/Attack") as Attack
	health = get_node_or_null("../../Dabik/Health") as Health
	if health:
		_base_health = health.max_health
	reset()


## Sets the active weapon and recomputes maximum health. BLADES damage is
## applied on `Attack` itself, so flat BLADES stays after the weapon roll and
## buffs and before the Sharpened Edge card.
func set_weapon(item: Dictionary) -> void:
	var stats := Weapons.effective(item)
	if stats.is_empty():
		stats = Weapons.effective(Weapons.starter_item())
	weapon_hp_delta = float(stats["max_hp_delta"])
	_apply()


func _unhandled_input(event: InputEvent) -> void:
	var key_event := event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	var code := key_event.physical_keycode if key_event.physical_keycode != KEY_NONE else key_event.keycode
	if code == KEY_1 or code == KEY_KP_1:
		buy(IDS[0])
	elif code == KEY_2 or code == KEY_KP_2:
		buy(IDS[1])


## Current level of `id`, 0 when it was never bought.
func level_of(id: StringName) -> int:
	return int(levels.get(id, 0))


## Price of the next level, or -1 when `id` is unknown or already at the top.
func cost_of(id: StringName) -> int:
	if not IDS.has(id):
		return -1
	var level := level_of(id)
	if level >= MAX_LEVEL:
		return -1
	return COSTS[level]


## Title shown in the HUD.
func title_of(id: StringName) -> String:
	return str(TITLES.get(id, String(id)))


## True when the next level exists and the wallet covers it.
func can_buy(id: StringName) -> bool:
	var cost := cost_of(id)
	return cost >= 0 and essence != null and essence.can_afford(cost)


## Buys the next level of `id`. Returns true when it was bought. It fails when
## the id is unknown, the upgrade is at the top, the wallet is short or the
## stage is not running.
func buy(id: StringName) -> bool:
	var cost := cost_of(id)
	if cost < 0 or essence == null or not _running():
		return false
	if not essence.spend(cost):
		return false
	levels[id] = level_of(id) + 1
	_apply()
	bought.emit(id, level_of(id))
	changed.emit()
	return true


## Adds a flat maximum-health bonus from a level-up card and raises current
## health by the same amount.
func add_max_health_bonus(amount: float) -> void:
	if amount <= 0.0:
		return
	bonus_health += amount
	_apply()


## Sets every level back to zero and restores the base attack damage and
## maximum health. Current health is clamped to the restored maximum.
func reset() -> void:
	for id in IDS:
		levels[id] = 0
	bonus_health = 0.0
	if attack:
		attack.set_blade_level(0)
	if health:
		health.set_max_health(_base_health + weapon_hp_delta)
	changed.emit()


func _apply() -> void:
	if attack:
		attack.set_blade_level(level_of(&"blades"))
	if health:
		var before := health.max_health
		health.set_max_health(_base_health + IRON_HEALTH_BONUS * level_of(&"iron") + bonus_health + weapon_hp_delta)
		var gained := health.max_health - before
		if gained > 0.0:
			health.heal(gained)


func _running() -> bool:
	# The parent is `Stage`; read its state by name so the two scripts do not
	# depend on each other as classes. "running" is Stage.RUNNING.
	var parent := get_parent()
	if parent == null:
		return true
	var state = parent.get("state")
	return state == null or str(state) == "running"
