class_name Essence
extends Node

## Spendable essence of one run. `Stage` adds the reward of each killed enemy,
## `Upgrades` spends it, and the HUD shows the balance. It holds no rules:
## what a kill pays belongs to the enemy and what an upgrade costs belongs to
## `Upgrades`.

## The balance changed by a gain, a spend or a reset.
signal changed(amount: int)
## Essence was gained. `amount` is the value added.
signal gained(amount: int)

## Essence in the wallet. Starts at zero.
var amount: int = 0


## Sets the balance back to zero. `Stage` calls it when a run starts or stops.
func reset() -> void:
	amount = 0
	changed.emit(amount)


## Adds essence. Ignores zero or less.
func add(value: int) -> void:
	if value <= 0:
		return
	amount += value
	changed.emit(amount)
	gained.emit(value)


## True when the balance covers `cost`.
func can_afford(cost: int) -> bool:
	return cost >= 0 and amount >= cost


## Takes `cost` from the balance. Returns false and changes nothing when the
## balance is too low.
func spend(cost: int) -> bool:
	if not can_afford(cost):
		return false
	amount -= cost
	changed.emit(amount)
	return true
