extends SceneTree

# Checks that a body in the real scene reads as alive: it takes a moment to react
# before it acts, it leans the way its temper leans, it fills a wait with poses of
# its own instead of holding one frame, and it says what it is about to do.
# Run headless:
#   godot --headless --fixed-fps 60 --script tests/enemy_life.gd

const GRUNT := "res://grunt.tscn"
const SPAWN := Vector3(7.0, 0.2, 1.0)

var tick := 0
var missed := 0
var actor
var enemy: Enemy
var waiting: Enemy
var acts := {}
var sway_peak := 0.0
var notice_tick := 0
var reacted_tick := 0
var barks := []
var moved_before_reacting := false
var has_printed := false


func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	change_scene_to_file("res://city_breach.tscn")


func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1


func _physics_process(_delta):
	if not current_scene:
		return false
	actor = current_scene.get_node("Dabik")
	tick += 1
	if tick == 1:
		current_scene.get_node("HUD/Title").begin()
		current_scene.get_node("Stage").stop()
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
		return false
	if tick == 2:
		enemy = (load(GRUNT) as PackedScene).instantiate() as Enemy
		current_scene.add_child(enemy)
		enemy.global_position = SPAWN
		enemy.target = actor
		enemy.activate(true)
		enemy.barked.connect(func(what): barks.append(what))
		verify(Enemy.TEMPERS.has(enemy.temper), "a body leans one way: " + String(enemy.temper))
		verify(enemy.reaction_time() > 0.0 and enemy.reaction_time() < Enemy.REACTION_TIME * 2.0,
			"its reaction time stays human-sized")
		# A second body of the same kind in the same place has to lean the same
		# way, or the bot playtests would stop replaying.
		var twin := (load(GRUNT) as PackedScene).instantiate() as Enemy
		current_scene.add_child(twin)
		twin.global_position = SPAWN
		# The same marker, but the next slot of the wave: the stage numbers them.
		twin.spawn_id = enemy.spawn_id + 1
		twin.activate(true)
		# Two bodies of one kind on the same marker still have to differ: the
		# roll counts the order they arrived in.
		verify(twin.temper != enemy.temper, "a wave does not lean one way ("
			+ String(enemy.temper) + " vs " + String(twin.temper) + ")")
		twin.queue_free()
		# A body kept out of the fight, so its idle life is all it can do.
		waiting = (load(GRUNT) as PackedScene).instantiate() as Enemy
		current_scene.add_child(waiting)
		waiting.global_position = SPAWN + Vector3(-6.0, 0.0, 0.0)
		# A body spawned in the scene picks the player up through `target_path`,
		# so keeping it out of the fight means taking the target away.
		waiting.target = null
		waiting.activate(true)
		return false
	if tick < 3:
		return false

	# The reaction: nothing happens on the frame the player is noticed.
	if enemy.state != Enemy.State.IDLE and notice_tick == 0:
		notice_tick = tick
	if notice_tick > 0 and reacted_tick == 0:
		# It may walk while it decides; what it must not do is swing before the
		# beat is over.
		if enemy.state == Enemy.State.TELEGRAPH or enemy.state == Enemy.State.ATTACK:
			moved_before_reacting = true
		if tick - notice_tick >= int(enemy.reaction_time() * 60.0):
			reacted_tick = tick
	if tick == notice_tick and notice_tick > 0:
		verify(barks.has(&"spotted"), "a body says something when it notices you")

	if waiting.idle_act() != &"":
		acts[waiting.idle_act()] = true
	# The sprite is billboarded, so the pose moves it sideways rather than
	# tilting it.
	sway_peak = maxf(sway_peak, absf(waiting.body.position.x))

	if tick == 360:
		verify(notice_tick > 0, "the body notices the player")
		verify(not moved_before_reacting, "it does not swing before the beat is over")
		verify(reacted_tick - notice_tick >= 8, "it takes a beat before it acts ("
			+ str(reacted_tick - notice_tick) + " frames)")
		verify(acts.size() >= 2, "a waiting body cycles through poses rather than holding one ("
			+ str(acts.size()) + " poses)")
		verify(sway_peak > 0.005, "its idle poses move the sprite, not just the sheet ("
			+ str(snappedf(sway_peak, 0.001)) + " m)")
		verify(barks.has(&"attacking"), "it says something before it swings")
		print("CHECKS ", missed, " failed")
		preload("res://tests/finish_run.gd").finish(self, bool(missed))
	return false
