class_name BleedZone
extends Node3D

## Ground bleed left by Shadow Step with the Phantom Trail card. It is a flat
## violet disc on the deck that stays for 2 seconds and ticks 6 damage every
## 0.5 s to every live enemy inside its 1.5 m radius. It does not use any art:
## the disc is a short unshaded cylinder mesh.

## Seconds between two damage ticks.
const TICK_INTERVAL := 0.5
## Damage of one tick.
const TICK_DAMAGE := 6.0
## Radius in metres.
const RADIUS := 1.5
## Seconds the zone stays on the deck.
const DURATION := 2.0

## Player the damage is credited to.
var source: CharacterBody3D
## Stage that owns the live enemies.
var stage: Stage
## Seconds left before the zone frees itself.
var time_left := DURATION
## Damage of one tick. Phantom Trail rank 2 raises it to 9.
var tick_damage := TICK_DAMAGE

var _tick_left := TICK_INTERVAL


## Connects the zone to the player and the stage and builds the disc mesh.
## `damage` and `duration` let the card rank pick the numbers.
func setup(owner_actor: CharacterBody3D, owner_stage: Stage, damage: float = TICK_DAMAGE, duration: float = DURATION) -> void:
	source = owner_actor
	stage = owner_stage
	tick_damage = damage
	time_left = duration
	if get_node_or_null("Disc") == null:
		var disc := MeshInstance3D.new()
		disc.name = "Disc"
		var mesh := CylinderMesh.new()
		mesh.top_radius = RADIUS
		mesh.bottom_radius = RADIUS
		mesh.height = 0.02
		mesh.radial_segments = 24
		mesh.rings = 1
		disc.mesh = mesh
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.albedo_color = Color(0.55, 0.28, 1.0, 0.34)
		disc.material_override = material
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(disc)


func _physics_process(delta: float) -> void:
	if stage != null and stage.state != Stage.RUNNING:
		queue_free()
		return
	time_left -= delta
	_tick_left -= delta
	while _tick_left <= 0.0:
		_tick_left += TICK_INTERVAL
		_tick()
	if time_left <= 0.0:
		queue_free()


## Damages every live enemy whose flat distance to the zone is within `RADIUS`.
func _tick() -> void:
	if stage == null:
		return
	var targets: Array = stage.live_targets() if stage.has_method("live_targets") else stage.enemies.duplicate()
	for enemy in targets:
		if enemy == null or not is_instance_valid(enemy) or enemy.health == null or enemy.health.is_dead:
			continue
		var gap := Vector2(enemy.global_position.x - global_position.x, enemy.global_position.z - global_position.z).length()
		if gap <= RADIUS:
			var landed: bool = enemy.health.damage(tick_damage, source)
			if landed and stage != null and enemy == stage.boss:
				stage.note_boss_move(&"trail")
