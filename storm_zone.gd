class_name StormZone
extends ElementZone

## A storm field on the road: a flat electric-blue disc 2.0 m across that stays
## for 3 seconds and strikes for 6 damage every 0.6 s. It belongs to the Thunder
## Spire: the field hurts the player and the enemies alike, and the player
## clears it by jumping. These numbers are a first pass and need a playtest. It
## draws no art; the disc is a short unshaded cylinder mesh in the lightning
## colour.

## Radius in metres.
const RADIUS := 2.0
## Seconds the field stays on the deck.
const DURATION := 3.0
## Seconds between two damage ticks.
const TICK_INTERVAL := 0.6
## Damage of one tick.
const TICK_DAMAGE := 6.0
## Player height above which the field is jumped over.
const JUMP_CLEAR := 0.7


func _init() -> void:
	element = Elements.LIGHTNING
	radius = RADIUS
	duration = DURATION
	tick_interval = TICK_INTERVAL
	tick_damage = TICK_DAMAGE
	affects_player = true
	affects_enemies = true
	jump_clear = JUMP_CLEAR


## Connects the field to the body that opened it and to its stage.
func setup(owner: Node3D, owner_stage: Stage) -> void:
	attach(owner, owner_stage)
