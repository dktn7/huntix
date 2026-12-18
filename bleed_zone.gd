class_name BleedZone
extends ElementZone

## Ground bleed left by Shadow Step with the Phantom Trail card. It is a flat
## violet disc on the deck that stays for 2 seconds and ticks 6 damage every
## 0.5 s to every live enemy inside its 1.5 m radius. It does not use any art:
## the disc is a short unshaded cylinder mesh. It is a shadow `ElementZone` and
## touches only enemies.

## Seconds between two damage ticks.
const TICK_INTERVAL := 0.5
## Damage of one tick.
const TICK_DAMAGE := 6.0
## Radius in metres.
const RADIUS := 1.5
## Seconds the zone stays on the deck.
const DURATION := 2.0


func _init() -> void:
	element = Elements.SHADOW
	radius = RADIUS
	duration = DURATION
	tick_interval = TICK_INTERVAL
	tick_damage = TICK_DAMAGE
	affects_enemies = true
	boss_move = &"trail"


## Connects the zone to the player and the stage and builds the disc mesh.
## `damage` and `life` let the card rank pick the numbers.
func setup(owner_actor: CharacterBody3D, owner_stage: Stage, damage: float = TICK_DAMAGE, life: float = DURATION) -> void:
	tick_damage = damage
	duration = life
	attach(owner_actor, owner_stage)
