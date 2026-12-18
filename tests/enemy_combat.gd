extends SceneTree

# The enemy swing's hit box: what it catches, what it misses, how long it stays
# live and that it never hits one body twice. Run headless:
#   godot --headless --fixed-fps 60 --script tests/enemy_combat.gd

## A body that can be hit: a capsule with a `Health` child and a team name.
class Dummy extends CharacterBody3D:
	var team := "player"
	var health: Health
	var shape: CollisionShape3D

	func _init() -> void:
		shape = CollisionShape3D.new()
		var capsule := CapsuleShape3D.new()
		capsule.radius = 0.4
		capsule.height = 1.6
		shape.shape = capsule
		shape.position = Vector3(0, 0.8, 0)
		add_child(shape)
		health = Health.new()
		health.name = "Health"
		health.max_health = 100.0
		health.invulnerability_time = 0.0
		add_child(health)

func _ready() -> void:
	pass

var wheel := 0
var missed := 0
var swinger: Dummy
var front: Dummy
var beside: Dummy
var behind: Dummy
## A body with real i-frames, so a shove can be checked for not handing them out.
var guarded: Dummy
var swing := EnemyAttack.new()
var hits: Array = []
## Knockback the last hit asked for. `Health` delivers it through its signal, so
## a body with no listener of its own is the honest way to read it.
var last_push := Vector3.ZERO
## Knockback the shove landed on the guarded body alone, so the shove checks
## cannot be satisfied by the same swing hitting a different body.
var guarded_push := Vector3.ZERO

func _initialize() -> void:
	pass

func _physics_process(_delta: float) -> bool:
	wheel += 1
	match wheel:
		1:
			_build()
		2:
			_start()
		3:
			_after_first_tick()
		4:
			_after_second_tick()
		6:
			_stopped()
		8:
			_moves()
		9:
			_shove()
		11:
			_reported()
	return false

func verify(condition: bool, label: String) -> void:
	print("PASS " if condition else "FAIL ", label)
	if not condition:
		missed += 1

func _build() -> void:
	var scene := Node3D.new()
	scene.name = "Stage"
	root.add_child(scene)
	swinger = Dummy.new()
	swinger.team = "enemy"
	scene.add_child(swinger)
	swinger.global_position = Vector3.ZERO
	# Straight in front, off to the side but still inside a 120 degree arc, and
	# squarely behind.
	front = _place(scene, Vector3(1.2, 0, 0), "player")
	beside = _place(scene, Vector3(1.0, 0, 0.8), "player")
	behind = _place(scene, Vector3(-1.2, 0, 0), "player")
	# Inside the arc, and the only body here whose i-frames could hide a second
	# hit: the once-per-swing check needs bodies that cannot absorb one.
	guarded = _place(scene, Vector3(1.0, 0, -0.8), "player")
	guarded.health.invulnerability_time = 0.5
	guarded.health.damaged.connect(func(_amount, _source, push): guarded_push = push)
	swing.hit_landed.connect(func(body, _damage): hits.append(body))
	front.health.damaged.connect(func(_amount, _source, push): last_push = push)

func _place(scene: Node, at: Vector3, team_name: String) -> Dummy:
	var body := Dummy.new()
	body.team = team_name
	scene.add_child(body)
	body.global_position = at
	return body

func _start() -> void:
	print("SWING")
	# A grunt's swing: reach 1.4 from the body, 120 degrees, 0.1 s live.
	swing.begin(swinger, Vector3.RIGHT, 12.0, 1.4, 0.9, &"grunt")
	verify(swing.is_active(), "the swing opens a live window")
	verify(front.health.current_health == 100.0, "nothing lands before the window is ticked")

func _after_first_tick() -> void:
	swing.tick(0.016)
	verify(front.health.current_health == 88.0, "the box lands its damage on the first tick of the window")
	verify(hits.size() >= 2, "one swing catches every body inside the arc")
	verify(beside.health.current_health == 88.0, "a body inside the arc but off to the side is hit too")
	verify(behind.health.current_health == 100.0, "a body behind the swing is not hit")
	var before := front.health.current_health
	swing.tick(0.016)
	verify(front.health.current_health == before, "a second tick does not hit the same body again")
	verify(hits.count(front) == 1, "the body in front is hit exactly once per swing")

func _after_second_tick() -> void:
	verify(swing.is_active(), "the window is still open after two ticks")
	verify(last_push.dot(Vector3.RIGHT) > 0.0, "the hit pushes the body away from the swinger")
	verify(is_equal_approx(last_push.length(), float(EnemyAttack.move_for(&"grunt")["push"])),
		"the push matches the archetype's move")

func _stopped() -> void:
	swing.stop()
	verify(not swing.is_active(), "stopping the swing closes the window")
	var before := front.health.current_health
	swing.tick(0.016)
	verify(front.health.current_health == before, "a stopped swing cannot hit anything")

## The move table: what each archetype can do and what it picks.
func _moves() -> void:
	print("MOVES")
	verify(EnemyAttack.choose(&"bruiser", 1.2, 2.5) == &"shove",
		"a bruiser shoves a player who camps inside its reach")
	verify(EnemyAttack.choose(&"bruiser", 1.2, 0.5) == &"slam",
		"a bruiser slams a player who has only just stepped in")
	verify(EnemyAttack.choose(&"bruiser", 3.0, 5.0) == &"slam",
		"a bruiser out of reach slams rather than shoving")
	verify(EnemyAttack.choose(&"grunt", 1.0, 5.0) == &"swipe",
		"a grunt has one attack and never shoves")
	var shove := EnemyAttack.move_for(&"bruiser", &"shove")
	verify(is_equal_approx(float(shove["damage"]), 0.0), "the shove deals no damage")
	verify(not bool(shove["token"]), "the shove needs no attack token")
	verify(str(shove["anim"]) == "shove", "the shove plays its own row")
	var slam := EnemyAttack.move_for(&"bruiser", &"slam")
	verify(float(slam["telegraph"]) > float(shove["telegraph"]),
		"the slam winds up longer than the shove")

## A shove connects, moves the body, and takes nothing off it.
func _shove() -> void:
	print("SHOVE")
	var before := guarded.health.current_health
	guarded.health.invulnerability_left = 0.0
	guarded_push = Vector3.ZERO
	hits.clear()
	swing.begin(swinger, Vector3.RIGHT, 0.0, 1.4, 0.9, &"bruiser", &"shove")
	swing.tick(0.016)
	verify(hits.has(guarded), "the shove reaches the guarded body")
	verify(guarded.health.current_health == before, "a shove takes no health")
	verify(guarded_push.length() > 0.0, "a shove still moves the body")
	verify(is_equal_approx(guarded.health.invulnerability_left, 0.0),
		"a shove hands out no invulnerability frames")


func _reported() -> void:
	print("CHECKS ", missed, " failed")
	quit(0 if missed == 0 else 1)
