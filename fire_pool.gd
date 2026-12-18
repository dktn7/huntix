class_name FirePool
extends Node3D

## A burning patch on the road: VRAEL drops three in phase two, and a husk leaves
## one where it dies or where it bursts, which is what makes standing still a
## mistake. It is a flat orange disc on the deck that
## burns for 5 seconds. While the player stands inside it and is not jumping
## over it, it deals 8 damage every 0.6 s. It frees itself after its time or
## when the stage stops running. The legacy `VRAEL` doc calls for 8 s pools;
## 5 s keeps the single arena readable.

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

## Body the damage is credited to. VRAEL drops these, and so does a husk.
var source: Node3D
## Damage multiplier from the zone curve through the boss. 1.0 at zone 1.
var damage_mult := 1.0
## Stage that holds the player.
var stage: Stage
## Seconds left before the pool frees itself.
var time_left := DURATION

var _tick_left := TICK_INTERVAL


func setup(owner: Node3D, owner_stage: Stage) -> void:
	source = owner
	stage = owner_stage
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
		material.albedo_color = Color(1.0, 0.38, 0.12, 0.38)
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


func _tick() -> void:
	if stage == null or stage.player == null:
		return
	var player := stage.player
	if player.get("alive") == false:
		return
	if player.global_position.y > JUMP_CLEAR:
		return
	var health := player.get_node_or_null("Health") as Health
	if health == null or health.is_dead:
		return
	var gap := Vector2(player.global_position.x - global_position.x, player.global_position.z - global_position.z).length()
	if gap <= RADIUS:
		# A husk's patch outlives the husk: the stage frees the body the frame it
		# dies, so by the first tick its source can already be gone. There is
		# nobody left to credit the hit to, and the burn still has to land.
		var credit: Node = source if is_instance_valid(source) else null
		health.damage(TICK_DAMAGE * damage_mult, credit)
