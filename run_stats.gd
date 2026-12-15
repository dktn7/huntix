class_name RunStats
extends Node

## One record of the numbers of a run: kills, downs, damage dealt, damage taken
## and time. `Stage` resets it at the start, feeds it during the run and the HUD
## reads it for the result panel. It holds no rules: `Stage` still decides the
## win and the loss from its own counters.

## A counted value changed: kills, downs, damage dealt or damage taken.
## Time does not emit; the stage already emits `changed` once per second.
signal changed

## Enemies killed in this run.
var kills := 0
## Times the player went down in this run.
var downs := 0
## Health removed from enemies by hits.
var damage_dealt := 0.0
## Health removed from the player by hits.
var damage_taken := 0.0
## Run time in seconds, copied from the stage clock.
var elapsed := 0.0
## Essence earned from kills in this run, before any spending.
var essence_earned := 0


## Sets every value back to zero. `Stage` calls it when a run starts or stops.
func reset() -> void:
	kills = 0
	downs = 0
	damage_dealt = 0.0
	damage_taken = 0.0
	elapsed = 0.0
	essence_earned = 0
	changed.emit()


## Adds one kill.
func add_kill() -> void:
	kills += 1
	changed.emit()


## Adds one down of the player.
func add_down() -> void:
	downs += 1
	changed.emit()


## Adds health removed from an enemy. Ignores zero or less.
func add_damage_dealt(amount: float) -> void:
	if amount <= 0.0:
		return
	damage_dealt += amount
	changed.emit()


## Adds health removed from the player. Ignores zero or less.
func add_damage_taken(amount: float) -> void:
	if amount <= 0.0:
		return
	damage_taken += amount
	changed.emit()


## Adds essence earned from a kill. Ignores zero or less.
func add_essence(value: int) -> void:
	if value <= 0:
		return
	essence_earned += value
	changed.emit()
