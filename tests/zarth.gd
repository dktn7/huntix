extends SceneTree

# Checks ZARTH as a fight rather than a scene: he is missed by nobody, carries his
# own name and health, stands up out of the far wall, refuses to chase, alternates
# Slam and Arm Wall in phase 1 and the phase 2 set after 60%, and dies by putting
# his fissures out rather than falling over.
#   godot --headless --fixed-fps 60 --script tests/zarth.gd

var tick := 0
var missed := 0
var stage: Stage
var city
var player
var boss
var boss_health: Health
var player_health: Health
var telegraphs: Array[StringName] = []
var attacked: Array[StringName] = []
var phases: Array[int] = []
var saw_wall := false
var saw_fragment := false
var hits_taken := 0
var risen_at := -1
var phase_two_at := -1
var shove_at := -1
var dead_at := -1
var health_start := 0.0
var fade_from := 0.0


func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	change_scene_to_file("res://ruin_den.tscn")


func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1


func _physics_process(_delta):
	if not current_scene:
		return false
	city = current_scene
	stage = current_scene.get_node("Stage")
	player = current_scene.get_node("Dabik")
	tick += 1
	if tick == 1:
		current_scene.get_node("HUD/Title").begin()
		var enter := InputEventKey.new()
		enter.keycode = KEY_ENTER
		enter.physical_keycode = KEY_ENTER
		enter.pressed = true
		Input.parse_input_event(enter)
		Input.flush_buffered_events()
		return false
	if tick == 3:
		# The stage's own boss path, the one the entrance calls when it finishes.
		stage._spawn_boss()
		boss = stage.boss
		if boss == null:
			verify(false, "the Ruin Den's boss spawns")
			print("CHECKS ", missed, " failed")
			preload("res://tests/finish_run.gd").finish(self, bool(missed))
			return false
		boss_health = boss.get_node("Health") as Health
		player_health = player.get_node("Health") as Health
		boss.telegraph_started.connect(func(name: StringName): telegraphs.append(name))
		boss.attacked.connect(func(name: StringName): attacked.append(name))
		boss.phase_changed.connect(func(phase: int): phases.append(phase))
		player_health.damaged.connect(func(_amount: float, _source: Node, _knock: Vector3): hits_taken += 1)
		health_start = player_health.current_health
		# Stand in slam range of him, on the floor of the last chamber.
		player.global_position = boss.global_position + Vector3(-3.4, 0.0, 0.0)
		player.velocity = Vector3.ZERO
		verify(boss.scene_file_path.ends_with("zarth.tscn"), "zone 2's boss is ZARTH, not VRAEL")
		verify(boss.display_name == "ZARTH" and boss.display_title == "EARTH TANK", "he brings his own name and title")
		verify(boss_health.max_health >= 700.0, "the earth tank carries more health than the fire bruiser")
		# He wears a drawn sheet now — Flow strips, six rows, built by the sheet
		# tool — and the box body steps out of the way so the two never overlap.
		var drawn: AnimatedSprite3D = boss.get_node_or_null("Body") as AnimatedSprite3D
		verify(drawn != null, "his body is the drawn sheet")
		verify(drawn != null and drawn.sprite_frames != null and drawn.sprite_frames.has_animation("attack"),
			"the sheet carries the rows he fights with")
		var built_hidden := true
		var rig: Node3D = boss.get_node_or_null("Rig") as Node3D
		if rig != null:
			for child in rig.get_children():
				if child is MeshInstance3D and child.visible:
					built_hidden = false
		verify(built_hidden, "the built body stands down instead of drawing through the sheet")
		# He has to read the same from both sides of the lane: the sheet is drawn
		# once and mirrored, so the billboard and the flip are what make him
		# bi-directional.
		verify(drawn != null and drawn.billboard == BaseMaterial3D.BILLBOARD_ENABLED,
			"his sprite turns with the lens instead of standing flat")
		drawn.flip_h = false
		SpriteSheet.face(drawn, -1.0)
		verify(drawn.flip_h, "he faces the hunter when the hunter is behind him")
		SpriteSheet.face(drawn, 1.0)
		verify(not drawn.flip_h, "and turns back when the hunter crosses him")
		return false
	if boss == null or not is_instance_valid(boss):
		return false
	# A level-up card pauses the whole tree, and his death is a sequence of tweens.
	var cards: Node = city.get_node_or_null("HUD/CardScreen")
	if cards != null and cards.get("active"):
		cards.set("active", false)
		cards.set("visible", false)
	paused = false
	# Keep the hunter standing: this test is about what he does, not about how long
	# a hunter lasts against it.
	if player_health != null and not player_health.is_dead and player_health.ratio() < 0.5:
		player_health.reset()
		if not player.alive:
			player.global_position = boss.global_position + Vector3(-3.4, 0.5, 0.0)
	# Death first: the zone stops running the moment he dies, so the later checks
	# have to be reachable from a cleared stage.
	if not bool(boss.alive):
		if dead_at < 0:
			dead_at = tick
			verify(boss.state == 4, "he goes out rather than down")
		if tick == dead_at + 200:
			var dim := 0.0
			for mat in boss.get("_fissure_mats") + boss.get("_eye_mats"):
				dim = maxf(dim, (mat as StandardMaterial3D).emission_energy_multiplier)
			verify(dim <= 0.05, "his fissures go dark one by one until the last one is out")
			verify(not boss.get("_dust").emitting, "the dust around him settles for the first time")
			verify(is_instance_valid(boss) and boss.is_inside_tree(), "his rubble is left where it fell")
			verify(stage.state != Stage.RUNNING, "the zone clears when he stops holding it together")
			paused = false
			print("CHECKS ", missed, " failed")
			preload("res://tests/finish_run.gd").finish(self, bool(missed))
		return false
	if stage.state != Stage.RUNNING:
		return false
	if risen_at < 0 and boss.get("_rise") != null and float(boss.get("_rise")) == 0.0:
		risen_at = tick
		verify(absf(float(boss.get("_rig").position.y)) < 0.05, "he stands up out of the wall before he attacks")
	if boss.get("_walls") != null and boss.get("_walls").size() > 0:
		saw_wall = true
	if boss.get("_fragments") != null and boss.get("_fragments").size() > 0:
		saw_fragment = true
	if phase_two_at < 0 and int(boss.phase) == 2:
		phase_two_at = tick
	if phase_two_at < 0 and tick == 400:
		# Phase 1 has had over six seconds: it has to have shown both attacks.
		verify(telegraphs.has(&"slam"), "phase 1 opens on the Slam")
		verify(telegraphs.has(&"arm-wall"), "phase 1 raises the Arm Wall")
		verify(saw_wall, "the Arm Wall is stone in the floor, not a marking")
		verify(hits_taken > 0, "the Slam reaches a hunter standing in the lane")
		# Stand in the stone as it comes up: it has to shove the hunter back, and
		# the wall is west of him, on the hunter's side.
		player.global_position = boss.global_position + Vector3(-4.2, 0.05, 0.0)
		player.velocity = Vector3.ZERO
		boss._raise_wall()
		shove_at = tick
		verify(absf(boss.global_position.x - boss.bounds.position.x) < 8.0, "he holds his ground instead of chasing")
		# Push him into phase 2 by working his health down.
		boss_health.set_health(boss_health.max_health * 0.55)
	if shove_at >= 0 and tick == shove_at + 1:
		verify(boss.shoves > 0 and player.velocity.x <= 0.0, "standing in the Arm Wall as it comes up shoves the hunter back")
	if phase_two_at >= 0 and tick == phase_two_at + 8:
		verify(phases.has(2), "60% health turns the fight over")
		fade_from = float(boss.get("_quiet"))
		verify(fade_from >= 0.0, "the arena answers the phase change")
	if phase_two_at >= 0 and tick == phase_two_at + 640:
		verify(telegraphs.has(&"slam-plus") and telegraphs.has(&"crumble-pulse") and telegraphs.has(&"rubble-spawn"),
			"phase 2 brings its own attacks")
		verify(saw_fragment, "pieces of him fall on the hunter in phase 2")
		boss_health.kill()
	return false
