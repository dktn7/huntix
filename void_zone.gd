class_name VoidZone
extends ElementZone

## A void rift on the road: a torn violet rift 2.4 m across that stays for
## 4 seconds and strikes for 7 damage every 0.8 s. The rift belongs to the
## Shadow Core: it hurts the player and the enemies alike, and no jump clears
## it, so both sides step around it. These numbers are a first pass and need a
## playtest. It draws the torn rift of `hazard.gdshader`, inked along its lip.

## Radius in metres.
const RADIUS := 2.4
## Seconds the rift stays on the deck.
const DURATION := 4.0
## Seconds between two damage ticks.
const TICK_INTERVAL := 0.8
## Damage of one tick.
const TICK_DAMAGE := 7.0


func _init() -> void:
	element = Elements.VOID
	radius = RADIUS
	duration = DURATION
	tick_interval = TICK_INTERVAL
	tick_damage = TICK_DAMAGE
	affects_player = true
	affects_enemies = true


## Connects the rift to the body that opened it and to its stage.
func setup(owner: Node3D, owner_stage: Stage) -> void:
	attach(owner, owner_stage)
