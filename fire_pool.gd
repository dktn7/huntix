class_name FirePool
extends ElementZone

## A burning patch on the road: VRAEL drops three in phase two, and a husk leaves
## one where it dies or where it bursts, which is what makes standing still a
## mistake. It is a charred patch of flame tone on the deck that
## burns for 5 seconds. While the player stands inside it and is not jumping
## over it, it deals 8 damage every 0.6 s. It frees itself after its time or
## when the stage stops running. The legacy `VRAEL` doc calls for 8 s pools;
## 5 s keeps the single arena readable. It is a flame `ElementZone` and touches
## only the player.

## Radius in metres.
const RADIUS := 1.6
## Seconds the pool burns.
const DURATION := 5.0
## Seconds between two damage ticks.
const TICK_INTERVAL := 0.6
## Damage of one tick.
const TICK_DAMAGE := 8.0
## Player height above which the pool is jumped over.
const JUMP_CLEAR := 0.7


func _init() -> void:
	element = Elements.FLAME
	radius = RADIUS
	duration = DURATION
	tick_interval = TICK_INTERVAL
	tick_damage = TICK_DAMAGE
	affects_player = true
	jump_clear = JUMP_CLEAR


## Connects the pool to the body that dropped it and to its stage.
func setup(owner: Node3D, owner_stage: Stage) -> void:
	attach(owner, owner_stage)
