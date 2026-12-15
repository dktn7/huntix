extends SceneTree

# Checks the health component on its own, then the same behaviour inside the
# real scene: damage, healing, immunity, death, input lock and respawn.

const HIT := 25.0
const RESPAWN_DELAY := 0.5

var tick := 0
var actor
var hud
var missed := 0
var unit: Health
var unit_deaths := 0
var unit_changes := 0
var spawn := Vector3.ZERO
var death_position := Vector3.ZERO
var hud_ready := false

func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	component_checks()
	change_scene_to_file("res://city_breach.tscn")

func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1

func on_unit_died(_source: Node):
	unit_deaths += 1

func on_unit_changed(_current: float, _maximum: float):
	unit_changes += 1

func component_checks():
	unit = Health.new()
	unit.max_health = 100.0
	unit.invulnerability_time = 0.5
	unit.died.connect(on_unit_died)
	unit.health_changed.connect(on_unit_changed)
	verify(unit.current_health == 100.0, "component starts full")
	verify(unit.damage(30.0), "component accepts damage")
	verify(unit.current_health == 70.0 and unit_changes == 1, "component subtracts and signals")
	verify(unit.is_invulnerable, "component opens immunity")
	verify(not unit.damage(30.0), "component drops overlapping damage")
	verify(unit.current_health == 70.0, "overlapping damage keeps health")
	unit.tick(0.25)
	verify(unit.is_invulnerable, "component stays immune mid window")
	unit.tick(0.3)
	verify(not unit.is_invulnerable, "component closes immunity")
	verify(unit.damage(30.0), "component accepts damage after immunity")
	unit.tick(0.6)
	verify(unit.heal(100.0) == 60.0, "component heal reports the gain")
	verify(unit.current_health == 100.0, "component heal clamps to maximum")
	verify(unit.heal(5.0) == 0.0, "component cannot heal past maximum")
	verify(unit.damage(1000.0), "component accepts a lethal hit")
	verify(unit.current_health == 0.0, "component clamps at zero")
	verify(unit.is_dead and unit_deaths == 1, "component dies once")
	verify(not unit.damage(10.0), "dead component ignores damage")
	verify(unit.heal(10.0) == 0.0, "dead component ignores healing")
	unit.reset()
	verify(unit.current_health == 100.0 and not unit.is_dead, "component reset restores health")
	unit.set_max_health(40.0)
	verify(unit.current_health == 40.0 and unit.ratio() == 1.0, "new maximum clamps current health")
	verify(unit.damage(10.0) and is_equal_approx(unit.ratio(), 0.75), "ratio follows damage")
	unit.free()

func aim(x: float):
	var event := InputEventJoypadMotion.new()
	event.axis = 0
	event.axis_value = x
	Input.parse_input_event(event)
	Input.flush_buffered_events()

func _physics_process(_delta):
	if not current_scene:
		return false
	actor = current_scene.get_node("Dabik")
	hud = current_scene.get_node("HUD/Overlay")
	if not hud_ready:
		current_scene.get_node("HUD/Title").begin()
		current_scene.get_node("Stage").stop()
		hud_ready = true
		spawn = actor.global_position
		actor.get_node("Respawn").respawn_delay = RESPAWN_DELAY
	tick += 1
	match tick:
		10:
			verify(actor.health.current_health == 100.0, "player spawns at full health")
			verify(hud.health_ratio == 1.0, "hud starts full")
			verify(actor.health.damage(HIT, null, Vector3(6,0,0)), "player takes damage")
			verify(actor.health.current_health == 75.0, "player health drops")
			verify(hud.health_ratio == 0.75, "hud follows the health signal")
		11:
			verify(actor.velocity.x > 2.0, "damage pushes the player along knockback")
			verify(not actor.health.damage(HIT), "overlapping hit is ignored")
			verify(actor.health.current_health == 75.0, "overlapping hit keeps health")
		12:
			verify(actor.health.is_invulnerable, "player is immune after a hit")
		46:
			verify(not actor.health.is_invulnerable, "immunity ends")
			verify(actor.health.heal(100.0) == 25.0, "player heals the missing health")
			verify(actor.health.current_health == 100.0 and hud.health_ratio == 1.0, "heal updates hud")
		50:
			death_position = actor.global_position
			actor.health.kill()
			verify(actor.health.is_dead, "player reports death")
			verify(not actor.alive, "death stops gameplay input")
			verify(hud.health_ratio == 0.0, "hud shows an empty bar")
		52:
			aim(1.0)
		70:
			verify(actor.position.distance_to(death_position) < 0.05, "dead player does not move")
			verify(actor.velocity == Vector3.ZERO, "dead player has no velocity")
		71: aim(0.0)
		96:
			verify(actor.alive, "player respawns after the delay")
			verify(actor.health.current_health == 100.0, "respawn restores health")
			verify(hud.health_ratio == 1.0, "respawn updates hud")
			verify(actor.position.distance_to(spawn) < 0.1, "respawn returns to the start")
			verify(actor.cooldown == 0.0 and actor.blink_time == 0.0, "respawn clears blink state")
		100: aim(1.0)
		130:
			verify(actor.position.x > 1.0, "input works again after respawn")
			aim(0.0)
		136:
			quit(1 if missed else 0)
	return false
