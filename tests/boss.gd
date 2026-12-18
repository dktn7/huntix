extends SceneTree

# Checks the zone boss loop in the real scene: VRAEL enters after wave 3 with a
# HUD bar and banner, phase 1 attacks (Flame Charge, Swipe) telegraph and hit
# for the legacy damage, phase 2 starts at 60% HP with a short freeze, Fire
# Pools burn standing players and miss a jumping player, Flame Charge+ hits,
# and the kill clears the zone with the boss rewards and the ZONE CLEAR panel.

const ACTOR_HP := 9999.0

var tick := 0
var phase := 0
var sub := ""
var t := 0
var missed := 0

var stage: Stage
var actor
var hud
var banner: WaveBanner
var boss: Boss
var stats: RunStats

var boss_signals := 0
var phase_signals := 0
var telegraphs := []
var attacks := []

var mark_tick := 0
var mark_hp := 0.0
var mark_pos := Vector3.ZERO
var charge_hit := false
var pools_freed := false
var pool_a: FirePool
var pool_before := 0.0
var boss_was_paused := false
var recover_start := 0

func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	change_scene_to_file("res://city_breach.tscn")


func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1


func on_boss(_boss: Boss):
	boss_signals += 1


func on_phase(p: int):
	phase_signals += 1


func on_telegraph(a: StringName):
	telegraphs.append(a)


func on_attacked(a: StringName):
	attacks.append(a)


func setup():
	actor = current_scene.get_node("Dabik")
	stage = current_scene.get_node("Stage")
	hud = current_scene.get_node("HUD/Overlay")
	banner = current_scene.get_node("HUD/WaveBanner")
	stats = stage.stats
	stage.boss_started.connect(on_boss)


func pools() -> Array:
	var out := []
	for child in current_scene.get_children():
		if child is FirePool and is_instance_valid(child):
			out.append(child)
	return out


func place_actor(point: Vector3):
	actor.global_position = Vector3(clampf(point.x, -13.9, 13.9), 0.0, clampf(point.z, -3.3, 3.3))
	actor.velocity = Vector3.ZERO


func in_tol(frames: int, expected: float, tol: int) -> bool:
	return absf(float(frames) - expected * 60.0) <= float(tol)


func _physics_process(_delta):
	if not current_scene:
		return false
	tick += 1
	var card_picker := current_scene.get_node_or_null("Stage/Cards") as Cards
	if card_picker and card_picker.is_open():
		card_picker.pick(0)
	if phase == 0:
		# Play the three waves out instantly; the cards are picked above.
		if tick == 1:
			setup()
			current_scene.get_node("HUD/Title").begin()
			stage.max_deaths = 999
			stage.spawn_gap = 0.02
			stage.walk_between_waves = false  # Isolate the timed arena fixture.
			stage.wave_gap = 0.05
			stage.boss_gap = 0.05
			return false
		if stage.state == Stage.RUNNING:
			for e in stage.enemies.duplicate():
				e.health.kill()
		if stage.boss != null and is_instance_valid(stage.boss):
			boss = stage.boss
			boss.phase_changed.connect(on_phase)
			boss.telegraph_started.connect(on_telegraph)
			boss.attacked.connect(on_attacked)
			actor.health.set_max_health(ACTOR_HP, false)
			actor.health.heal(ACTOR_HP)
			actor.health.invulnerability_time = 0.0
			verify(boss_signals == 1, "the boss enters once after wave 3")
			verify(stage.kills == 11 and stage.enemies.is_empty(), "all wave enemies are down before the boss")
			verify(boss.health.max_health == 600.0 and boss.health.current_health == 600.0, "the boss starts at 600 HP")
			verify(boss.phase == 1 and boss.state == Boss.State.IDLE, "the boss starts idle in phase 1")
			verify(boss.target == actor and boss.stage == stage, "the boss targets the player")
			verify(banner.boss_mode and banner.boss_name == "VRAEL", "the banner announces VRAEL")
			verify(hud.boss == boss and hud.boss_ratio == 1.0 and hud.boss_phase == 1, "the HUD boss bar starts full")
			verify(hud.stage_wave == "BOSS FIGHT" and hud.stage_kills == "KILLS 11 / 12", "the HUD plate reads BOSS FIGHT during the fight")
			verify(hud.result_visible == false, "no result panel during the boss fight")
			# Two different moves hit the boss; a repeat counts once.
			stage.note_boss_move(&"light")
			stage.note_boss_move(&"heavy")
			stage.note_boss_move(&"light")
			verify(stage.boss_moves == [&"light", &"heavy"], "the boss fight records unique moves that hit")
			place_actor(boss.global_position + Vector3(-3.2, 0.0, 0.0))
			mark_hp = actor.health.current_health
			sub = "wait_charge"
			t = 0
			phase = 1
		return false

	if phase == 1:
		# Phase 1: Flame Charge, then Swipe.
		t += 1
		if sub == "wait_charge":
			if boss.state == Boss.State.TELEGRAPH:
				verify(boss.attack_name == &"flame-charge", "phase 1 opens with Flame Charge")
				verify(telegraphs == [&"flame-charge"], "Flame Charge telegraph is announced")
				verify(boss.lane_visible(), "the charge telegraph marks the lane he will take")
				verify(absf(angle_difference(boss.lane_facing(),
					atan2(boss.direction.x, boss.direction.z))) < 0.05,
					"the lane points where the dash will go")
				verify(is_equal_approx(boss.charge_lane_length(),
					Boss.CHARGE_SPEED * Boss.CHARGE_TIME), "the lane is as long as the dash")
				mark_tick = tick
				sub = "charge_telegraph"
		elif sub == "charge_telegraph":
			if boss.state == Boss.State.CHARGE:
				verify(in_tol(tick - mark_tick, Boss.CHARGE_TELEGRAPH, 2), "Flame Charge telegraph lasts 1.0 s")
				verify(actor.health.current_health == mark_hp, "standing in the telegraph takes no damage yet")
				mark_tick = tick
				sub = "charging"
		elif sub == "charging":
			if boss.state == Boss.State.RECOVER:
				verify(in_tol(tick - mark_tick, Boss.CHARGE_TIME, 2), "Flame Charge dash lasts its time")
				verify(not boss.lane_visible(), "the lane clears once the dash is spent")
				verify(attacks == [&"flame-charge"], "Flame Charge fires its attack event")
				verify(actor.health.current_health == mark_hp - Boss.CHARGE_DAMAGE, "Flame Charge hits once for 44")
				mark_tick = tick
				sub = "charge_recover"
		elif sub == "charge_recover":
			if boss.state == Boss.State.IDLE:
				verify(in_tol(tick - mark_tick, Boss.CHARGE_RECOVER, 2), "Flame Charge recovers in 0.45 s")
				# Stand inside swipe reach, at 1.5 m.
				place_actor(boss.global_position + Vector3(-1.5, 0.0, 0.0))
				mark_hp = actor.health.current_health
				sub = "wait_swipe"
		elif sub == "wait_swipe":
			if boss.state == Boss.State.TELEGRAPH:
				verify(boss.attack_name == &"swipe", "the second attack is Swipe")
				verify(telegraphs.size() == 2 and telegraphs[1] == &"swipe", "Swipe telegraph is announced")
				verify(actor.health.current_health == mark_hp, "standing next to the boss takes no damage before the swing")
				mark_tick = tick
				sub = "swipe_telegraph"
		elif sub == "swipe_telegraph":
			if boss.state == Boss.State.RECOVER:
				verify(in_tol(tick - mark_tick, Boss.SWIPE_TELEGRAPH, 2), "Swipe telegraph lasts 0.6 s")
				verify(actor.health.current_health == mark_hp - Boss.SWIPE_DAMAGE, "Swipe hits for 36 in reach")
				verify(attacks.size() == 2 and attacks[1] == &"swipe", "Swipe fires its attack event")
				mark_tick = tick
				sub = "swipe_recover"
		elif sub == "swipe_recover":
			if boss.state == Boss.State.IDLE:
				verify(in_tol(tick - mark_tick, Boss.SWIPE_RECOVER, 2), "Swipe recovers in 0.38 s")
				# Drop the boss to 60% to start phase 2.
				boss.health.damage(240.0, actor)
				verify(is_equal_approx(boss.health.ratio(), 0.6), "240 damage leaves the boss at 60%")
				sub = "to_phase_two"
		elif sub == "to_phase_two":
			if boss.phase == 2:
				verify(phase_signals == 1, "phase 2 is announced at 60%")
				verify(boss.health.current_health == 360.0, "the boss has 360 HP in phase 2")
				verify(hud.boss_phase == 2 and absf(hud.boss_ratio - 0.6) < 0.001, "the HUD bar shows phase 2 at 60%")
				mark_tick = tick
				mark_pos = boss.global_position
				sub = "freeze"
		elif sub == "freeze":
			if tick - mark_tick == 10:
				verify(boss.state == Boss.State.IDLE and boss.global_position == mark_pos, "the boss freezes during the phase change")
			if boss.state == Boss.State.TELEGRAPH:
				verify(boss.attack_name == &"fire-pools", "phase 2 opens with Fire Pools")
				verify(telegraphs.size() == 3 and telegraphs[2] == &"fire-pools", "Fire Pools telegraph is announced")
				verify(in_tol(tick - mark_tick, Boss.PHASE_FREEZE + boss.idle_phase_two, 4), "the freeze and phase 2 idle take their time")
				mark_tick = tick
				sub = "pool_telegraph"
		elif sub == "pool_telegraph":
			if boss.state == Boss.State.RECOVER:
				verify(in_tol(tick - mark_tick, Boss.POOL_TELEGRAPH, 2), "Fire Pools telegraph lasts 0.85 s")
				verify(attacks.size() == 3 and attacks[2] == &"fire-pools", "Fire Pools fires its attack event")
				var list := pools()
				verify(list.size() == 3, "Fire Pools drops three pools")
				if list.size() == 3:
					# Stand on the middle pool at the player's old spot.
					pool_a = list[1]
					place_actor(pool_a.global_position)
					pool_before = actor.health.current_health
					verify(boss_was_paused == false, "the boss is live while the pools tick")
					sub = "pool_tick"
		elif sub == "pool_tick":
			if actor.health.current_health < pool_before:
				verify(actor.health.current_health == pool_before - FirePool.TICK_DAMAGE, "a fire pool burns a standing player for 8")
				# Jump over the pool: hold the actor above it and stop the boss.
				boss.set_physics_process(false)
				boss_was_paused = true
				actor.set_physics_process(false)
				actor.global_position = Vector3(pool_a.global_position.x, 1.2, pool_a.global_position.z)
				actor.velocity = Vector3.ZERO
				mark_hp = actor.health.current_health
				mark_tick = tick
				sub = "pool_jump"
		elif sub == "pool_jump":
			if tick - mark_tick == 42:
				verify(not pools().is_empty(), "the pools are still burning during the jump check")
				verify(actor.health.current_health == mark_hp, "a jumping player avoids the fire pool")
				verify(actor.global_position.y > FirePool.JUMP_CLEAR, "the jump height clears the pool")
				# Clear the pools, land, and line up Flame Charge+.
				for p in pools():
					p.queue_free()
				actor.set_physics_process(true)
				actor.global_position.y = 0.0
				boss.set_physics_process(true)
				place_actor(boss.global_position + Vector3(-3.0, 0.0, 0.0))
				mark_hp = actor.health.current_health
				mark_tick = tick
				sub = "wait_charge_plus"
		elif sub == "wait_charge_plus":
			if boss.state == Boss.State.TELEGRAPH:
				verify(boss.attack_name == &"flame-charge-plus", "phase 2 uses Flame Charge+ next")
				verify(telegraphs.size() == 4 and telegraphs[3] == &"flame-charge-plus", "Flame Charge+ telegraph is announced")
				verify(in_tol(tick - mark_tick, boss.idle_phase_two, 3), "phase 2 idle lasts 0.7 s before Flame Charge+")
				verify(pools().is_empty(), "cleared pools are gone")
				mark_tick = tick
				sub = "charge_plus_telegraph"
		elif sub == "charge_plus_telegraph":
			if boss.state == Boss.State.CHARGE:
				verify(in_tol(tick - mark_tick, Boss.CHARGE_PLUS_TELEGRAPH, 2), "Flame Charge+ telegraph lasts 0.65 s")
				verify(actor.health.current_health == mark_hp, "Flame Charge+ deals no damage before the dash")
				mark_tick = tick
				sub = "charge_plus"
		elif sub == "charge_plus":
			if boss.state == Boss.State.RECOVER:
				verify(in_tol(tick - mark_tick, Boss.CHARGE_PLUS_TIME, 2), "Flame Charge+ dash lasts its time")
				verify(attacks.size() == 4 and attacks[3] == &"flame-charge-plus", "Flame Charge+ fires its attack event")
				verify(actor.health.current_health == mark_hp - Boss.CHARGE_PLUS_DAMAGE, "Flame Charge+ hits for 52")
				mark_tick = tick
				sub = "charge_plus_recover"
		elif sub == "charge_plus_recover":
			if boss.state == Boss.State.IDLE:
				verify(in_tol(tick - mark_tick, Boss.CHARGE_PLUS_RECOVER, 2), "Flame Charge+ recovers in 0.4 s")
				# Defeat the boss and check the zone clear.
				boss.health.kill()
				sub = "to_clear"
				mark_tick = tick
		elif sub == "to_clear":
			if tick - mark_tick >= 2:
				verify(stage.state == Stage.WON, "defeating VRAEL clears the zone")
				verify(stage.kills == 12 and stats.kills == 12, "the boss counts as the twelfth kill")
				verify(stage.boss == null, "the boss leaves the stage")
				verify(stage.boss_grade == "S" and stage.boss_bonus_essence == 150 and stage.boss_bonus_xp == 250, "a fast two-move boss kill earns rank S and its drop bonus")
				verify(stage.boss_moves == [&"light", &"heavy"], "the boss rank keeps the moves that hit it")
				verify(stage.essence.amount == 485 and stats.essence_earned == 485, "the boss pays 200 base plus 150 rank S essence on top of the waves")
				verify(hud.result_visible and hud.result_title == "ZONE CLEAR", "the result panel says ZONE CLEAR")
				verify(hud.result_lines.size() == 7 and hud.result_lines[0] == "KILLS 12 / 12", "the panel shows twelve kills and the rank line")
				verify(hud.result_lines[5] == "ESSENCE 485", "the panel shows the boss reward and bonus")
				verify(hud.result_lines[6] == "VRAEL RANK S   +150 ESSENCE   +250 XP", "the panel shows the VRAEL rank and drop bonus")
				verify(hud.result_rank == "S" and hud.result_bonus_essence == 150 and hud.result_bonus_xp == 250, "the HUD keeps the rank for the clear splash")
				phase = 2
				t = 0
		return false

	if phase == 2:
		t += 1
		if t == 2:
			verify(pools().is_empty(), "fire pools end with the zone")
			verify(pools_freed == false, "pool cleanup seen once")
			pools_freed = true
		elif t == 4:
			preload("res://tests/finish_run.gd").finish(self, bool(missed))
		return false
	return false
