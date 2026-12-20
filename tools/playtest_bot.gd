extends SceneTree

# A bot player for the stage. It drives the real scene with injected keyboard
# input (the same path a person uses), plays a run to the result panel, and
# writes a short review to docs/stage-01/playtest-<profile>.md.
#
# Run:
#   godot --headless --fixed-fps 60 --script tools/playtest_bot.gd -- --profile=aggressive
# Profiles: aggressive, cautious, masher.

## Four courtyards and the boss is a longer run than one arena was: the bot also
## walks between them now, so the cap covers the walking as well as the fights.
const MAX_TICKS := 60 * 240
const PROFILES := ["aggressive", "cautious", "masher"]
const PAUSE_AT := 240

var profile := "aggressive"
var rng := RandomNumberGenerator.new()
var tick := 0
var started := false
var finished := false
var won := false
var timed_out := false
var exit_tick := 0

var stage: Stage
var actor
var hud
var held := {}
var release_next: Array = []

# Play records.
var damage_taken := 0.0
var hits_on_player := 0
## Damage taken while the player was standing still against damage taken on the
## move. A hit that lands on a standing body is the profile's mistake; one that
## lands on a moving body is the fight's, and the split is what tells the two
## apart instead of guessing which number to soften.
## Whether the player was walking on its own input before this frame's damage.
## Sampling velocity inside the damage handler measures the knockback of the hit
## being recorded, not what the player was doing, so the input state is read at
## the top of the frame instead.
var was_moving := false
var damage_still := 0.0
var damage_moving := 0.0
var hits_still := 0
var hits_moving := 0
var swings := 0
var hits := 0
var blinks := 0
var first_contact := -1
var first_kill := -1
var last_kill := -1
var kill_ticks: Array = []
var wave_start := {}
var wave_done := {}
var down_ticks: Array = []
var retreat_ticks := 0
var route_ticks := 0
var dodge_ticks := 0
var idle_ticks := 0
var pause_spent := 0
var pause_tested := false
var pause_state := 0
var pause_mark := Vector3.ZERO
var pause_move := 0.0
var pause_start_tick := 0
var heavy_cycle := 0
var wander := Vector3.RIGHT
var wander_until := 0
var max_enemies := 0
var notes: Array = []
var last_pending := false
var last_gap := 0.0
var last_dot := 0.0
var misses := 0
var miss_gap_sum := 0.0
var kills_by_kind := {}
var hits_by_kind := {}
var attacks_by_kind := {}
var max_attackers := 0
var miss_dot_sum := 0.0
var purchases: Array = []
var buy_next_tick := 0
## Scene to play. Zone 2 onwards has its own arena, so the run is not always
## City Breach: `--scene=res://ruin_den.tscn`.
var scene_path := "res://city_breach.tscn"
## Capture aid, never used to judge difficulty: keeps the hunter's health full so
## a run keeps walking the whole zone while it is being filmed.
var ghost := false
var cards_picked: Array = []
var card_index := -1
var next_step_tick := 0


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--profile="):
			profile = arg.trim_prefix("--profile=")
		if arg.begins_with("--scene="):
			scene_path = arg.trim_prefix("--scene=")
		if arg == "--ghost":
			ghost = true
	if not PROFILES.has(profile):
		profile = "aggressive"
	rng.seed = hash(profile)
	change_scene_to_file(scene_path)


func _physics_process(_delta):
	if not current_scene:
		return false
	tick += 1
	if tick == 1:
		# Connect before the title releases the stage, so wave 1 is recorded.
		start_run()
		# Begin the stage from the title screen with a real Enter key press.
		key(KEY_ENTER, true)
		key(KEY_ENTER, false)
		Input.flush_buffered_events()
	if not started:
		return false
	release_taps()
	was_moving = bool(held.get(KEY_A, false) or held.get(KEY_D, false)
		or held.get(KEY_W, false) or held.get(KEY_S, false))
	if finished:
		if tick - exit_tick >= 20:
			report()
		return false
	if tick > MAX_TICKS:
		timed_out = true
		note("The run did not end within %d s." % (MAX_TICKS / 60))
		finish(false)
		return false
	run_pause_test()
	decide()
	if ghost and actor != null and actor.health != null and not actor.health.is_dead:
		actor.health.set_health(actor.health.max_health)
	return false


func start_run() -> void:
	started = true
	stage = current_scene.get_node("Stage")
	actor = current_scene.get_node("Dabik")
	hud = current_scene.get_node("HUD/Overlay")
	actor.attack.swung.connect(_on_swing)
	actor.attack.hit_landed.connect(_on_hit)
	actor.health.damaged.connect(_on_damaged)
	actor.get_node("Respawn").death_started.connect(_on_down)
	stage.enemy_spawned.connect(_on_spawned)
	stage.wave_started.connect(_on_wave)
	stage.enemy_killed.connect(_on_kill)
	stage.finished.connect(_on_finished)
	if stage.upgrades:
		stage.upgrades.bought.connect(_on_bought)
	if stage.cards:
		stage.cards.picked.connect(_on_card_picked)
	stage.boss_started.connect(_on_boss_spawned)
	print("BOT ", profile, " started, stage ", stage.state, " wave ", stage.wave)


func _on_swing(_origin: Vector3, toward: Vector3, _heavy: bool) -> void:
	# hit_landed for the last swing would have arrived before this call, so a
	# swing still pending here missed.
	if last_pending:
		misses += 1
		miss_gap_sum += last_gap
		miss_dot_sum += last_dot
	swings += 1
	var target = nearest()
	if target:
		var to := flat_to(target.global_position)
		last_gap = to.length()
		var aim := Vector3(toward.x, 0.0, toward.z)
		last_dot = to.normalized().dot(aim.normalized()) if to.length() > 0.01 and aim.length() > 0.01 else 0.0
	else:
		last_gap = 99.0
		last_dot = 0.0
	last_pending = true


func _on_hit(_target: Node, _damage: float, _at: Vector3) -> void:
	hits += 1
	last_pending = false


func _on_damaged(amount: float, _source: Node, _knockback: Vector3) -> void:
	damage_taken += amount
	hits_on_player += 1
	if was_moving:
		damage_moving += amount
		hits_moving += 1
	else:
		damage_still += amount
		hits_still += 1
	if _source != null and _source.get("kind") != null:
		var kind := str(_source.get("kind"))
		hits_by_kind[kind] = hits_by_kind.get(kind, 0) + 1
	if first_contact < 0:
		first_contact = tick


func _on_down() -> void:
	if not finished:
		down_ticks.append(tick)


func _on_spawned(enemy: Enemy) -> void:
	enemy.attacked.connect(_on_attack.bind(enemy))
	enemy.health.died.connect(_on_enemy_died.bind(enemy))


func _on_enemy_died(_source: Node, enemy: Enemy) -> void:
	if not is_instance_valid(enemy):
		return
	var kind := str(enemy.kind)
	kills_by_kind[kind] = kills_by_kind.get(kind, 0) + 1


func _on_attack(_at: Vector3, enemy: Enemy) -> void:
	if not is_instance_valid(enemy):
		return
	var kind := str(enemy.kind)
	attacks_by_kind[kind] = attacks_by_kind.get(kind, 0) + 1


func _on_wave(index: int, _total: int, _count: int) -> void:
	if index > 1 and wave_start.has(index - 1) and not wave_done.has(index - 1):
		wave_done[index - 1] = tick - int(wave_start[index - 1])
	wave_start[index] = tick


func _on_kill(_kills: int) -> void:
	if first_kill < 0:
		first_kill = tick
	last_kill = tick
	kill_ticks.append(tick)


func _on_finished(result: bool) -> void:
	finish(result)


func _on_bought(id: StringName, level: int) -> void:
	purchases.append("%s LV %d" % [stage.upgrades.title_of(id), level])


func _on_card_picked(id: StringName, _level: int) -> void:
	cards_picked.append(stage.cards.title_of(id))


func _on_boss_spawned(boss: Boss) -> void:
	boss.health.died.connect(_on_boss_died)


func _on_boss_died(_source: Node) -> void:
	kills_by_kind["boss"] = kills_by_kind.get("boss", 0) + 1


func finish(result: bool) -> void:
	if finished:
		return
	finished = true
	won = result
	exit_tick = tick
	for code in held.keys():
		if held[code]:
			key(code, false)
	held.clear()
	release_all_taps()
	if not wave_start.is_empty():
		var last := 0
		for index in wave_start.keys():
			last = maxi(last, int(index))
		if not wave_done.has(last) and wave_start.has(last):
			wave_done[last] = tick - int(wave_start[last])
	if stage.enemies.size() > max_enemies:
		max_enemies = stage.enemies.size()


# --- input -------------------------------------------------------------

func key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)


func hold(code: Key, down: bool) -> void:
	if held.get(code, false) == down:
		return
	held[code] = down
	key(code, down)


func tap(code: Key) -> void:
	key(code, true)
	release_next.append(code)
	if code == KEY_SHIFT:
		blinks += 1


func release_taps() -> void:
	if release_next.is_empty():
		return
	for code in release_next:
		key(code, false)
	release_next.clear()


func release_all_taps() -> void:
	release_taps()


func steer(dir: Vector3) -> void:
	var flat := Vector3(dir.x, 0.0, dir.z)
	if flat.length() > 0.01:
		flat = flat.normalized()
	hold(KEY_D, flat.x > 0.38)
	hold(KEY_A, flat.x < -0.38)
	hold(KEY_S, flat.z > 0.38)
	hold(KEY_W, flat.z < -0.38)


# --- play --------------------------------------------------------------

func flat_to(target: Vector3) -> Vector3:
	var v: Vector3 = target - actor.global_position
	v.y = 0.0
	return v


func kind_line(counts: Dictionary) -> String:
	if counts.is_empty():
		return "none"
	var parts := []
	for kind in ["grunt", "ranged", "bruiser"]:
		if counts.has(kind):
			parts.append("%s %d" % [kind, counts[kind]])
	for kind in counts.keys():
		if not ["grunt", "ranged", "bruiser"].has(kind):
			parts.append("%s %d" % [kind, counts[kind]])
	return ", ".join(parts)


func survivors() -> String:
	var parts := []
	for enemy in stage.enemies:
		if is_instance_valid(enemy):
			parts.append("%s at %.1f" % [str(enemy.kind), flat_to(enemy.global_position).length()])
	if stage.boss != null and is_instance_valid(stage.boss) and stage.boss.alive:
		parts.append("boss at %.1f" % flat_to(stage.boss.global_position).length())
	return ", ".join(parts) if not parts.is_empty() else "none"


func nearest():
	var best = null
	var gap := INF
	var bodies: Array = []
	for enemy in stage.enemies:
		bodies.append(enemy)
	if stage.boss != null and is_instance_valid(stage.boss) and stage.boss.alive:
		bodies.append(stage.boss)
	for enemy in bodies:
		if is_instance_valid(enemy) and enemy.alive:
			var d := flat_to(enemy.global_position).length()
			if d < gap:
				gap = d
				best = enemy
	return best


func run_pause_test() -> void:
	if not pause_tested:
		if pause_state == 0 and tick >= PAUSE_AT:
			if finished or stage.state != Stage.RUNNING:
				pause_tested = true
				return
			tap(KEY_ESCAPE)
			pause_state = 1
			pause_start_tick = tick
		elif pause_state == 1 and tick == pause_start_tick + 1:
			# One frame after the key, so the mark is a paused position.
			pause_mark = actor.global_position
		elif pause_state == 1 and tick >= pause_start_tick + 21:
			pause_move = actor.global_position.distance_to(pause_mark)
			tap(KEY_ESCAPE)
			pause_spent = tick - pause_start_tick
			pause_state = 2
			pause_tested = true


func decide() -> void:
	# A level-up card pick pauses the tree. Pick with real key presses.
	var screen := current_scene.get_node_or_null("HUD/CardScreen") as CardScreen
	if screen and screen.active:
		play_cards(screen)
		return
	if paused:
		# The tree is paused; the bot just waits for the resume key.
		return
	# A cleared wave opens the route: the stage waits for the player to walk into
	# the next courtyard before the next wave, so the bot walks it the way a
	# person does instead of standing in the one it just emptied.
	if stage.route_open:
		walk_route()
		return
	try_buy()
	if stage.director:
		max_attackers = maxi(max_attackers, stage.director.attackers().size())
	var target = nearest()
	if target and stage.enemies.size() > max_enemies:
		max_enemies = stage.enemies.size()
	match profile:
		"aggressive":
			play_aggressive(target)
		"cautious":
			play_cautious(target)
		_:
			play_masher()


func play_cards(screen: CardScreen) -> void:
	if card_index < 0:
		var want: Array = []
		match profile:
			"aggressive":
				want = [&"stat-sharpened-edge", &"dabik-phantom-trail", &"dabik-double-blink"]
			"cautious":
				want = [&"stat-iron-skin", &"dabik-soul-siphon", &"stat-swift-soles"]
			_:
				want = [&"stat-swift-soles", &"stat-iron-skin", &"dabik-soul-siphon"]
		card_index = 0
		for id in want:
			if screen.choices.has(id):
				card_index = screen.choices.find(id)
				break
	if screen.selected == card_index:
		tap(KEY_ENTER)
		card_index = -1
	else:
		tap(KEY_RIGHT)


func try_buy() -> void:
	# Buy the first affordable upgrade in the order the profile prefers.
	var upgrades: Upgrades = stage.upgrades
	if upgrades == null or stage.state != Stage.RUNNING or tick < buy_next_tick:
		return
	var order: Array = []
	match profile:
		"aggressive":
			order = [&"blades", &"iron"]
		"cautious":
			order = [&"iron", &"blades"]
		_:
			order = [&"blades", &"iron"] if (tick / 30) % 2 == 0 else [&"iron", &"blades"]
	for id in order:
		if upgrades.can_buy(id):
			tap(KEY_1 if id == &"blades" else KEY_2)
			buy_next_tick = tick + 8
			return


## A body winding up within reach is the one hit worth not taking. The bot used
## to walk straight into it, which is why nearly every hit it took landed while
## it was "moving": moving at the enemy is not the same as getting out of its way.
func winding_at_hand() -> Enemy:
	for enemy in stage.enemies:
		if not is_instance_valid(enemy) or not enemy.alive:
			continue
		if enemy.state != Enemy.State.TELEGRAPH:
			continue
		if flat_to(enemy.global_position).length() <= 2.6:
			return enemy
	return null


## Steps out of a wind-up's arc: away from it, and to one side so a second body
## behind cannot simply take the space.
func dodge(enemy: Enemy) -> void:
	var away := -flat_to(enemy.global_position).normalized()
	var side := Vector3(-away.z, 0.0, away.x)
	if (tick / 24) % 2 == 0:
		side = -side
	steer(side * 0.85 + away * 0.55)
	dodge_ticks += 1


## Casts Shadow Step when the target is in spell range and it is ready.
func try_step(gap: float) -> void:
	if tick < next_step_tick or gap > 5.5:
		return
	var magic := actor.get_node_or_null("Magic") as Magic
	if magic and magic.can_cast(Magic.STEP):
		tap(KEY_E)
		next_step_tick = tick + 6


## Walks east along the street until the stage opens the next courtyard. The
## threshold only opens once the player is on the far side of the lane — the
## near side stays walled until the courtyard behind is empty — so the bot walks
## east and hugs that side instead of charging the wall in a straight line.
func walk_route() -> void:
	route_ticks += 1
	var far := clampf((-4.0 - actor.global_position.z) * 0.25, -1.0, 1.0)
	steer(Vector3(1.0, 0.0, far))


func play_aggressive(target) -> void:
	var winding := winding_at_hand()
	if winding != null:
		dodge(winding)
		return
	if target == null:
		# No enemy yet: hold the middle of the deck.
		steer(-flat_to(Vector3(0, 0, 0)))
		idle_ticks += 1
		return
	var to := flat_to(target.global_position)
	var gap := to.length()
	try_step(gap)
	if gap > 1.5:
		steer(to)
		if gap > 3.6 and actor.cooldown <= 0:
			tap(KEY_SHIFT)
	else:
		steer(Vector3.ZERO)
	if gap <= 1.75 and actor.attack.cooldown_left <= 0.0:
		if heavy_cycle % 3 == 2:
			tap(KEY_K)
		else:
			tap(KEY_J)
		heavy_cycle += 1


func play_cautious(target) -> void:
	var winding := winding_at_hand()
	if winding != null:
		dodge(winding)
		return
	if target == null:
		steer(-flat_to(Vector3(0, 0, 0)))
		idle_ticks += 1
		return
	var to := flat_to(target.global_position)
	var gap := to.length()
	try_step(gap)
	var low: bool = actor.health.current_health < 45.0
	if low and gap < 4.5:
		retreat_ticks += 1
		steer(-to)
		if gap < 2.4 and actor.cooldown <= 0:
			tap(KEY_SHIFT)
		return
	if gap > 2.1:
		steer(to)
	elif gap < 1.4:
		steer(-to)
	else:
		steer(Vector3.ZERO)
	if gap <= 2.25 and actor.attack.cooldown_left <= 0.0:
		tap(KEY_J)


func play_masher() -> void:
	if tick >= wander_until:
		wander_until = tick + rng.randi_range(8, 26)
		var angle := rng.randf_range(-0.6, 0.6)
		wander = Vector3(cos(angle), 0.0, sin(angle))
		if rng.randf() < 0.35:
			wander.z = -wander.z
	steer(wander)
	if tick % rng.randi_range(12, 22) == 0:
		tap(KEY_J if rng.randf() < 0.75 else KEY_K)
	if tick % 140 == 0:
		tap(KEY_SPACE)
	if tick % 97 == 0:
		tap(KEY_SHIFT)


# --- review ------------------------------------------------------------

func note(text: String) -> void:
	notes.append(text)


func seconds(ticks: int) -> String:
	return "%.1f s" % (ticks / 60.0)


func report() -> void:
	var earned := 0
	var left := 0
	if stage.stats:
		earned = stage.stats.essence_earned
	if stage.essence:
		left = stage.essence.amount
	if stage.enemies.size() > max_enemies:
		max_enemies = stage.enemies.size()
	if last_pending:
		misses += 1
		miss_gap_sum += last_gap
		miss_dot_sum += last_dot
	var miss_gap := 0.0 if misses == 0 else miss_gap_sum / misses
	var miss_dot := 0.0 if misses == 0 else miss_dot_sum / misses
	var landed := maxi(0, swings - misses)
	var rate := 0.0 if swings == 0 else 100.0 * landed / swings
	var longest_gap := 0
	if not kill_ticks.is_empty():
		longest_gap = int(kill_ticks[0])
		for i in range(1, kill_ticks.size()):
			longest_gap = maxi(longest_gap, int(kill_ticks[i]) - int(kill_ticks[i - 1]))
		var tail: int = int(exit_tick) - int(kill_ticks[kill_ticks.size() - 1])
		longest_gap = maxi(longest_gap, tail)
	var result := "ZONE CLEAR" if won else "STAGE FAILED"
	if timed_out:
		result = "TIMEOUT"
	elif won and stage.state == Stage.WON:
		result = "ZONE CLEAR"
	elif not won and stage.state == Stage.LOST:
		result = "STAGE FAILED"
	elif not won and not timed_out:
		# The bot stopped itself (should not happen); say so plainly.
		result = "BOT STOPPED"

	# Simple rules that turn the numbers into review lines.
	if timed_out:
		note("The run did not end in 150 s. Kills %d of %d, still standing: %s." % [stage.kills, stage.kill_total(), survivors()])
	elif won and down_ticks.is_empty() and hits_on_player <= 1:
		note("Too easy: the stage cleared with almost no damage taken.")
	elif won and down_ticks.size() >= 2:
		note("Close run: the player went down %d times." % down_ticks.size())
	if won and stage.boss_grade == "C":
		note("Boss rank C: the boss took long or the fight used few moves.")
	elif won and stage.boss_grade == "S":
		note("Boss rank S: fast kill with a varied moveset.")
	if swings > 0 and rate < 35.0:
		note("Many swings miss: only %d of %d landed." % [landed, swings])
	if misses > 0 and miss_gap > 2.7:
		note("Missed swings were out of reach: mean gap %.2f at a miss (light reach ends at 2.7)." % miss_gap)
	if misses > 0 and miss_dot < 0.8:
		note("Missed swings often pointed away from the enemy: mean aim %.2f (1.0 is straight at it)." % miss_dot)
	if hits_still > hits_moving * 2 and hits_still >= 6:
		note("Most damage landed while the profile stood still (%d hits for %.0f): the bot trades rather than dodges." % [hits_still, damage_still])
	elif hits_moving > hits_still and hits_moving >= 6:
		note("Most damage landed on a moving player (%d hits for %.0f): the telegraphs are being lost in the crowd." % [hits_moving, damage_moving])
	if hits_on_player > 0 and first_contact == 0:
		note("The player was hit at the first tick of the run.")
	if first_contact >= 0 and first_kill >= 0 and first_contact < first_kill:
		note("The first enemy reached the player before the first kill.")
	if blinks == 0 and profile == "aggressive":
		note("The bot never blinked.")
	if pause_tested and pause_move > 0.001:
		note("The player moved during the pause: %.2f units." % pause_move)
	if not pause_tested:
		note("The pause test did not run: the stage ended before %s." % seconds(PAUSE_AT))
	if purchases.is_empty() and earned >= Upgrades.BASE_COST:
		note("The run earned %d essence but the bot bought no upgrade." % earned)
	elif left >= Upgrades.BASE_COST:
		note("The run ended with %d essence unspent." % left)
	if stage.deaths >= stage.max_deaths and not won:
		note("The stage ended on the down limit (%d of %d)." % [stage.deaths, stage.max_deaths])
	if notes.is_empty():
		note("No problems found by the review rules.")

	var lines := PackedStringArray()
	lines.append("# Bot playtest: %s" % profile)
	lines.append("")
	lines.append("Bot: `tools/playtest_bot.gd -- --profile=%s --scene=%s`, headless, 60 fps." % [profile, scene_path])
	lines.append("Run on the real scene with keyboard input events, the same path a person uses.")
	lines.append("")
	lines.append("| Measure | Value |")
	lines.append("|---|---|")
	lines.append("| Result | %s |" % result)
	lines.append("| Result time | %s |" % seconds(exit_tick))
	lines.append("| Kills | %d / %d |" % [stage.kills, stage.kill_total()])
	lines.append("| Kills by kind | %s |" % kind_line(kills_by_kind))
	lines.append("| Downs | %d / %d |" % [stage.deaths, stage.max_deaths])
	lines.append("| Hits taken | %d |" % hits_on_player)
	lines.append("| Hits taken on the move / standing | %d / %d, %.0f / %.0f damage |"
		% [hits_moving, hits_still, damage_moving, damage_still])
	lines.append("| Hits taken by kind | %s |" % kind_line(hits_by_kind))
	lines.append("| Attacks fired by kind | %s |" % kind_line(attacks_by_kind))
	lines.append("| Most attackers at once | %d |" % max_attackers)
	lines.append("| Damage taken | %d |" % roundi(damage_taken))
	lines.append("| Swings | %d |" % swings)
	lines.append("| Swings that landed | %d (%.0f%%) |" % [landed, rate])
	lines.append("| Hits landed | %d (one swing can hit two) |" % hits)
	lines.append("| Missed swings | %d, mean gap %.2f, mean aim %.2f |" % [misses, miss_gap, miss_dot])
	lines.append("| Blinks | %d |" % blinks)
	lines.append("| Most enemies at once | %d |" % max_enemies)
	lines.append("| First hit taken | %s |" % (seconds(first_contact) if first_contact >= 0 else "never"))
	lines.append("| First kill | %s |" % (seconds(first_kill) if first_kill >= 0 else "none"))
	lines.append("| Longest time without a kill | %s |" % seconds(longest_gap))
	var wave_line := []
	for index in wave_done.keys():
		wave_line.append("wave %d: %s" % [index, seconds(int(wave_done[index]))])
	lines.append("| Wave times | %s |" % (", ".join(wave_line) if not wave_line.is_empty() else "none"))
	lines.append("| Essence earned | %d |" % earned)
	lines.append("| Essence spent | %d |" % maxi(0, earned - left))
	lines.append("| Essence left | %d |" % left)
	lines.append("| Upgrades bought | %s |" % (", ".join(purchases) if not purchases.is_empty() else "none"))
	lines.append("| Cards picked | %s |" % (", ".join(cards_picked) if not cards_picked.is_empty() else "none"))
	if stage.boss_grade != "":
		var moves: Array = []
		for move in stage.boss_moves:
			moves.append(str(move))
		lines.append("| Boss fight time | %.1f s |" % stage.boss_fight_time)
		lines.append("| Boss moves that hit | %s |" % (", ".join(moves) if not moves.is_empty() else "none"))
		lines.append("| Boss rank | %s (+%d essence, +%d xp) |" % [stage.boss_grade, stage.boss_bonus_essence, stage.boss_bonus_xp])
	if dodge_ticks > 0:
		lines.append("| Stepped out of a wind-up | %s |" % seconds(dodge_ticks))
	if route_ticks > 0:
		lines.append("| Route walked | %s on foot between courtyards |" % seconds(route_ticks))
	if pause_tested:
		lines.append("| Pause test | paused %s at %s, moved %.2f units while paused |" % [seconds(pause_spent), seconds(pause_start_tick), pause_move])
	else:
		lines.append("| Pause test | did not run |")
	if not down_ticks.is_empty():
		var down_line := []
		for at in down_ticks:
			down_line.append(seconds(int(at)))
		lines.append("| Downs at | %s |" % ", ".join(down_line))
	lines.append("")
	lines.append("## Review")
	lines.append("")
	for line in notes:
		lines.append("- " + line)
	lines.append("")

	var path := "res://docs/stage-01/playtest-%s.md" % profile
	var file := FileAccess.open(ProjectSettings.globalize_path(path), FileAccess.WRITE)
	if file:
		file.store_string("\n".join(lines) + "\n")
		file.close()
		print("SAVED ", path)
	else:
		print("ERROR could not write ", path)
	print("BOT ", profile, " ", result, " time=", seconds(exit_tick), " kills=", stage.kills, " downs=", stage.deaths, " hits=", hits_on_player, " swings=", swings, " landed=", hits)
	for line in notes:
		print("NOTE ", line)
	print("NOTE landed swings ", landed, " hits ", hits, " misses ", misses)
	quit(0)
