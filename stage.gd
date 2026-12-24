class_name Stage
extends Node

## Runs the stage as a short match: waves of enemies, a kill count, a clock and
## a win or a loss. Each wave is a list of enemy kinds, spawned from the
## `Marker3D` children of this node and handled by one `EnemyDirector`, which
## caps how many enemies may attack at once and gives every enemy its own slot
## around the player. The player wins by defeating the boss and loses when
## the down count reaches `max_deaths`.
##
## The stage starts by itself when the scene loads. A suite that needs an empty
## stage calls `stop()`. When a `Stats` child (`RunStats`) is present, the stage
## keeps a record of kills, downs, damage dealt, damage taken and time in it.
## When `Essence` and `Upgrades` children are present, each kill pays the
## reward of the enemy into the wallet and the upgrades spend it on the player.

## A wave began. `index` starts at 1.
signal wave_started(index: int, total: int, count: int)
## An enemy joined the fight.
signal enemy_spawned(enemy: Enemy)
## The zone boss entered the fight after the last wave.
signal boss_started(boss: Boss)
## The kill count changed.
signal enemy_killed(kills: int)
## A value the HUD shows changed: wave, kills, time or downs.
signal changed
## The run ended. `won` is true for a cleared stage.
signal finished(won: bool)

const IDLE := "idle"
const RUNNING := "running"
const WON := "won"
const LOST := "lost"
## Enemies per wave, in order, for zone 1 — the set the design notes authored:
## grunts pressure, the ranged unit holds distance, the bruiser tanks. The waves a
## run actually fields come from `ZoneContent.waves_for(zone)`, and this constant
## stays as the zone 1 row other code reads.
const WAVES := [
	[&"grunt", &"grunt", &"grunt", &"grunt"],
	[&"ranged", &"grunt", &"grunt", &"grunt"],
	[&"grunt", &"grunt", &"bruiser"],
]
## Spawn pacing per wave, as a multiplier on `spawn_gap`. The opening wave
## keeps the base gap so its first contact lands quickly; from the second
## wave on, bodies arrive far enough apart that each new arrival can be read
## against the fight already running, and the pressure climbs with the wave
## instead of starting at its ceiling.
const SPAWN_WAVE_MULT := [1.0, 1.4, 1.0]
## Family a wave arrives as, by zone. Zone 1 is the set the design notes
## authored and stays the authored bodies; every later zone is that same set
## wearing the zone. See `EnemyBreed`.
const ZONE_BREED := {
	1: EnemyBreed.STANDARD,
	2: EnemyBreed.ZONE,
	3: EnemyBreed.ZONE,
	4: EnemyBreed.ZONE,
}
## How many of a wave arrive corrupted, taken from the back of the spawn order so
## the elite is the last thing to walk in.
const CORRUPTED_BY_ZONE := {1: 0, 2: 0, 3: 1, 4: 2}
## Husks a wave carries by zone. Zone 1 keeps the authored three bodies: the
## ground-denial body arrives with the zone that has ground to deny.
const HUSKS_BY_ZONE := {1: 0, 2: 1, 3: 1, 4: 2}
## Element each zone speaks in: its ground hazards, its ranged bolts and the
## motes its husks leave. The Ruin Den burns, the Shadow Core bleeds violet, the
## Vault tears, the Thunder Spire throws lightning.
const ELEMENT_BY_ZONE := {
	1: Elements.FLAME,
	2: Elements.SHADOW,
	3: Elements.VOID,
	4: Elements.LIGHTNING,
}
## Kills zone 1 asks for, for the callers that cannot reach a live stage. A run
## reads `kill_total()`, which sums the zone's own waves, its husks and its boss.
const TOTAL := 12
## Boss scene used after the last wave when the zone has none of its own.
## `ZoneContent.boss_scene_for()` decides per zone. ZARTH is built for the Ruin
## Den; KIBAD and THYXIS are designed and not built, so those zones end on VRAEL.
const BOSS_SCENE := preload("res://vrael.tscn")
## Where the boss enters the lane, deep on the right side.
const BOSS_SPAWN := Vector3(11.2, 0.0, -0.6)
## Spawn points used when this node has no Marker3D children.
const FALLBACK_POINTS := [
	Vector3(-11, 0.2, 1.6),
	Vector3(11, 0.2, 0.6),
	Vector3(-13, 0.2, -2.4),
	Vector3(13, 0.2, -1.8),
]
## Scenes used when the matching export is left empty.
const GRUNT_SCENE := preload("res://grunt.tscn")
const RANGED_SCENE := preload("res://ranged.tscn")
const BRUISER_SCENE := preload("res://bruiser.tscn")
## Element each later zone pours into the ground hazard its husks leave. Zone 1
## keeps the fire pool its husk scene was built with; the Ruin Den keeps the
## flame, the Shadow Core leaves a void rift and the Thunder Spire a storm field.
const ZONE_HAZARD := {
	2: Elements.FLAME,
	3: Elements.VOID,
	4: Elements.LIGHTNING,
}
## Ground-hazard scene by element, as a resource path. Elements without a
## ground hazard are absent.
const HAZARD_SCENES := {
	&"flame": "res://fire_pool.tscn",
	&"void": "res://void_zone.tscn",
	&"lightning": "res://storm_zone.tscn",
}

## Scene for `grunt` spawns.
@export var grunt_scene: PackedScene
## Scene for `ranged` spawns.
@export var ranged_scene: PackedScene
## Scene for `husk` spawns.
@export var husk_scene: PackedScene
## Scene used when `husk_scene` is unset.
const HUSK_SCENE := preload("res://husk.tscn")
## Scene for `bruiser` spawns.
@export var bruiser_scene: PackedScene
## Start the first wave when the scene loads.
@export var autostart := true
## Downs that end the run in a loss.
@export var max_deaths := 3
## Seconds between two spawns in the same wave. Each wave multiplies this by
## its row in `SPAWN_WAVE_MULT`.
@export var spawn_gap := 0.6
## City Breach connects arenas. Standalone combat scenes can use timed waves.
@export var walk_between_waves := false
const BLOCK := 36.0
# Southern edge of each fighting floor. Transfer lanes stay on the road.
const SOUTH := [18.1, 14.0, 11.5, 17.5]
var block_x := 0.0
var route_open := false
## Delay between waves for single-arena stages. The breather a fight needs
## between rounds: long enough to spend essence and take a breath, short
## enough that the pause never stalls the run.
@export var wave_gap := 2.4
## Delay before the entrance once the final approach is crossed.
@export var boss_gap := 1.2
## Enemies allowed to attack at the same time.
@export var attackers := 2
## Playfield in x and z. Enemy slots are kept inside it.
@export var slot_bounds := Rect2(-15.0, -3.6, 30.0, 7.2)
## Zone number from 1 (easiest) to 4 (hardest). Raises enemy health, damage,
## XP and essence by the `ZoneCurve` row for that zone. Stage 01 is zone 1.
@export_range(1, 4) var zone := 1

## IDLE, RUNNING, WON or LOST.
var state := IDLE
## Current wave, 1-based. 0 before the start.
var wave := 0
## Enemies killed in this run.
var kills := 0
## Times the player went down in this run.
var deaths := 0
## Run time in seconds. Stops when the run ends.
var elapsed := 0.0
## Live enemies.
var enemies: Array[Enemy] = []
## Player node the enemies walk to.
var player: Node3D
## Run record fed by this stage. Null when the scene has no `Stats` child.
var stats: RunStats
## Spendable essence of this run. Null when the scene has no `Essence` child.
var essence: Essence
## Upgrades bought with essence. Null when the scene has no `Upgrades` child.
var upgrades: Upgrades
## Hunter XP and level of this run. Null when the scene has no `Levels` child.
var levels: Levels
## Level-up cards of this run. Null when the scene has no `Cards` child.
var cards: Cards
## Dabik's shadow magic. Null when the player has no `Magic` child.
var magic: Magic
## Live zone boss. Null during the waves and after the fight.
var boss: Boss
## Rank of the boss kill: S, A, B or C. Empty until the boss dies.
var boss_grade := ""
## Seconds from the boss entrance to its death.
var boss_fight_time := 0.0
## Player moves that damaged the boss: light, heavy, step, trail.
var boss_moves: Array[StringName] = []
## Times the player went down during the boss fight.
var boss_downs := 0
## Bonus essence from the boss rank.
var boss_bonus_essence := 0
## Bonus XP from the boss rank.
var boss_bonus_xp := 0
## Attack tokens and position slots for the live enemies.
var director: EnemyDirector
## Active weapon applied to the player for this zone.
var weapon: Dictionary = Weapons.starter_item()

var _queue: Array[Dictionary] = []
var _spawn_timer := 0.0
var _gap_timer := 0.0
var _waiting_for_wave := false
var _waiting_for_boss := false
var _boss_timer := 0.0
var _shown_second := -1
var _last_heavy := false


@onready var entrance = get_node_or_null("../HUD/BossEntrance")


## A zone may stage its boss behind a reveal panel or simply have him walk in.
## The panel is optional, so every call into it is gated on it being scripted:
## a plain Control in that slot must fall through to the direct spawn.
func _has_entrance() -> bool:
	return entrance != null and entrance.has_method("begin") and entrance.has_signal("finished")

func _ready() -> void:
	# A zone whose boss has no entrance sequence of its own still has to be able
	# to spawn him: the panel is only a stage for the reveal when it carries one.
	if _has_entrance():
		entrance.finished.connect(_spawn_boss)
	player = get_node_or_null("../Dabik") as Node3D
	stats = get_node_or_null("Stats") as RunStats
	essence = get_node_or_null("Essence") as Essence
	upgrades = get_node_or_null("Upgrades") as Upgrades
	levels = get_node_or_null("Levels") as Levels
	cards = get_node_or_null("Cards") as Cards
	if player:
		magic = player.get_node_or_null("Magic") as Magic
		var attack := player.get_node_or_null("Attack") as Attack
		if attack:
			attack.swung.connect(_on_player_swung)
			attack.hit_landed.connect(_on_player_hit)
	director = EnemyDirector.new()
	director.tokens_max = ZoneCurve.scale_tokens(attackers, zone)
	director.bounds = slot_bounds
	var respawn := get_node_or_null("../Dabik/Respawn") as Respawn
	if respawn:
		respawn.death_started.connect(_on_player_down)
	var health := get_node_or_null("../Dabik/Health") as Health
	if health:
		health.damaged.connect(_on_player_damaged)
	apply_active_weapon()
	if autostart:
		start()


## Applies the active slot weapon of the saved climb to the player.
func apply_active_weapon() -> void:
	SaveData.ensure_loaded()
	apply_weapon(SaveData.get_progression().active_weapon())


## Applies `item` to the player: Attack gets damage, cooldowns and reach from
## roll, buffs and traits; Magic gets light-hit mana, Shadow Step damage and
## the clone cooldown buff; maximum health gets the trait and Vital through
## `Upgrades`, which also composes Iron Skin and IRON SKIN on top. Unknown
## items fall back to the starter weapon.
func apply_weapon(item: Dictionary) -> void:
	var use_item := item
	if Weapons.effective(use_item).is_empty():
		use_item = Weapons.starter_item()
	weapon = Weapons.deserialize(Weapons.serialize(use_item))
	if player == null:
		return
	var attack := player.get_node_or_null("Attack") as Attack
	var player_magic := player.get_node_or_null("Magic") as Magic
	if attack:
		attack.set_weapon(weapon)
	if player_magic:
		player_magic.set_weapon(weapon)
	if upgrades:
		upgrades.set_weapon(weapon)


## Begins the first wave. Does nothing when the run already started.
func start() -> void:
	if state != IDLE:
		return
	state = RUNNING
	if walk_between_waves:
		_set_block(0)
	wave = 0
	kills = 0
	deaths = 0
	elapsed = 0.0
	_shown_second = -1
	_waiting_for_boss = false
	_boss_timer = 0.0
	_clear_boss()
	_reset_boss_score()
	set_physics_process(true)
	if cards:
		cards.reset()
	if upgrades:
		upgrades.reset()
	if essence:
		essence.reset()
	if stats:
		stats.reset()
	if levels:
		levels.reset()
	if magic:
		magic.reset()
	changed.emit()
	_next_wave()


## Stops the stage and removes its enemies, with no result. For tests.
func stop() -> void:
	if _has_entrance():
		entrance.cancel()
	for child in get_children():
		if child is AnimatedSprite3D and child.animation == &"dead":
			child.queue_free()
	if state == WON or state == LOST:
		return
	state = IDLE
	if walk_between_waves:
		if block_x > 0: player.position = Vector3.ZERO
		_set_block(0)
	_waiting_for_wave = false
	_waiting_for_boss = false
	_queue.clear()
	_clear_enemies()
	_clear_boss()
	_reset_boss_score()
	if cards:
		cards.reset()
	if upgrades:
		upgrades.reset()
	if essence:
		essence.reset()
	if stats:
		stats.reset()
	if levels:
		levels.reset()
	if magic:
		magic.reset()
	set_physics_process(false)
	changed.emit()


func _set_block(index: int) -> void:
	block_x = BLOCK * index
	route_open = false
	player.set("block_x",block_x)
	player.set("south_limit",SOUTH[index])
	player.set("exit_open",false)
	director.bounds = slot_bounds if index == 0 else Rect2(block_x-15,-3.6,30,SOUTH[index]+3.3)
	var spawn := player.get_node_or_null("Respawn") as Respawn
	if spawn:
		spawn.respawn_point = Vector3.ZERO if index == 0 else Vector3(block_x-8,0,0)


func _physics_process(dt: float) -> void:
	if state != RUNNING:
		return
	elapsed += dt
	if stats:
		stats.elapsed = elapsed
	if boss_alive():
		boss_fight_time += dt
	if int(elapsed) != _shown_second:
		_shown_second = int(elapsed)
		changed.emit()
	if director and player:
		# A live Shadow Clone pulls every enemy slot toward it while it lasts.
		var taunt: Variant = magic.taunt_position() if magic else null
		director.tick(taunt if taunt != null else player.global_position)
	if route_open:
		if player.position.x < block_x + BLOCK - 10 or not player.get("alive") or not (player as CharacterBody3D).is_on_floor():
			return
		_set_block(wave)
		if wave < waves().size():
			_next_wave()
		else:
			_waiting_for_boss = true
			_boss_timer = boss_gap
			changed.emit()
		return
	if _waiting_for_boss:
		_boss_timer -= dt
		if _boss_timer <= 0.0001:
			_waiting_for_boss = false
			if _has_entrance():
				entrance.begin()
			else:
				_spawn_boss()
			return
	if _waiting_for_wave:
		_gap_timer -= dt
		if _gap_timer <= 0.0:
			_waiting_for_wave = false
			_next_wave()
		return
	if not _queue.is_empty():
		_spawn_timer -= dt
		if _spawn_timer <= 0.0:
			_spawn(_queue.pop_front())
			_spawn_timer = spawn_gap * _wave_gap_mult()


func _next_wave() -> void:
	wave += 1
	if wave > waves().size():
		_finish(true)
		return
	var points := _points()
	var kinds: Array = waves()[wave - 1].duplicate()
	# Husks are added to the wave rather than woven into it, so the authored set
	# keeps its order and zone 1 keeps its count.
	for husk in int(HUSKS_BY_ZONE.get(zone, 0)):
		kinds.append(&"husk")
	var breed: StringName = ZONE_BREED.get(zone, EnemyBreed.STANDARD)
	var corrupted := int(CORRUPTED_BY_ZONE.get(zone, 0))
	_queue.clear()
	for i in kinds.size():
		var entry := {"kind": kinds[i], "point": points[i % points.size()], "slot": i}
		entry["breed"] = EnemyBreed.CORRUPTION if i >= kinds.size() - corrupted else breed
		_queue.append(entry)
	_spawn_timer = 0.0
	wave_started.emit(wave, waves().size(), kinds.size())
	changed.emit()


## Spawn pacing multiplier for the wave now entering. Later waves than the
## table covers run at the base gap.
func _wave_gap_mult() -> float:
	if wave <= 0 or wave > SPAWN_WAVE_MULT.size():
		return 1.0
	return float(SPAWN_WAVE_MULT[wave - 1])


func _spawn(entry: Dictionary) -> void:
	var scene := _scene_for(entry.kind)
	if scene == null:
		return
	var enemy := scene.instantiate() as Enemy
	if enemy == null:
		return
	# The enemy lives next to the player, so its default target path works.
	get_parent().add_child(enemy)
	# Bodies are numbered by their slot in the wave, so a restart replays the same
	# leans instead of counting on from the attempt before.
	enemy.spawn_id = int(entry.get("slot", 0))
	enemy.set_breed(entry.get("breed", EnemyBreed.STANDARD), EnemyBreed.tint(
		entry.get("breed", EnemyBreed.STANDARD), zone))
	enemy.zone = zone
	_scale_enemy(enemy)
	enemy.global_position = entry.point
	if block_x > 0:
		enemy.notice_range = maxf(enemy.notice_range,director.bounds.size.length()+2)
	enemy.target = player
	if director:
		director.register(enemy)
	enemy.activate(true)
	enemy.health.died.connect(_on_enemy_died.bind(enemy))
	# Only the player can hurt an enemy, so every enemy hit is damage dealt.
	enemy.health.damaged.connect(_on_enemy_damaged)
	enemies.append(enemy)
	enemy_spawned.emit(enemy)


func _scene_for(kind: StringName) -> PackedScene:
	match kind:
		&"husk":
			return husk_scene if husk_scene else HUSK_SCENE
		&"ranged":
			return ranged_scene if ranged_scene else RANGED_SCENE
		&"bruiser":
			return bruiser_scene if bruiser_scene else BRUISER_SCENE
		_:
			return grunt_scene if grunt_scene else GRUNT_SCENE


func _on_enemy_died(_source: Node, enemy: Enemy) -> void:
	if not enemies.has(enemy):
		return
	enemies.erase(enemy)
	if director:
		director.unregister(enemy)
	kills += 1
	if stats:
		stats.add_kill()
	var reward := ZoneCurve.scale_essence(enemy.essence_reward, zone)
	if reward > 0:
		if essence:
			essence.add(reward)
		if stats:
			stats.add_essence(reward)
	var xp := ZoneCurve.scale_xp(enemy.xp_reward, zone)
	if levels and xp > 0:
		levels.add_xp(xp)
	enemy_killed.emit(kills)
	_show_defeat(enemy.body as AnimatedSprite3D)
	enemy.activate(false)
	enemy.queue_free()
	changed.emit()
	if enemies.is_empty() and _queue.is_empty() and state == RUNNING:
		if walk_between_waves:
			route_open = true
			player.set("exit_open",true)
			changed.emit()
		elif wave >= waves().size():
			if boss == null and not _waiting_for_boss:
				_waiting_for_boss = true
				_boss_timer = boss_gap
				changed.emit()
		else:
			_waiting_for_wave = true
			_gap_timer = wave_gap


func _on_player_down() -> void:
	if state != RUNNING:
		return
	deaths += 1
	if boss_alive():
		boss_downs += 1
	if stats:
		stats.add_down()
	changed.emit()
	if deaths >= max_deaths:
		_finish(false)


func _on_enemy_damaged(amount: float, _source: Node, _knockback: Vector3) -> void:
	if stats and state == RUNNING:
		stats.add_damage_dealt(amount)


func _on_player_damaged(amount: float, _source: Node, _knockback: Vector3) -> void:
	if stats and state == RUNNING:
		stats.add_damage_taken(amount)


func _finish(won: bool) -> void:
	if state != RUNNING:
		return
	state = WON if won else LOST
	_waiting_for_wave = false
	_waiting_for_boss = false
	_queue.clear()
	if cards:
		cards.reset()
	if magic:
		magic.end_clone()
	_clear_enemies()
	# A boss that dies in place keeps its body: its death is the presentation.
	_clear_boss(won and boss != null and boss.stays_on_death)
	changed.emit()
	finished.emit(won)


# Let the artwork finish without leaving a target, collision or attack token.
func _show_defeat(source: AnimatedSprite3D) -> void:
	if not source or not source.sprite_frames or not source.sprite_frames.has_animation("dead"):
		return
	var fall := AnimatedSprite3D.new()
	fall.sprite_frames = source.sprite_frames
	fall.pixel_size = source.pixel_size
	fall.billboard = source.billboard
	fall.alpha_cut = source.alpha_cut
	fall.flip_h = source.flip_h
	fall.offset = source.offset
	add_child(fall)
	fall.global_transform = source.global_transform
	fall.animation_finished.connect(fall.queue_free, CONNECT_ONE_SHOT)
	fall.play("dead")


func _clear_enemies() -> void:
	for enemy in enemies:
		if is_instance_valid(enemy):
			enemy.activate(false)
			enemy.queue_free()
	enemies.clear()
	if director:
		director.clear()


## True while the zone boss is alive.
func boss_alive() -> bool:
	return boss != null and is_instance_valid(boss) and boss.alive and boss.health != null and not boss.health.is_dead


## Live bodies the player's spells and bleed zones may hit: enemies and boss.
func live_targets() -> Array:
	var out := []
	for enemy in enemies:
		if is_instance_valid(enemy) and enemy.health != null and not enemy.health.is_dead:
			out.append(enemy)
	if boss_alive():
		out.append(boss)
	return out


## Opens a ground zone of element `id` at `at` in the arena and returns it.
## `credit` is the body its damage is credited to and `mult` scales its ticks.
## Returns null for an element that has no ground zone (thunder has none yet).
## The zone joins the arena next to the stage's other ground zones and frees
## itself when the run stops.
func open_zone(id: StringName, at: Vector3, credit: Node3D = null, mult: float = 1.0) -> ElementZone:
	var ground: ElementZone = null
	match id:
		Elements.FLAME:
			ground = FirePool.new()
		Elements.SHADOW:
			ground = BleedZone.new()
		Elements.VOID:
			ground = VoidZone.new()
		Elements.LIGHTNING:
			ground = StormZone.new()
		_:
			return null
	var holder := get_parent()
	if holder == null:
		return null
	ground.setup(credit, self)
	ground.damage_mult = mult
	holder.add_child(ground)
	ground.global_position = Vector3(at.x, 0.05, at.z)
	return ground


# The shot freezes Dabik, so playback and skip resolve the same mark.
func boss_entry_point() -> Vector3:
	if player == null:
		return boss_spawn()
	return Vector3.RIGHT * block_x + _local_entry(player.position - Vector3.RIGHT * block_x)


func _local_entry(local: Vector3) -> Vector3:
	var feet := Vector3(local.x,0,local.z)
	var spawn := boss_spawn()
	if feet.distance_to(spawn) >= 3.8:
		return spawn
	# Step past a hunter camping the shutter, leaving a dodge window.
	var alternate := Vector3(9.2,0,2.7)
	if alternate.distance_to(feet) < 3.8:
		alternate = Vector3(8.4,0,-2.65)
	if alternate.distance_to(feet) < 3.8:
		alternate = Vector3(13.9,0,2.8)
	return alternate


func _spawn_boss() -> void:
	if boss != null or state != RUNNING:
		return
	var b := boss_scene().instantiate() as Boss
	if b == null:
		return
	get_parent().add_child(b)
	_scale_boss(b)
	_reset_boss_score()
	b.bounds.position.x += block_x
	b.bounds.end = Vector2(b.bounds.end.x, director.bounds.end.y - 0.2)
	b.global_position = boss_entry_point()
	b.target = player
	if player and b.body != null:
		b.body.flip_h = true  # Match the landing when the hunter is directly above or below.
		SpriteSheet.face(b.body, player.global_position.x - b.global_position.x)
	b.stage = self
	b.health.died.connect(_on_boss_died)
	b.health.damaged.connect(_on_enemy_damaged)
	boss = b
	boss_started.emit(b)
	changed.emit()


func _on_boss_died(_source: Node) -> void:
	if state != RUNNING or boss == null:
		return
	var b := boss
	_show_defeat(b.body)
	boss_grade = HuntGrade.grade(boss_fight_time, boss_moves.size(), boss_downs)
	boss_bonus_essence = ZoneCurve.scale_essence(HuntGrade.essence_bonus(boss_grade), zone)
	boss_bonus_xp = ZoneCurve.scale_xp(HuntGrade.xp_bonus(boss_grade), zone)
	kills += 1
	if stats:
		stats.add_kill()
	var reward := ZoneCurve.scale_essence(b.essence_reward, zone) + boss_bonus_essence
	if reward > 0:
		if essence:
			essence.add(reward)
		if stats:
			stats.add_essence(reward)
	var xp := ZoneCurve.scale_xp(b.xp_reward, zone) + boss_bonus_xp
	if levels and xp > 0:
		levels.add_xp(xp)
	enemy_killed.emit(kills)
	changed.emit()
	_finish(true)


func _clear_boss(keep_body := false) -> void:
	if boss != null and is_instance_valid(boss):
		if keep_body:
			return
		boss.dismiss()
		boss.queue_free()
	boss = null


## Waves this run fields, from the zone's own row in `ZoneContent`.
func waves() -> Array:
	return ZoneContent.waves_for(zone)


## Boss that ends this zone: its own when one is built, VRAEL until then.
func boss_scene() -> PackedScene:
	return ZoneContent.boss_scene_for(zone) if ZoneContent.boss_scene_for(zone) != null else BOSS_SCENE


## Where this zone's boss walks in.
func boss_spawn() -> Vector3:
	var spawn = ZoneContent.boss_spawn_for(zone)
	return spawn if spawn is Vector3 else BOSS_SPAWN


## Kills this zone asks for: its waves, its husks and its boss.
func kill_total() -> int:
	return ZoneContent.kill_total(zone, int(HUSKS_BY_ZONE.get(zone, 0)))


## Element this zone speaks in, from `ELEMENT_BY_ZONE`. Unknown zones read as
## void, the Shadow Core's own element.
func zone_element() -> StringName:
	return ELEMENT_BY_ZONE.get(zone, Elements.VOID)


## Records that move `id` damaged the boss during the boss fight.
func note_boss_move(id: StringName) -> void:
	if not boss_alive():
		return
	if not boss_moves.has(id):
		boss_moves.append(id)


func _reset_boss_score() -> void:
	boss_grade = ""
	boss_fight_time = 0.0
	boss_moves.clear()
	boss_downs = 0
	boss_bonus_essence = 0
	boss_bonus_xp = 0


## Applies the zone curve to one spawned enemy: its health and damage, and the
## pressure later zones put on the same behaviours — a faster walk, a shorter
## wind-up and less waiting between attacks. Zone 1 leaves every multiplier at
## 1.0, so the first zone fights exactly as the scenes are authored.
func _scale_enemy(enemy: Enemy) -> void:
	_apply_breed(enemy)
	# Past zone 1 the body wears its zone's own sheet, so the colour of the gate
	# energy is the zone's rather than a wash laid over another zone's art.
	enemy.set_zone_look(zone)
	_apply_hazard_element(enemy)
	var hp := ZoneCurve.health_mult(zone)
	if not is_equal_approx(hp, 1.0) and enemy.health:
		enemy.health.set_max_health(enemy.health.max_health * hp, false)
		enemy.health.reset()
	var dmg := ZoneCurve.damage_mult(zone)
	if not is_equal_approx(dmg, 1.0):
		if enemy.attack:
			enemy.attack.damage_mult *= dmg
		if enemy.role == Enemy.Role.RANGED:
			enemy.bolt_damage *= dmg
	enemy.speed = ZoneCurve.scale_speed(enemy.speed, zone)
	enemy.backoff_speed = ZoneCurve.scale_speed(enemy.backoff_speed, zone)
	enemy.telegraph_time = ZoneCurve.scale_telegraph(enemy.telegraph_time, zone)
	enemy.recover_time = ZoneCurve.scale_cooldown(enemy.recover_time, zone)
	enemy.fire_cooldown = ZoneCurve.scale_cooldown(enemy.fire_cooldown, zone)
	enemy.retreat_cooldown = ZoneCurve.scale_cooldown(enemy.retreat_cooldown, zone)


## Applies the family a body arrived as: what its health, damage, speed and
## cooldown multipliers are, the extra hit it shrugs off, what its death pays, and
## the wash on its sprite. The zone curve is applied after this, so the curve
## still has the last word on how hard the zone is.
func _apply_breed(enemy: Enemy) -> void:
	if EnemyBreed.is_standard(enemy.breed):
		return
	var breed := EnemyBreed.stats(enemy.breed, zone)
	if enemy.health:
		enemy.health.set_max_health(
			enemy.health.max_health * float(breed["health"]), false)
		enemy.health.reset()
	if enemy.role == Enemy.Role.RANGED:
		enemy.bolt_damage *= float(breed["damage"])
	elif enemy.attack:
		enemy.attack.damage_mult *= float(breed["damage"])
	var pace := float(breed["speed"])
	enemy.speed *= pace
	enemy.backoff_speed *= pace
	enemy.telegraph_time *= float(breed["telegraph"])
	enemy.recover_time *= float(breed["recover"])
	enemy.stagger_hits += int(breed["stagger"])
	enemy.essence_reward = int(round(enemy.essence_reward * float(breed["essence"])))
	enemy.xp_reward = int(round(enemy.xp_reward * float(breed["xp"])))


## Hands a body that carries a hazard the element its zone's ground takes from
## the Ruin Den on. Zone 1 and bodies with no hazard keep what their scenes
## carry.
func _apply_hazard_element(enemy: Enemy) -> void:
	if enemy.hazard_scene == null:
		return
	var id: StringName = ZONE_HAZARD.get(clampi(zone, 1, ZoneCurve.MAX_ZONE), &"")
	if not HAZARD_SCENES.has(id):
		return
	var scene := load(HAZARD_SCENES[id]) as PackedScene
	if scene != null:
		enemy.hazard_scene = scene


## Applies the zone health and damage multipliers to the zone boss.
func _scale_boss(b: Boss) -> void:
	var hp := ZoneCurve.health_mult(zone)
	if not is_equal_approx(hp, 1.0) and b.health:
		b.health.set_max_health(b.health.max_health * hp, false)
		b.health.reset()
	b.damage_mult = ZoneCurve.damage_mult(zone)


func _on_player_swung(_origin: Vector3, _toward: Vector3, heavy: bool) -> void:
	_last_heavy = heavy


func _on_player_hit(target: Node, _damage: float, _at: Vector3) -> void:
	if target == boss:
		note_boss_move(&"heavy" if _last_heavy else &"light")


func _points() -> Array:
	var found := []
	for child in get_children():
		if child is Marker3D:
			found.append((child as Marker3D).global_position)
	if block_x > 0:
		# Leave a safe landing strip on the west side of each new block.
		return [Vector3(block_x+3,.2,-2.7), Vector3(block_x+10,.2,director.bounds.end.y-1.5),
			Vector3(block_x+4,.2,director.bounds.end.y*.66), Vector3(block_x+13,.2,-2.3)]
	# Reinforcements can enter from the south arcade after the opening wave.
	if wave > 1 and slot_bounds.end.y > 16 and found.size() >= 4:
		found[0].z = 16
		found[3].z = 15
	return found if not found.is_empty() else FALLBACK_POINTS
