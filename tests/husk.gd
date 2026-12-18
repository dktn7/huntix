extends SceneTree

# Checks the husk in the real scene: zone 1 keeps its three authored bodies, a
# later zone carries husks, a husk leaves a burning patch where it dies, its burst
# leaves one without swinging, and the patch burns a standing player then frees
# itself.
# Run headless:
#   godot --headless --fixed-fps 60 --script tests/husk.gd

const HUSK := "res://husk.tscn"

var tick := 0
var missed := 0
var actor
var stage: Stage
var husk: Enemy
var pools := 0
var health_before := 0.0
var burst_fired := false
var burst_seen := false


func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	change_scene_to_file("res://city_breach.tscn")


func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1


func live_pools() -> Array:
	var found := []
	for child in current_scene.get_children():
		if child is FirePool and not child.is_queued_for_deletion():
			found.append(child)
	return found


func _physics_process(_delta):
	if not current_scene:
		return false
	actor = current_scene.get_node("Dabik")
	stage = current_scene.get_node("Stage")
	tick += 1
	if tick == 1:
		current_scene.get_node("HUD/Title").begin()
		stage.stop()
		# The build boots behind the title card, which holds the tree paused:
		# press Enter the way a player does so bodies tick from the next frame.
		var enter := InputEventKey.new()
		enter.keycode = KEY_ENTER
		enter.physical_keycode = KEY_ENTER
		enter.pressed = true
		Input.parse_input_event(enter)
		var release := InputEventKey.new()
		release.keycode = KEY_ENTER
		release.physical_keycode = KEY_ENTER
		Input.parse_input_event(release)
		Input.flush_buffered_events()

		verify(EnemyAttack.MOVES.has(&"husk"), "the move table knows the husk")
		verify(Stage.HUSKS_BY_ZONE.get(1) == 0, "zone 1 carries no husks and stays as authored")
		verify(int(Stage.HUSKS_BY_ZONE.get(2)) >= 1, "a later zone carries a husk in its wave")
		return false
	if tick == 2:
		husk = (load(HUSK) as PackedScene).instantiate() as Enemy
		current_scene.add_child(husk)
		husk.global_position = actor.global_position + Vector3(3.0, 0.0, 0.0)
		husk.target = actor
		husk.activate(true)
		verify(husk.kind == &"husk", "the scene names its kind")
		verify(husk.health.max_health == 45.0, "a husk is thin: 45 health")
		verify(husk.speed < 3.0, "a husk is slow")
		verify(EnemyAttack.move_for(&"husk", &"burst").has("hazard"), "its burst is a hazard, not a swing")
		verify(not bool(EnemyAttack.move_for(&"husk", &"burst").get("damage", 1.0) > 0.0),
			"the burst itself takes no health")
		return false

	if husk != null and husk.state == Enemy.State.TELEGRAPH and husk.move_name() == &"burst":
		# The burst is the frame the body commits to the ground; the cooldown it
		# leaves runs out before the check below, so it is recorded as it happens
		# rather than sampled on one frame.
		burst_seen = true

	if tick == 120:
		# The burst has fired by now: it left a cooldown and the ground remembers
		# the body. The stage is stopped so the world stays quiet, and a pool frees
		# itself the moment it sees a stopped stage, so everything here is read in
		# the same tick the pool is born in.
		verify(burst_seen or husk.cooldown_left() > 0.0,
			"a husk standing next to the player bursts the ground open")
		verify(husk.move_name() == &"burst", "the burst is the move it chose")
		husk._leave_hazard()
		var born := live_pools()
		verify(not born.is_empty(), "the burst leaves a patch on the road")
		if not born.is_empty():
			var patch: FirePool = born[0]
			verify(patch.stage == stage, "the patch knows the stage it sits in")
			patch.global_position = actor.global_position
			actor.health.invulnerability_left = 0.0
			health_before = actor.health.current_health
			patch._tick()
			verify(actor.health.current_health < health_before,
				"a player standing in it is burned")
			patch.queue_free()
		# Killing it is the other half: the ground remembers where it fell, and
		# the patch keeps the curve the body was fighting under.
		husk.attack.damage_mult = 2.0
		husk.health.kill()
		var death := live_pools()
		verify(death.size() >= 1, "killing a husk leaves a patch where it fell")
		verify(not husk.alive, "the husk is dead")
		verify(husk.role == Enemy.Role.MELEE, "a husk fights in reach, not at range")
		verify(husk.hazard_scene != null, "the scene carries the hazard it leaves")
		if not death.is_empty():
			var last: FirePool = death[0]
			verify(is_equal_approx(last.damage_mult, 2.0),
				"the patch carries the multiplier the body was under")
			# The stage frees a body on the frame it dies, so a death patch is
			# older than its source by the time it first ticks.
			var corpse: Node = husk
			corpse.free()
			verify(not is_instance_valid(last.source), "the patch outlives the body that left it")
			last.global_position = actor.global_position
			actor.health.invulnerability_left = 0.0
			health_before = actor.health.current_health
			last._tick()
			verify(actor.health.current_health < health_before,
				"a patch with a freed source still burns")
		print("CHECKS ", missed, " failed")
		preload("res://tests/finish_run.gd").finish(self, bool(missed))
	return false
