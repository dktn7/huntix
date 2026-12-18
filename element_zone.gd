class_name ElementZone
extends Node3D

## A ground zone of one element: a footprint on the deck that ticks damage to
## everything it covers for a set time and then frees itself. It is the shared
## base of every ground zone in the world:
##
## - `element` names the element from `Elements`; the footprint takes its tone.
## - `affects_player` and `affects_enemies` say which side the ticks can hit.
## - `jump_clear` is the height above which a jumping player clears the zone.
##   Zero means nothing clears it.
## - `boss_move` is the boss move the zone records when it lands on VRAEL, or
##   empty for a zone that does not count as one of the player's moves.
##
## A zone frees itself as soon as its stage is no longer running, and when its
## `duration` runs out. Its footprint is drawn by `hazard.gdshader`: an inked,
## irregular patch of the element's material, charred, smoky, torn or charged in
## the body and hot on the lip, so a zone reads as ground that is on fire, torn
## or electrified rather than as a shape pasted on the road. Its volume and
## motion come from `Fx.zone`, which adds the element's own particle dressing
## (flames, smoke and embers; wisps; arcs) as children of `FxZone`. `attach`
## connects the zone to the body its damage is credited to and to the stage; a
## scene-added zone that was never attached still runs for its own `duration`.

## The footprint on screen is drawn this much wider than `radius` (as a multiple
## of it), so the circle that hurts sits inside the quad with room for the spill:
## the shader takes its `edge` from `2 / FOOTPRINT_SCALE`, which puts that circle
## on the radius while the torn fringe reaches past it.
const FOOTPRINT_SCALE := 2.6
## Where the footprint stops covering ground, as a multiple of its own outline.
## The first value has to stay at 1.0: anything above it would leave part of the
## circle that hurts unmarked, which is the one thing a hazard must not do.
const COVER_FADE := Vector2(1.0, 1.22)
## Silhouette each element draws, matching `shape` in `hazard.gdshader`.
const SHAPES := {
	Elements.FLAME: 0.0,
	Elements.SHADOW: 1.0,
	Elements.VOID: 2.0,
	Elements.LIGHTNING: 3.0,
}
## Outline colour every footprint is inked with.
const INK := Color(0.035, 0.025, 0.045)

## Element id from `Elements`. Subclasses pick one in `_init`.
var element: StringName = &""
## Radius in metres.
var radius := 1.6
## Seconds the zone stays on the deck.
var duration := 5.0
## Seconds between two damage ticks.
var tick_interval := 0.6
## Damage of one tick before `damage_mult`.
var tick_damage := 8.0
## Damage multiplier from the zone curve, a breed or a boss. 1.0 is neutral.
var damage_mult := 1.0
## True when standing in the zone hurts the player.
var affects_player := false
## True when standing in the zone hurts every live enemy and the boss.
var affects_enemies := false
## Height above which the player clears the zone. Zero means no jump clears it.
var jump_clear := 0.0
## Boss move id this zone records when it lands on the boss, or empty.
var boss_move: StringName = &""
## Body the damage is credited to. May already be freed when a tick lands.
var source: Node3D
## Stage that holds the player and the live enemies.
var stage: Stage
## Seconds left before the zone frees itself.
var time_left := 0.0
## Seconds until the next tick.
var _tick_left := 0.0
## Material of the footprint, kept so its embers can drift.
var _footprint: ShaderMaterial
## Seconds the footprint has been on the deck.
var _footprint_time := 0.0


## Connects the zone to the body that owns it and to its stage, resets its
## timers and builds the footprint. Subclasses call this from their own `setup`.
func attach(owner: Node3D, owner_stage: Stage) -> void:
	source = owner
	stage = owner_stage
	time_left = duration
	_safe_interval()
	_tick_left = tick_interval
	_ensure_disc()


func _ready() -> void:
	if time_left <= 0.0:
		time_left = duration
	_safe_interval()
	if _tick_left <= 0.0:
		_tick_left = tick_interval
	_ensure_disc()
	_ensure_fx()


## Keeps the tick loop finite: an interval of zero would spin `_physics_process`
## forever, and a negative one would never advance.
func _safe_interval() -> void:
	tick_interval = maxf(0.05, tick_interval)


func _physics_process(delta: float) -> void:
	if stage != null and stage.state != Stage.RUNNING:
		queue_free()
		return
	time_left -= delta
	_tick_left -= delta
	while _tick_left <= 0.0:
		_tick_left += tick_interval
		_tick()
	_animate_footprint(delta)
	if time_left <= 0.0:
		queue_free()


## Lands one tick of the zone. The player is hit first, then every live enemy.
func _tick() -> void:
	if affects_player:
		_tick_player()
	if affects_enemies:
		_tick_enemies()


func _tick_player() -> void:
	if stage == null or stage.player == null:
		return
	var player := stage.player
	if player.get("alive") == false:
		return
	if jump_clear > 0.0 and player.global_position.y > jump_clear:
		return
	var health := player.get_node_or_null("Health") as Health
	if health == null or health.is_dead:
		return
	var gap := Vector2(player.global_position.x - global_position.x, player.global_position.z - global_position.z).length()
	if gap <= radius:
		# A husk's patch outlives the husk: the stage frees the body the frame it
		# dies, so by the first tick its source can already be gone. There is
		# nobody left to credit the hit to, and the tick still has to land.
		var credit: Node = source if is_instance_valid(source) else null
		health.damage(tick_damage * damage_mult, credit)


func _tick_enemies() -> void:
	if stage == null:
		return
	var targets: Array = stage.live_targets() if stage.has_method("live_targets") else stage.enemies.duplicate()
	for enemy in targets:
		if enemy == null or not is_instance_valid(enemy) or enemy.health == null or enemy.health.is_dead:
			continue
		var gap := Vector2(enemy.global_position.x - global_position.x, enemy.global_position.z - global_position.z).length()
		if gap <= radius:
			var credit: Node = source if is_instance_valid(source) else null
			var landed: bool = enemy.health.damage(tick_damage * damage_mult, credit)
			if landed and enemy == stage.boss and boss_move != &"":
				stage.note_boss_move(boss_move)


## Adds the zone's element particles once, as a child named "FxZone" built by
## `Fx.zone`. They rise from the disc and die with the zone.
func _ensure_fx() -> void:
	if get_node_or_null("FxZone") != null or not is_inside_tree():
		return
	Fx.zone(self, element, {"radius": radius, "count": clampi(int(round(radius * 16.0)), 12, 60)})


## Builds the footprint once, in the element's tone.
func _ensure_disc() -> void:
	if get_node_or_null("Disc") != null:
		return
	var disc := MeshInstance3D.new()
	disc.name = "Disc"
	var footprint := PlaneMesh.new()
	footprint.size = Vector2(radius, radius) * FOOTPRINT_SCALE
	var material := ShaderMaterial.new()
	material.shader = preload("res://hazard.gdshader")
	material.set_shader_parameter("fill", Elements.color_of(element))
	material.set_shader_parameter("hot", Elements.hot_of(element))
	material.set_shader_parameter("ink", INK)
	material.set_shader_parameter("shape", SHAPES.get(element, 0.0))
	material.set_shader_parameter("edge", 2.0 / FOOTPRINT_SCALE)
	material.set_shader_parameter("fade", COVER_FADE)
	material.set_shader_parameter("seed", float(SHAPES.get(element, 0.0)) * 41.0 + radius)
	material.set_shader_parameter("seconds", 0.0)
	material.set_shader_parameter("strength", 0.9)
	disc.mesh = footprint
	disc.material_override = material
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The road top sits at y = 0; lift the footprint a hair so it never z-fights.
	disc.position = Vector3(0.0, 0.03, 0.0)
	add_child(disc)
	_footprint = material


## Drifts the embers of the footprint and fades it out over its last half
## second, so a zone about to end stops looking dangerous.
func _animate_footprint(delta: float) -> void:
	if _footprint == null:
		return
	_footprint_time += delta
	_footprint.set_shader_parameter("seconds", _footprint_time)
	_footprint.set_shader_parameter("strength", 0.9 * clampf(time_left / 0.45, 0.2, 1.0))
