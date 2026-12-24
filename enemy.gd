class_name Enemy
extends CharacterBody3D

## One enemy script for the three archetypes of the legacy Enemy notes.
##
## A melee enemy walks to its slot around the player, asks the `EnemyDirector`
## for an attack token, winds up with a visible telegraph, swings and backs off.
## A ranged enemy keeps its distance, strafes a still player, retreats when the
## player closes in and fires a `Bolt`. A bruiser is a slow melee enemy that
## shrugs off light hits until it has taken a few, and whose wind-up cannot be
## interrupted in its second half.
##
## The behaviour is a small state machine: IDLE, AGGRO, WAIT, TELEGRAPH, ATTACK,
## RECOVER, HURT and DEAD. Everything a hit or a death does to the rest of the
## game stays in the existing components: `Health` holds the numbers, `Attack`
## lands the swing, `Respawn` returns the body, and the stage counts the kill.
##
## The billboard tracks the target independently of collision. Without a director the
## enemy still fights: it chases the player directly and has no token limit.

## The enemy changed state. `previous` is the state it left.
signal state_changed(state: int, previous: int)
## The wind-up finished and the attack fired.
signal attacked(at: Vector3)
## The body said something. Nothing plays it yet: `audio.gd` belongs to another
## agent, so the state machine only announces what it is about to do and the
## sound lands when the audio side wires the signal up.
signal barked(what: StringName)

## How the enemy fights. Ranged enemies fire bolts and never swing.
enum Role { MELEE, RANGED }
## Behaviour state. Only one is active at a time.
enum State { IDLE, AGGRO, WAIT, TELEGRAPH, ATTACK, RECOVER, HURT, DEAD, RETREAT }

## Colour of the wind-up glow, per role.
const TELEGRAPH_COLOURS := {
	Role.MELEE: Color(1.0, 0.55, 0.15),
	Role.RANGED: Color(0.55, 0.8, 1.0),
}
## Breathing: how fast a waiting body's chest rises and how far, as a share of
## its drawn size.
const BREATH_RATE := 2.4
const BREATH_DEPTH := 0.02
## Seconds between noticing the player and doing anything about it. Without it an
## enemy snaps onto the player the frame they cross the line, which reads as a
## machine; a quarter second reads as someone deciding.
const REACTION_TIME := 0.25
## How far a body's temper may move its reaction time, as a share.
const REACTION_SPREAD := 0.45
## Share of walking speed a body uses on the way to a player it has never
## been close to. A wave that pours in at full speed the frame it spawns is
## what made the fights press harder than they are fun to read: an arriving
## body walks in, and the run only starts once it has been joined once or its
## arrival beat runs out. A re-engaged body keeps its full speed, so a runner
## cannot walk away forever.
const APPROACH_SPEED := 0.7
## Seconds the arrival beat lasts, measured from the first notice. Long
## enough to read as someone walking up to a fight rather than spawning
## into one, short enough that the body still commits to the fight.
const APPROACH_WALK := 1.2
## The straight round of a body's temper: how quickly it decides and how often it
## fills a wait with something of its own. A wave is never one crowd doing one
## thing. Neither field touches the scene's own numbers or its walking speed, so
## the zone curve keeps the last word on how hard a zone presses.
const TEMPERS := {
	&"aggressive": {"reaction": 0.7, "cadence": 1.4},
	&"steady": {"reaction": 1.0, "cadence": 1.0},
	&"cautious": {"reaction": 1.35, "cadence": 0.75},
}
## What a body does with itself while it has nothing to attack. Each one is a
## small pose rather than a new row: the sheet only carries so many.
const IDLE_ACTS := [&"look", &"settle", &"shuffle"]
## Colour of the armoured bruiser wind-up.
const ARMOUR_GLOW := Color(0.9, 0.15, 0.1)
## A thin bar over a body once it has taken damage. Four bodies with a boss-style
## bar over each would be a wall of UI, but a player has to be able to tell the
## body that shrugs blows from the one that dies to a light combo: the bar appears
## with the first hit, stays while the body is hurt, and leaves once it is whole.
const PIP_WIDTH := 0.98
const PIP_HEIGHT := 0.13
## Gap between the top of the drawn body and its bar.
const PIP_LIFT := 0.12
## Animation to play for each state. The sheet rows come from the build tool.
const STATE_ANIM := {
	State.IDLE: "idle",
	State.AGGRO: "walk",
	State.WAIT: "idle",
	State.TELEGRAPH: "telegraph",
	State.ATTACK: "attack",
	State.RECOVER: "recover",
	State.HURT: "hurt",
	State.DEAD: "dead",
	State.RETREAT: "retreat",
}
## Rows to fall back to when a state's row is missing or unusable in the sheet.
## The build tool marks the rows the legacy atlas cannot support, and the enemy
## borrows a neighbour instead of playing hugged fragments.
const ANIM_FALLBACK := {
	"idle": ["walk", "telegraph", "hurt"],
	"walk": ["idle", "telegraph"],
	"telegraph": ["attack", "walk", "idle"],
	"attack": ["telegraph", "walk", "idle"],
	"recover": ["walk", "idle", "telegraph"],
	"hurt": ["walk", "telegraph", "idle"],
	"dead": ["hurt", "walk", "idle"],
	"retreat": ["walk", "idle"],
	"strafe": ["walk", "idle"],
	"shove": ["telegraph", "attack", "walk", "idle"],
}
## The states each state may move to. A transition outside this table is refused,
## so a bug in one tick cannot put a body into a state its logic never expects:
## a swing cannot jump to a second swing, a dead body cannot stand up on its own.
const CAN_ENTER := {
	State.IDLE: [State.AGGRO, State.WAIT, State.TELEGRAPH, State.RETREAT, State.HURT, State.DEAD],
	State.AGGRO: [State.IDLE, State.WAIT, State.TELEGRAPH, State.RETREAT, State.HURT, State.DEAD],
	State.WAIT: [State.IDLE, State.AGGRO, State.TELEGRAPH, State.RETREAT, State.HURT, State.DEAD],
	# TELEGRAPH reaches ATTACK to open a swing's hit box, and RECOVER directly
	# when the attack has no live window at all: a bolt leaves on the frame the
	# wind-up ends, so there is nothing to hold.
	State.TELEGRAPH: [State.ATTACK, State.RECOVER, State.IDLE, State.AGGRO, State.HURT, State.DEAD],
	State.ATTACK: [State.RECOVER, State.HURT, State.DEAD],
	State.RECOVER: [State.IDLE, State.AGGRO, State.WAIT, State.RETREAT, State.HURT, State.DEAD],
	State.HURT: [State.IDLE, State.AGGRO, State.DEAD],
	State.DEAD: [State.IDLE],
	State.RETREAT: [State.IDLE, State.AGGRO, State.WAIT, State.TELEGRAPH, State.HURT, State.DEAD],
}
## Rows that play once. A state change waits for them, so a swing is not cut off
## by the recovery that follows it on the same tick.
const ONCE_ANIM := ["attack", "hurt", "dead"]

## Gravity, matching the player.
const GRAVITY := 24.0
## Seconds between two token requests while waiting.
const TOKEN_RETRY := 0.5
## Seconds between two strafe flips for a ranged enemy.
const STRAFE_TIME := 1.1
## Player speed under this counts as standing still.
const STILL_SPEED := 0.15
## Knockback at or above this is a heavy hit and always staggers.
const HEAVY_PUSH := 6.0

## Archetype name. Picks the slot ring in the director.
@export var kind: StringName = &"grunt"
## Which family of this body it is: the authored one, its zone variant or its
## corruption. The stage sets it as a wave spawns; a scene left alone fights as
## the authored body. See `EnemyBreed` for what a family changes.
@export var breed: StringName = &"standard"
## Melee or ranged behaviour.
@export var role: Role = Role.MELEE
## Speed in units per second while walking to a slot.
@export var speed := 4.2
## Distance at which the enemy notices the player.
@export var notice_range := 34.0
## Distance at which a melee enemy may swing.
@export var attack_range := 1.4
## Distance from the player this enemy wants to stand at.
@export var preferred_distance := 1.25
## Length of the wind-up. Every attack is telegraphed.
@export var telegraph_time := 0.4
## Seconds spent backing off after the attack. The beat between swings is what
## gives a fight its rhythm, so this stays a scene's own number rather than
## something the wave presses shorter.
@export var recover_time := 0.3
## Which way this body leans: an empty temper is rolled from where it spawned,
## which archetype it is and which slot of its wave it filled, so a wave spreads
## out and a restart replays the same way.
@export var temper: StringName = &""
## Which slot of its wave this body filled. The stage numbers them: the scene
## reloads keep this script alive, so a counter inside it would carry on from the
## last attempt and the same zone would play differently every restart.
@export var spawn_id := 0
## Seconds of stagger after a hit that lands.
@export var hurt_time := 0.17
## Speed of the back-off step during RECOVER.
@export var backoff_speed := 3.0
## Hits needed to stagger. One for a grunt, three for a bruiser.
@export var stagger_hits := 1
## Seconds the hit counter remembers its hits.
@export var stagger_window := 1.5
## Seconds into the wind-up after which hits no longer stagger. Zero always
## allows an interrupt.
@export var armour_after := 0.0
## Seconds after a stagger during which light hits hurt but do not stagger
## again. Without it a player who lands every swing can lock an enemy out of
## the fight for good.
@export var poise_time := 0.0
## Ranged only: the player closer than this makes the enemy back away.
@export var retreat_distance := 3.0
## Ranged only: length of one back-away step, in seconds.
@export var retreat_step := 0.3
## Ranged only: seconds before another back-away step.
@export var retreat_cooldown := 1.2
## Playfield in x and z. The enemy never leaves it.
@export var playfield := Rect2(-15.5, -4.1, 31.0, 8.2)
## Ranged only: furthest distance the enemy fires from.
@export var fire_range := 10.0
## Ranged only: seconds between two shots.
@export var fire_cooldown := 2.5
## Ranged only: bolt to instance.
@export var bolt_scene: PackedScene
## Ranged only: damage of one bolt.
@export var bolt_damage := 8.0
## Hazard this body leaves on the road, when it dies or when it bursts. Empty for
## the bodies that leave nothing behind.
@export var hazard_scene: PackedScene
## Sheet built by `tools/build_enemy_sheets.gd`. Empty keeps the placeholder.
@export var sheet_texture: Texture2D
## Manifest that goes with `sheet_texture`: rows, frame counts, fps, looping.
@export_file("*.json") var sheet_data := ""
## Path to the player node.
@export var target_path: NodePath = ^"../Dabik"
## False keeps the enemy hidden and switched off. The stage turns it on.
@export var active := false
## Essence paid to the player when this enemy dies.
@export var essence_reward := 10
## Experience paid to the player when this enemy dies.
@export var xp_reward := 15

## Team name. `Attack` skips bodies that share the owner's team.
var team := "enemy"
## True while the enemy can act. `Attack` reads this.
var alive := true
## Flat unit vector toward the player. `Attack` reads this.
var direction := Vector3.LEFT
## Node the enemy walks to.
var target: Node3D
## Formation owner. Null means no token limit and a direct chase.
var director: EnemyDirector
## Current behaviour state.
var state: State = State.IDLE
## Seconds spent in the current state.
var state_time := 0.0
## True while this enemy holds an attack token.
var holding_token := false

@onready var health: Health = $Health
@onready var attack: Attack = get_node_or_null("Attack") as Attack
@onready var body: Node3D = $Body
@onready var shape: CollisionShape3D = $CollisionShape3D

var _material: StandardMaterial3D
## Steering: seek and arrive toward a slot, separation from the other bodies, and
## a wall slide that keeps the body on the road.
var _steering := EnemySteering.new()
## The swing in progress: a hit box that stays live for a window instead of a
## point that fires on one frame.
var _swing := EnemyAttack.new()
## The attack being wound up, and its row in the move table.
var _move: StringName = &""
var _move_data: Dictionary = {}
## Seconds of wind-up this move needs, which the table scales from the scene's.
var _telegraph_span := 0.0
## Seconds the player has stood inside this body's reach, which is what earns a
## bruiser's shove.
var _camping := 0.0
var _sprite: AnimatedSprite3D
## Flat arc drawn on the road through the wind-up, so the player can read where
## the swing will land instead of guessing from the animation alone.
var _preview: MeshInstance3D
var _preview_material: StandardMaterial3D
var _pip: Node3D
var _pip_back: MeshInstance3D
var _pip_fill: MeshInstance3D
var _pip_fill_material: StandardMaterial3D
var _preview_radius := 0.0
## Row asked for while a one-shot row was still playing.
var _pending_anim := ""
var _glow_colour := Color.WHITE
var _base_scale := Vector3.ONE
## Seconds this body has been walking, which drives its breathing.
var _life := 0.0
## Seconds left before this body acts on what it has seen.
var _reaction_left := 0.0
## The zone this body arrived in, so its variant can move the way that zone's
## notes describe. Set by the stage when it spawns the body.
var zone := 1
## Seconds this body has been moving, for the burst cycle.
var _burst_clock := 0.0
## True once this body has taken the player's measure, which is what earns the
## shorter re-engagement beat.
var _spotted_once := false
## True once this body has been in engagement distance of the player. The walk
## in before it reads as an arrival; everything after it runs at full speed.
var _joined_once := false
## Seconds left of the arrival beat. The beat starts at the first notice and
## ends early once the body has actually joined the fight.
var _approach_left := 0.0
## The idle pose it is holding and how long is left of it.
var _idle_act: StringName = &""
var _idle_left := 0.0
var _idle_cycle := 0
## A number derived from where this body spawned, so two bodies of one kind never
## idle in step and a replay still looks the same.
var _life_seed := 0.0
## Where the sprite sits and how far it is tilted, both driven by the idle life.
var _base_height := 0.0
var _sway := 0.0
## True once this body has been given its own timing, which waits for the stage to
## place it: `add_child` runs before the spawn point is set.
var _life_rolled := false
var _retry := 0.0
var _fire_left := 0.0
var _hurt_hits := 0
var _hurt_window := 0.0
var _strafe := 1.0
var _strafe_time := 0.0
var _still := 0.0
var _retreat_left := 0.0
var _poise_left := 0.0
var _pop := 0.0
var _armour_shown := false


func _ready() -> void:
	target = get_node_or_null(target_path) as Node3D
	if health:
		health.died.connect(_on_died)
		health.damaged.connect(_on_damaged)
	_sprite = body as AnimatedSprite3D
	_build_preview()
	if health:
		health.health_changed.connect(_on_health_changed)
	_build_pip()
	_build_frames()
	_capture_material()
	activate(active)
	_play_for_state()
	_refresh_pip()


func _physics_process(dt: float) -> void:
	_flush_pending()
	if not active:
		return
	_roll_life()
	_life += dt
	_burst_clock += dt
	if not alive:
		velocity = Vector3.ZERO
		return
	if is_instance_valid(target) and state not in [State.RECOVER, State.HURT]:
		SpriteSheet.face(_sprite, target.global_position.x - global_position.x)
	velocity.y -= GRAVITY * dt
	_tick_timers(dt)
	match state:
		State.HURT:
			_tick_hurt(dt)
		State.TELEGRAPH:
			_tick_telegraph(dt)
		State.ATTACK:
			_tick_attack(dt)
		State.RECOVER:
			_tick_recover(dt)
		State.RETREAT:
			_tick_retreat()
		_:
			_tick_think(dt)
	move_and_slide()
	_clamp_to_playfield()
	_apply_body(dt)
	# Waiting is where the idle life shows: the body has nothing to attack with,
	# so it gives itself something to do. One call here covers every path that
	# parks a body, which the scattered calls did not.
	# Only while it stands: a body walking to its slot is already moving, and a
	# glance sideways on top of it reads as a glitch rather than as life.
	_tick_life(dt, state == State.WAIT or state == State.IDLE)


## Shows or hides the enemy and switches its body collision.
func activate(value: bool) -> void:
	active = value
	if value:
		# The stage places the body before it switches it on, which is the first
		# moment this body's own timing can be read off where it stands.
		_roll_life()
	_swing.stop()
	if body:
		body.visible = value
	if shape:
		shape.set_deferred("disabled", not value)
	if not value:
		_stop()
		_drop_token()
		_glow_off()
		_set_state(State.IDLE)


## Clears combat state after a respawn. `Respawn` calls this.
func reset_state() -> void:
	alive = true
	state = State.IDLE
	state_time = 0.0
	_play_for_state()
	_hurt_hits = 0
	_hurt_window = 0.0
	_fire_left = 0.0
	_retreat_left = 0.0
	_poise_left = 0.0
	_swing.stop()
	_stop()
	_glow_off()
	if attack:
		attack.clear_cooldown()
	if body:
		body.visible = active
	if shape:
		shape.set_deferred("disabled", not active)


## True while the enemy is winding up and a hit would still stop the attack.
func interruptible() -> bool:
	if state != State.TELEGRAPH:
		return false
	return armour_after <= 0.0 or state_time < armour_after


## True while the enemy may swing or fire right now.
func can_attack() -> bool:
	if not alive or state == State.HURT or state == State.TELEGRAPH:
		return false
	if role == Role.RANGED:
		return _fire_left <= 0.0
	return attack != null and _fire_left <= 0.0


## Name of the attack this body is winding up or last threw, from the move table.
func move_name() -> StringName:
	return _move


## Seconds before this enemy may attack again. A melee body's cooldown is its own
## now, so the player-facing `Attack` numbers on an enemy are only numbers.
func cooldown_left() -> float:
	return _fire_left


## Decides how this body leans and gives it its own timing. Derived from the
## spawn point, the archetype and the order it arrived in rather than a random
## source, so the bot playtests replay exactly and the roster still spreads out.
## The order matters: a wave spawns several bodies of one kind on the same marker,
## and without it the whole wave leans one way and idles in step.
func _roll_life(force := false) -> void:
	if _life_rolled and not force:
		return
	_life_rolled = true
	_life_seed = fmod(absf(global_position.x * 13.7 + global_position.z * 41.3
		+ float(String(kind).hash() % 97) + float(spawn_id) * 31.7), 100.0) / 100.0
	if temper == &"" or not TEMPERS.has(temper):
		var names := TEMPERS.keys()
		temper = names[int(_life_seed * names.size()) % names.size()]
	var round: Dictionary = TEMPERS.get(temper, TEMPERS[&"steady"])
	# A cautious body holds further off and turns later; an aggressive one crowds
	# in. The scene keeps its own numbers, this only leans them.
	# A temper does not move the scene's distances: the slot the director hands
	# out is the scene's own, and the tests read it. It changes how long the body
	# takes to decide and how hard it presses when it does.
	_idle_cycle = int(_life_seed * 7.0)


## How long this body takes to decide, in seconds.
func reaction_time() -> float:
	var round: Dictionary = TEMPERS.get(temper, TEMPERS[&"steady"])
	return REACTION_TIME * float(round["reaction"])


## How often this body finds something to do with itself while it waits.
func cadence() -> float:
	var round: Dictionary = TEMPERS.get(temper, TEMPERS[&"steady"])
	return float(round["cadence"])


## The idle pose this body is holding right now, empty when it is busy.
func idle_act() -> StringName:
	return _idle_act


func _tick_timers(dt: float) -> void:
	state_time += dt
	if target and not _joined_once:
		var join_range := fire_range if role == Role.RANGED else attack_range
		if _gap() <= join_range + 1.0:
			_joined_once = true
	_approach_left = maxf(0.0, _approach_left - dt)
	if target and _gap() <= EnemyAttack.CAMP_RANGE:
		_camping += dt
	else:
		_camping = 0.0
	_retry = maxf(0.0, _retry - dt)
	_fire_left = maxf(0.0, _fire_left - dt)
	_retreat_left = maxf(0.0, _retreat_left - dt)
	_poise_left = maxf(0.0, _poise_left - dt)
	_reaction_left = maxf(0.0, _reaction_left - dt)
	if _idle_left > 0.0:
		_idle_left = maxf(0.0, _idle_left - dt)
		if _idle_left == 0.0:
			_idle_act = &""
	if _hurt_window > 0.0:
		_hurt_window = maxf(0.0, _hurt_window - dt)
		if _hurt_window == 0.0:
			_hurt_hits = 0


## The ordinary decision step: notice, chase, ask for a token, attack.
func _tick_think(dt: float) -> void:
	if not _target_alive():
		_tick_life(dt, true)
		_stop()
		_drop_token()
		_set_state(State.IDLE)
		return
	var gap := _gap()
	if gap > notice_range:
		_stop()
		_drop_token()
		_set_state(State.IDLE)
		_tick_life(dt, false)
		return
	if state == State.IDLE:
		# The frame it notices, it only turns. Acting on the same frame is what
		# makes an enemy feel like a machine.
		notice()
		_face_target()
		_stop()
		_set_state(State.AGGRO)
		return
	_face_target()
	if role == Role.RANGED:
		_tick_ranged(gap, dt)
		return
	_tick_melee(gap, dt)


func _tick_melee(gap: float, dt: float) -> void:
	# A player who has stood inside this body's reach long enough gets shoved out
	# of it. The body plants itself for that one attack and goes back to its slot
	# afterwards, so a shove is an answer to camping rather than a stance.
	# Noticing is not the same as acting: a body that has just seen you still
	# walks, it just does not swing yet.
	var deciding := _reaction_left > 0.0
	if not deciding and _can_shove() and gap <= EnemyAttack.CAMP_RANGE and _camping >= EnemyAttack.CAMP_TIME:
		if can_attack():
			_stop()
			_pick_move(gap)
			_begin_telegraph()
			return
	if holding_token and gap > preferred_distance + 1.2:
		# The player disengaged. Do not sit on a token nobody can use.
		_drop_token()
	if gap <= attack_range:
		# In reach but still deciding: keep pressing the player rather than
		# parking at the slot, because a body that backs off while it thinks
		# reads as a coward instead of a soldier.
		if deciding:
			_step_in()
			_set_state(State.AGGRO)
			return
		if not can_attack():
			_drop_token()
			_circle(0.5)
			_set_state(State.WAIT)
			_tick_life(dt, true)
			return
		_pick_move(gap)
		if _move_needs_token() and not _ensure_token():
			_circle(0.5)
			_set_state(State.WAIT)
			return
		_begin_telegraph()
		return
	# Out of reach: ask for a token near the slot, then step in to swing. Enemies
	# without a token stay at the slot, outside their own reach, so a waiting
	# body reads as waiting instead of hugging the player.
	if not holding_token and gap <= preferred_distance + 0.6:
		_ensure_token()
	if holding_token:
		_step_in()
		_set_state(State.AGGRO)
		return
	_advance(1.0)
	_set_state(State.WAIT)


func _tick_ranged(gap: float, dt: float) -> void:
	_face_target()
	if gap < retreat_distance and _retreat_left <= 0.0:
		_drop_token()
		_set_state(State.RETREAT)
		return
	if _reaction_left > 0.0:
		_strafe_step(dt)
		return
	if gap <= fire_range and _fire_left <= 0.0:
		if _ensure_token():
			_begin_telegraph()
			return
		_circle(0.5)
		_set_state(State.WAIT)
		return
	_drop_token()
	if _at_slot() and _player_still(dt):
		_strafe_step(dt)
	else:
		_advance(1.0)
	_set_state(State.AGGRO)


func _tick_telegraph(dt: float) -> void:
	_stop()
	var span := maxf(_telegraph_span, 0.01)
	# The bruiser turns armoured partway through: a colour switch and a pop make
	# the moment the player can no longer interrupt it visible.
	if armour_after > 0.0 and not _armour_shown and state_time >= armour_after:
		_armour_shown = true
		_pop = 0.18
		_glow(ARMOUR_GLOW)
	# The body keeps turning onto the player through the wind-up, so the arc has
	# to be turned with it or it shows a swing that opens somewhere else.
	_face_target()
	_aim_preview()
	if _timed_swing():
		SpriteSheet.cue(_sprite, kind, false, state_time / span)
	_pulse(clampf(state_time / span, 0.0, 1.0), dt)
	if state_time >= _telegraph_span:
		_fire()


## The wind-up is over: the bolt leaves at once, a swing opens its hit box and
## the ATTACK state keeps it live for the window the archetype swings through.
func _fire() -> void:
	_glow_off()
	_face_target()
	if _timed_swing():
		SpriteSheet.cue(_sprite, kind, true, 0.0)
	attacked.emit(global_position)
	if role == Role.RANGED:
		_shoot()
		_set_state(State.RECOVER)
		_stop()
		return
	if attack == null:
		_set_state(State.RECOVER)
		_stop()
		return
	# A shove is a setup, not a replacement for the slam: once it has fired the
	# body has to earn the next one by being camped on again.
	if _move == &"shove":
		_camping = 0.0
	# A burst is ground denial rather than a swing: it leaves the hazard where the
	# body stands and does not sweep for a body at all.
	if _move_leaves_hazard():
		_leave_hazard()
		_fire_left = maxf(_fire_left, attack.light_cooldown)
		_set_state(State.RECOVER)
		_stop()
		return
	var scale := float(_move_data.get("damage", 1.0))
	var reach := attack.light_reach * float(_move_data.get("reach", 1.0))
	_swing.begin(self, direction, attack.light_damage * attack.damage_mult * scale,
		reach, attack.hit_height, kind, _move)
	_fire_left = attack.light_cooldown
	_set_state(State.ATTACK)
	_stop()


## The live window of a swing: the box sweeps the arc in front of the body every
## physics frame until the archetype's window closes.
func _tick_attack(dt: float) -> void:
	_stop()
	_face_target()
	_swing.tick(dt)
	if not _swing.is_active():
		_set_state(State.RECOVER)


func _tick_recover(dt: float) -> void:
	if _timed_swing():
		SpriteSheet.cue(_sprite, kind, true, state_time / maxf(recover_time, 0.01))
	var away := -direction
	velocity.x = away.x * backoff_speed
	velocity.z = away.z * backoff_speed
	if state_time >= recover_time:
		_stop()
		_drop_token()
		_set_state(State.AGGRO)


func _tick_hurt(dt: float) -> void:
	if _timed_swing():
		SpriteSheet.pose(_sprite, "hurt", int(4 * state_time / maxf(hurt_time, 0.01)))
	velocity.x = move_toward(velocity.x, 0.0, 20.0 * dt)
	velocity.z = move_toward(velocity.z, 0.0, 20.0 * dt)
	if state_time >= hurt_time:
		_stop()
		_set_state(State.AGGRO)


func _begin_telegraph() -> void:
	if _move == &"":
		_pick_move(_gap())
	barked.emit(&"attacking")
	_telegraph_span = maxf(0.05, telegraph_time * float(_move_data.get("telegraph", 1.0)))
	_set_state(State.TELEGRAPH)
	_stop()
	_face_target()
	_armour_shown = false
	_pop = 0.0
	_glow(_telegraph_colour())


## Chooses the attack this body will wind up. The table decides what a kind can
## do; the scene's numbers stay the raw damage and reach it scales.
func _pick_move(gap: float) -> void:
	_move = EnemyAttack.choose(kind, gap, _camping)
	_move_data = EnemyAttack.move_for(kind, _move, breed)


## Wash this breed lays over the sprite. The stage sets it with the rest of the
## breed numbers; a scene without a stage keeps white.
var breed_tint := Color.WHITE


## Starts the pause between noticing and acting. Called when a body first sees
## the player, and again if the player leaves and comes back.
func notice() -> void:
	# The full beat is for the first sight of the player; re-engaging someone the
	# body already knows costs it much less, or a fight against a runner is all
	# hesitation and no pressure.
	_reaction_left = reaction_time() * (1.0 if _spotted_once else 0.35)
	if not _spotted_once:
		barked.emit(&"spotted")
		# The first approach is a walk-in. The beat starts here and ends early
		# once the body has been in reach, so a body that arrives while the
		# player stands close still commits at once.
		_approach_left = APPROACH_WALK
	_spotted_once = true


## Puts a family on this body: the breed the rest of its numbers are read
## through, and the wash it wears so the families read apart in a crowd. Called
## by the stage as a wave spawns, before it applies the numbers.
func set_breed(breed_name: StringName, wash := Color.WHITE) -> void:
	breed = breed_name
	breed_tint = wash
	_refresh_tint()


## Lays the current wash on the sprite, keeping the wait dim under it.
func _refresh_tint() -> void:
	if _sprite == null:
		return
	var dim := Color(0.72, 0.72, 0.8) if state == State.WAIT else Color.WHITE
	_sprite.modulate = breed_tint * dim


## True when this kind has a shove in its move table.
func _can_shove() -> bool:
	return EnemyAttack.MOVES.get(kind, {}).has(&"shove")


## True when the chosen move has to hold an attack token.
func _move_needs_token() -> bool:
	return bool(_move_data.get("token", true))


func _telegraph_colour() -> Color:
	return TELEGRAPH_COLOURS.get(role, Color(1.0, 0.55, 0.15))


## Walks toward the slot of this enemy, or toward the player without a
## director. `mult` scales the walking speed.
func _advance(mult: float) -> void:
	_move_to(_slot_point(), mult)


## Walks straight at the player, used by a token holder to close the last step.
func _step_in() -> void:
	_move_to(_player_point(), 1.0)


func _player_point() -> Vector3:
	if target:
		return target.global_position
	return global_position


func _circle(mult: float) -> void:
	_move_to(_slot_point(), mult)


func _move_to(point: Vector3, mult: float) -> void:
	point = preload("res://street_obstacle.gd").approach(self, point, _body_radius())
	var slow := not _joined_once and _approach_left > 0.0
	var pace := mult * (APPROACH_SPEED if slow else 1.0)
	# A zone variant that arrives in bursts: fast while the burst is on, almost
	# stopped between them. The pause is what makes the next lunge read.
	var motion := EnemyBreed.motion_for(zone, kind)
	if not motion.is_empty():
		var cycle := float(motion.burst_on) + float(motion.burst_off)
		var phase := fmod(_burst_clock, cycle)
		pace *= float(motion.burst_speed) if phase < float(motion.burst_on) else 0.12
	var desired := _steering.arrive(global_position, point, speed * pace, )
	desired += _neighbour_push()
	desired = _stay_on_road(desired)
	if desired.length() < 0.08:
		_stop()
		return
	direction = desired.normalized()
	velocity.x = desired.x
	velocity.z = desired.z


## The steer that keeps this body out of the other bodies' space.
func _neighbour_push() -> Vector3:
	var others: Array = []
	if director:
		others = director.enemies()
	if others.size() <= 1:
		return Vector3.ZERO
	var crowd := []
	for other in others:
		if other != self:
			crowd.append(other)
	return _steering.separate(global_position, crowd)


## Keeps a desired velocity inside the walkable rectangle.
func _stay_on_road(desired: Vector3) -> Vector3:
	var area: Rect2 = director.bounds if director else playfield
	return _steering.inside(global_position, desired, area, _body_radius())


func _body_radius() -> float:
	if shape and shape.shape is CapsuleShape3D:
		return (shape.shape as CapsuleShape3D).radius
	return 0.0


func _retreat() -> void:
	var away := -direction
	if away.length() < 0.01:
		away = Vector3.LEFT
	var flee := _stay_on_road(away * speed * 1.4 + _neighbour_push())
	velocity.x = flee.x
	velocity.z = flee.z
	_strafe_time = 0.0


func _strafe_step(dt: float) -> void:
	_strafe_time -= dt
	if _strafe_time <= 0.0:
		_strafe_time = STRAFE_TIME
		_strafe = -_strafe
	var side := Vector3(-direction.z, 0.0, direction.x) * _strafe
	var sidestep := _stay_on_road(side * speed * 0.6 + _neighbour_push())
	velocity.x = sidestep.x
	velocity.z = sidestep.z


## One bounded back-away step. A continuous retreat would let a ranged enemy
## walk off the street and out of reach, so the step ends and a cooldown runs.
func _tick_retreat() -> void:
	_retreat()
	if state_time >= retreat_step:
		_stop()
		_retreat_left = retreat_cooldown
		_set_state(State.AGGRO)


func _player_still(dt: float) -> bool:
	if target == null:
		return false
	var moved = target.get("velocity")
	if not (moved is Vector3):
		return true
	if Vector2(moved.x, moved.z).length() > STILL_SPEED:
		_still = 0.0
		return false
	_still += dt
	return _still >= 1.5


func _at_slot() -> bool:
	if director == null:
		return false
	return _flat(global_position, _slot_point()) < 0.35


func _slot_point() -> Vector3:
	if director:
		return director.slot_position(self)
	if target:
		return target.global_position
	return global_position


## Asks the director for a token, with a retry so a waiting enemy keeps its
## turn in the queue. Without a director there is no limit.
func _ensure_token() -> bool:
	if director == null:
		holding_token = true
		return true
	if director.has_token(self):
		holding_token = true
		return true
	if _retry <= 0.0:
		_retry = TOKEN_RETRY
		holding_token = director.request_token(self)
	else:
		holding_token = false
	return holding_token


func _drop_token() -> void:
	# Keep a place in the waiting queue: only a held token goes back.
	holding_token = false
	if director and director.has_token(self):
		director.release_token(self)


func _shoot() -> void:
	_fire_left = fire_cooldown
	if bolt_scene == null:
		return
	var bolt := bolt_scene.instantiate() as Bolt
	if bolt == null:
		return
	var holder := get_parent()
	if holder == null:
		return
	# The bolt is drawn in the element of the zone the fight is in.
	bolt.element = _zone_element()
	holder.add_child(bolt)
	bolt.global_position = global_position + Vector3.UP * 1.45
	# The move table owns what a bolt is worth on top of the scene's damage, so a
	# corrupted body's bolt is the same bolt made heavier.
	var scale := float(_move_data.get("damage", 1.0))
	bolt.setup(self, direction, bolt_damage * scale)


## Keeps the body on the street. Knockback and back-away steps would otherwise
## push it off the deck.
func _clamp_to_playfield() -> void:
	var area: Rect2 = director.bounds if director else playfield
	# Stay the body's own width inside the edge of the road, so a wider brute
	# cannot hang half of itself over the lane.
	var kept := _steering.clamp_inside(global_position, area, _body_radius())
	if not kept.is_equal_approx(global_position):
		global_position = kept


func _face_target() -> void:
	if target == null:
		return
	var to := target.global_position - global_position
	to.y = 0.0
	if to.length() > 0.01:
		direction = to.normalized()


func _gap() -> float:
	if target == null:
		return INF
	return _flat(global_position, target.global_position)


func _target_alive() -> bool:
	if target == null or not is_instance_valid(target):
		return false
	var state_value = target.get("alive")
	return true if state_value == null else bool(state_value)


func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


func _stop() -> void:
	velocity.x = 0.0
	velocity.z = 0.0


func _set_state(next: State) -> void:
	if next == state:
		return
	if not CAN_ENTER.has(state) or not CAN_ENTER[state].has(next):
		push_warning("%s refused transition %s to %s" % [name, State.keys()[state], State.keys()[next]])
		return
	var previous := state
	_exit_state(previous)
	state = next
	state_time = 0.0
	_enter_state(next, previous)
	_play_for_state()
	state_changed.emit(next, previous)


## Runs when a state is left. Kept for the state machines that need to release
## something as they go.
func _exit_state(_previous: State) -> void:
	pass


## Runs when a state is entered, before its animation is chosen.
func _enter_state(next: State, _previous: State) -> void:
	# A stagger or a death closes the swing: a body that was interrupted must
	# not land the hit it was already committed to.
	if next == State.HURT or next == State.DEAD:
		_swing.stop()
	_show_preview(next == State.TELEGRAPH)
	# A waiting body is dimmed, as the notes ask: it has no token, so it is not
	# the one about to hit you.
	# The breed's wash stays under the wait dim, so a waiting zone-variant is
	# still recognisably a zone-variant.
	_refresh_tint()


## Wears the sheet of the zone this body walked into. `tools/zone_sheets.gd`
## writes them from the base sheet, so the layout in the manifest is the same one:
## only the palette changes — the plate takes the zone's neutrals and the ember
## cracks burn that zone's gate energy. Zone 1 keeps the sheet it was drawn with.
func set_zone_look(zone: int) -> void:
	if _sprite == null or zone <= 1:
		return
	var path := "res://art/enemies/%s-sheet-%d.png" % [kind, zone]
	if not ResourceLoader.exists(path):
		return
	var sheet := load(path) as Texture2D
	if sheet == null or sheet == sheet_texture:
		return
	sheet_texture = sheet
	var playing := _sprite.animation
	var frame := _sprite.frame
	_build_frames()
	if not playing.is_empty() and _sprite.sprite_frames.has_animation(playing):
		_sprite.play(playing)
		_sprite.frame = mini(frame, int(_sprite.sprite_frames.get_frame_count(playing)) - 1)


## Turns the grid sheet and its manifest into the animations of the sprite. The
## boss reads the same manifest through the same class.
func _build_frames() -> void:
	if _sprite == null:
		return
	var frames := SpriteSheet.build(sheet_texture, sheet_data)
	if frames == null:
		return
	_sprite.sprite_frames = frames
	_sprite.play("idle")


## Time the standard attacks to their contact windows. Keep the move-specific
## rows for shoves and hazards, and the default player for new enemy types.
func _timed_swing() -> bool:
	return SpriteSheet.WINDUP.has(kind) and _move_data.get("anim", "attack") == "attack"


func _play_for_state() -> void:
	if not _sprite or not _sprite.sprite_frames:
		return
	if _timed_swing():
		_pending_anim = ""
		match state:
			State.TELEGRAPH, State.ATTACK:
				SpriteSheet.cue(_sprite, kind, state == State.ATTACK, 0.0)
				return
			State.RECOVER:
				SpriteSheet.cue(_sprite, kind, true, 0.0)
				return
			State.HURT:
				SpriteSheet.pose(_sprite, "hurt", 0)
				return
	# A move can carry its own row: the bruiser's shove is a thrust, not the
	# overhead slam its attack row draws.
	# Walking is not one thing. A body crossing the lane reads differently from
	# one stepping around the hunter and from one giving ground, and the sheets
	# already carry those rows where the kind has them.
	var row := str(STATE_ANIM.get(state, "idle"))
	if state == State.AGGRO or state == State.WAIT:
		row = _locomotion_row()
	if state == State.ATTACK and _move_data.has("anim"):
		row = str(_move_data["anim"])
	var anim := _resolve_anim(row)
	if _sprite.animation == anim and _sprite.is_playing():
		_pending_anim = ""
		return
	# A hit or a death interrupts a swing; only the ordinary follow-ups wait for
	# it to finish, so a flinch never queues behind the attack it should cut.
	if _holding() and anim != _sprite.animation and not ONCE_ANIM.has(anim):
		_pending_anim = anim
		return
	_pending_anim = ""
	_sprite.play(anim)


## The row to play for a state, borrowing a neighbour when the sheet cannot
## support its own row.
## The rows that are ground contact rather than action: their playback follows
## the body's actual speed so the feet do not slide.
const LOCOMOTION := ["walk", "strafe", "retreat"]


## Which row a body moving under its own steam should be drawing. Depthwise
## movement is stepping around; horizontal movement away from the hunter is giving
## ground. Rows a kind does not carry fall back to the walk.
func _locomotion_row() -> String:
	if velocity.length() < 0.12:
		return "idle"
	if not is_instance_valid(target):
		return "walk"
	var away := signf(global_position.x - target.global_position.x)
	if absf(velocity.z) > absf(velocity.x) * 1.3:
		return "strafe"
	if velocity.x * away > 0.12:
		return "retreat"
	return "walk"


func _resolve_anim(anim: String) -> String:
	if _sprite.sprite_frames.has_animation(anim):
		return anim
	for other in ANIM_FALLBACK.get(anim, []):
		if _sprite.sprite_frames.has_animation(other):
			return other
	var names := _sprite.sprite_frames.get_animation_names()
	if names.is_empty():
		return anim
	return str(names[0])


## True while a row that plays once is still running.
func _holding() -> bool:
	return _sprite != null and _sprite.is_playing() and ONCE_ANIM.has(_sprite.animation)


## Starts the row that was held back once the one-shot row has finished.
func _flush_pending() -> void:
	if _pending_anim.is_empty() or _sprite == null or _sprite.sprite_frames == null:
		return
	if _sprite.is_playing():
		return
	var anim := _resolve_anim(_pending_anim)
	_pending_anim = ""
	_sprite.play(anim)


func _capture_material() -> void:
	if _sprite:
		_base_scale = _sprite.scale
		_base_height = _sprite.position.y
		return
	var mesh := body as MeshInstance3D
	if mesh == null or mesh.mesh == null:
		return
	var source := mesh.get_active_material(0) as StandardMaterial3D
	if source == null:
		return
	_material = source.duplicate() as StandardMaterial3D
	mesh.set_surface_override_material(0, _material)
	_base_scale = mesh.scale


func _glow(colour: Color) -> void:
	_glow_colour = colour
	if _sprite:
		_sprite.modulate = Color.WHITE.lerp(colour, 0.45) * breed_tint
		return
	if _material == null:
		return
	_material.emission_enabled = true
	_material.emission = colour
	_material.emission_energy_multiplier = 0.6


## Builds the flat arc that shows where the wind-up will land. It is drawn from
## the move table, so it always matches the hit box the swing will open.
func _build_preview() -> void:
	if body == null or body.get_parent() == null:
		return
	_preview = MeshInstance3D.new()
	_preview.name = "SwingPreview"
	_preview_material = StandardMaterial3D.new()
	_preview_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_preview_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_preview_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_preview_material.no_depth_test = false
	_preview_material.albedo_color = Color(1.0, 0.55, 0.15, 0.0)
	_preview.material_override = _preview_material
	_preview.visible = false
	_preview.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_preview)


## The bar over a body: a dark backing and a fill that shrinks from the right as
## the body takes damage. Both are flat quads that face the camera, so the bar
## reads from anywhere in the lane without a second draw pass.
func _build_pip() -> void:
	if body == null:
		return
	_pip = Node3D.new()
	_pip.name = "HealthPip"
	_pip.visible = false
	add_child(_pip)
	_pip_back = _pip_quad(_pip, "Back", Color(0.05, 0.055, 0.08, 0.72))
	# Two quads on the same plane are ordered by draw priority, not by depth: the
	# backing is drawn first and the fill over it.
	(_pip_back.material_override as StandardMaterial3D).render_priority = 0
	_pip_fill = _pip_quad(_pip, "Fill", Color(0.45, 1.0, 0.5, 0.95))
	_pip_fill_material = _pip_fill.material_override as StandardMaterial3D
	_pip_fill_material.render_priority = 1


func _pip_quad(parent: Node3D, node_name: String, colour: Color) -> MeshInstance3D:
	var quad := MeshInstance3D.new()
	quad.name = node_name
	var mesh := QuadMesh.new()
	mesh.size = Vector2(PIP_WIDTH, PIP_HEIGHT)
	quad.mesh = mesh
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	# A billboard drops the node's scale unless it is told to keep it, and the bar's
	# whole read is the fill's width.
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.billboard_keep_scale = true
	material.albedo_color = colour
	quad.material_override = material
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(quad)
	return quad


## How full the bar is, 0 to 1. Empty once the body is whole again, which is what
## keeps a healthy crowd clean.
func pip_ratio() -> float:
	if health == null or health.max_health <= 0.0:
		return 0.0
	return clampf(health.current_health / health.max_health, 0.0, 1.0)


## How much of the bar is filled, as a share, so a caller can check it without
## reaching into the nodes.
func pip_fill_share() -> float:
	return _pip_fill.scale.x if _pip_fill != null else 0.0


## Whether the bar is on screen: only while the body is hurt and still standing.
func pip_shown() -> bool:
	return _pip != null and _pip.visible


func _on_health_changed(_current: float, _maximum: float) -> void:
	_refresh_pip()


func _refresh_pip() -> void:
	if _pip == null:
		return
	var ratio := pip_ratio()
	_pip.visible = alive and ratio > 0.0 and ratio < 0.999
	if not _pip.visible:
		return
	# The body node is centred on the drawn cell, so the top of the art is twice
	# its height above the road.
	_pip.position = Vector3(0.0, maxf(0.6, body.position.y * 2.0) + PIP_LIFT, 0.0)
	_pip_fill.scale.x = maxf(ratio, 0.02)
	_pip_fill.position.x = -PIP_WIDTH * (1.0 - ratio) * 0.5
	if _pip_fill_material != null:
		_pip_fill_material.albedo_color = _pip_colour(ratio)


## Green at full, amber at half, red as the body runs out: the same language as
## the hunter's own bar, so a player reads both without learning a second one.
func _pip_colour(ratio: float) -> Color:
	var gold := Color(0.98, 0.74, 0.31)
	var low := Color(0.92, 0.22, 0.24)
	var ok := Color(0.45, 1.0, 0.5)
	var colour: Color
	if ratio >= 0.5:
		colour = gold.lerp(ok, clampf((ratio - 0.5) * 2.0, 0.0, 1.0))
	else:
		colour = low.lerp(gold, clampf(ratio * 2.0, 0.0, 1.0))
	colour.a = 0.95
	return colour


## Turns the arc to the body's current facing. The body keeps turning to the
## player through the wind-up, so the arc has to follow it or it shows a swing
## that will not land where it is drawn.
func _aim_preview() -> void:
	if _preview:
		_preview.rotation.y = atan2(direction.x, direction.z)


## Facing the drawn arc points along, in radians.
func preview_facing() -> float:
	return _preview.rotation.y if _preview else 0.0


## True while the swing's arc is drawn on the road.
func preview_visible() -> bool:
	return _preview != null and _preview.visible


## Reach of the arc last drawn, which is the reach the swing will use.
func preview_radius() -> float:
	return _preview_radius


## Draws the arc for the move being wound up and fades it in with the wind-up.
func _show_preview(shown: bool) -> void:
	if _preview == null:
		return
	_preview.visible = shown
	if shown:
		_draw_preview()


## Rebuilds the arc mesh from the chosen move: its width in degrees and the reach
## the scene gives this body.
func _draw_preview() -> void:
	if _preview == null or attack == null:
		return
	var reach := attack.light_reach * float(_move_data.get("reach", 1.0))
	var width := deg_to_rad(float(_move_data.get("arc", 110.0)))
	var steps := 18
	var mesh := ArrayMesh.new()
	var points := PackedVector3Array()
	var indices := PackedInt32Array()
	points.append(Vector3.ZERO)
	for step in steps + 1:
		var angle := -width * 0.5 + width * float(step) / float(steps)
		points.append(Vector3(sin(angle) * reach, 0.0, cos(angle) * reach))
	for step in steps:
		indices.append(0)
		indices.append(step + 1)
		indices.append(step + 2)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = indices
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	_preview.mesh = mesh
	# The arc is drawn in the body's own space, so it turns with the facing.
	_aim_preview()
	_preview.position = Vector3(0, 0.03, 0)
	_preview_radius = reach
	_preview_material.albedo_color = Color(_telegraph_colour(), 0.3)


## Ramps the glow and a small grow toward the active frame, so the wind-up
## reads at a glance even with a placeholder body.
## What a body does with itself while it has nothing to attack. The poses are
## small: a glance over the shoulder, a shift of weight, a heavy breath out. It
## cycles rather than repeating one, and each body starts at a different point in
## the cycle, so a crowd never moves as one.
func _tick_life(dt: float, waiting: bool) -> void:
	if _sprite == null or not alive:
		return
	if not waiting or _sprite.animation == "hurt" or _sprite.animation == "dead":
		_idle_act = &""
		return
	if _idle_left <= 0.0:
		_idle_cycle += 1
		_idle_act = IDLE_ACTS[_idle_cycle % IDLE_ACTS.size()]
		_idle_left = (1.4 + 0.5 * fmod(_life_seed * 3.7 + _idle_cycle, 1.0)) / cadence()
		if _idle_act == &"look":
			# Turn away from the player and back, as if weighing the ground.
			_sway = 0.22 * (1.0 if _idle_cycle % 2 == 0 else -1.0)
		elif _idle_act == &"shuffle":
			_sway = 0.10
		else:
			_sway = 0.0
	_match_sway(dt)


## Eases the sprite across toward whatever the current idle pose asks for, so a
## glance is a movement rather than a snap. The sprite is billboarded, and Godot
## ignores a billboarded sprite's node rotation, so a pose has to move it rather
## than tilt it.
func _match_sway(dt: float) -> void:
	if body == null:
		return
	var target := _sway * _base_scale.x if _idle_act != &"" else 0.0
	body.position.x = lerpf(body.position.x, target, clampf(dt * 5.0, 0.0, 1.0))


## Writes the body's size and its sideways shift for this frame: the breath, the
## pop, and the extra grow of a wind-up all land here, so a waiting body moves
## without needing a row of its own.
func _apply_body(dt: float) -> void:
	if body == null or not alive:
		return
	var grow := 1.0 + _pop + _breath()
	if state == State.TELEGRAPH:
		grow += 0.06 * clampf(state_time / maxf(_telegraph_span, 0.01), 0.0, 1.0)
	body.scale = _base_scale * grow
	if _sprite:
		_sprite.position.y = _base_height * grow
	# The ground under the sprite moves at its own speed, so the legs have to as
	# well: a body crossing at half pace plays its walk at half rate instead of
	# skating, and a body that stops stops animating through it.
	if _sprite:
		var ground := Vector2(velocity.x, velocity.z).length()
		var moving := _sprite.animation in LOCOMOTION
		_sprite.speed_scale = clampf(ground / maxf(speed, 0.01), 0.4, 1.8) if moving else 1.0
	_match_sway(dt)


## Drops this body's hazard where it stands. Nothing happens for a body that
## carries none, which is what keeps the other archetypes free of it.
func _leave_hazard() -> void:
	if hazard_scene == null or not is_inside_tree():
		return
	var pool := hazard_scene.instantiate()
	if pool == null:
		return
	var holder := get_parent()
	if holder == null:
		return
	# The stage is the body's sibling in the scene, and the hazard needs it to
	# know when the run has stopped.
	var stage := holder.get_node_or_null("Stage") as Stage
	if stage == null and holder.get_parent() != null:
		stage = holder.get_parent().get_node_or_null("Stage") as Stage
	if stage != null and pool.has_method("setup"):
		pool.setup(self, stage)
	# The zone and breed curve lands on the attack; a hazard is this body's only
	# damage, so it carries the same multiplier out onto the road.
	if attack != null:
		pool.set("damage_mult", attack.damage_mult)
	holder.add_child(pool)
	pool.global_position = Vector3(global_position.x, 0.05, global_position.z)


## Element this body's bolts are thrown in: the element of the zone it fights in,
## read off the stage. A body with no stage throws the Spire's lightning.
func _zone_element() -> StringName:
	var holder := get_parent()
	if holder == null:
		return Elements.LIGHTNING
	var stage := holder.get_node_or_null("Stage") as Stage
	if stage == null and holder.get_parent() != null:
		stage = holder.get_parent().get_node_or_null("Stage") as Stage
	return stage.zone_element() if stage != null else Elements.LIGHTNING


## True when the move being wound up leaves a hazard instead of swinging for one.
func _move_leaves_hazard() -> bool:
	return hazard_scene != null and bool(_move_data.get("hazard", false))


## A body standing on one drawing reads as a cut-out: the breathing keeps its
## chest moving while it waits, and stops dead when it dies.
func _breath() -> float:
	if not alive or state == State.DEAD:
		return 0.0
	return sin(_life * BREATH_RATE) * BREATH_DEPTH


func _pulse(progress: float, dt: float) -> void:
	if _sprite:
		_sprite.modulate = Color.WHITE.lerp(_glow_colour, 0.35 + 0.65 * progress) * breed_tint
	elif _material:
		_material.emission_energy_multiplier = 0.6 + 2.2 * progress
	if _preview and _preview.visible and _preview_material:
		_preview_material.albedo_color = Color(_telegraph_colour(), 0.28 + 0.32 * progress)
	_pop = maxf(0.0, _pop - dt * 1.2)
	if body:
		var grow := 1.0 + 0.06 * progress + _pop + _breath()
		body.scale = _base_scale * grow
		if _sprite:
			_sprite.position.y = _base_height * grow


func _glow_off() -> void:
	if body:
		body.scale = _base_scale * (1.0 + _breath())
	if _sprite:
		_sprite.modulate = breed_tint
	if _material:
		_material.emission_enabled = false
		_material.emission_energy_multiplier = 0.0
	_pop = 0.0
	if body:
		body.scale = _base_scale
		if _sprite:
			_sprite.position.y = _base_height


func _on_damaged(_amount: float, source: Node, knockback: Vector3) -> void:
	if not alive or source == self:
		return
	if not _staggers(knockback):
		return
	_enter_hurt(knockback)


## A bruiser ignores the first light hits of a burst and its second wind-up
## half, and a heavy hit always staggers. Everything else staggers at once.
func _staggers(knockback: Vector3) -> bool:
	if state == State.TELEGRAPH and not interruptible():
		return false
	if knockback.length() >= HEAVY_PUSH:
		return true
	if _poise_left > 0.0:
		return false
	if stagger_hits <= 1:
		return true
	_hurt_hits += 1
	if _hurt_window <= 0.0:
		_hurt_window = stagger_window
	return _hurt_hits >= stagger_hits


func _enter_hurt(knockback: Vector3) -> void:
	_drop_token()
	_glow_off()
	_set_state(State.HURT)
	velocity.x = knockback.x
	velocity.z = knockback.z
	_hurt_hits = 0
	_hurt_window = 0.0
	_poise_left = poise_time


func _on_died(_source: Node) -> void:
	alive = false
	_stop()
	_drop_token()
	_glow_off()
	# The road remembers this body: whatever it was carrying goes off where it
	# fell, so killing it in the wrong place costs the player ground.
	_leave_hazard()
	_set_state(State.DEAD)
	if body:
		body.visible = false
	if shape:
		shape.set_deferred("disabled", true)
