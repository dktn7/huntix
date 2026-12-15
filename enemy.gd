class_name Enemy
extends CharacterBody3D

## Small melee enemy for the stage, and the base for other enemy types.
## It needs a `Health` child named "Health", an `Attack` child named "Attack"
## and a `Respawn` child named "Respawn".
##
## It waits until the player is inside `notice_range`, walks toward the player,
## and swings when the player is inside `attack_range`. Everything else it needs
## already exists: `Health` for damage and death, `Attack` for the swing,
## `Respawn` for the return, and `Health.died` for the death event.
##
## The body is a plain capsule until enemy art exists. It starts dormant, so the
## stage looks and plays as before. Call `activate(true)` to switch it on.

## Speed in units per second while walking toward the player.
@export var speed: float = 2.6
## Distance at which the enemy notices the player.
@export var notice_range: float = 9.0
## Distance at which the enemy stops and swings.
@export var attack_range: float = 1.7
## Path to the player node.
@export var target_path: NodePath = ^"../Dabik"
## False keeps the enemy hidden and switched off. Tests turn it on.
@export var active: bool = false
## Essence paid to the player when this enemy dies.
@export var essence_reward: int = 10

## Team name. `Attack` skips bodies that share the owner's team.
var team := "enemy"
## True while the enemy can act. `Attack` reads this.
var alive := true
## Flat unit vector toward the player. `Attack` reads this.
var direction := Vector3.LEFT
## Node the enemy walks to.
var target: Node3D

@onready var health: Health = $Health
@onready var attack: Attack = $Attack
@onready var body: MeshInstance3D = $Body
@onready var shape: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	target = get_node_or_null(target_path) as Node3D
	if health:
		health.died.connect(_on_died)
	activate(active)


func _physics_process(dt: float) -> void:
	if not active or not alive:
		velocity = Vector3.ZERO
		return
	velocity.y -= 24.0 * dt
	var to := Vector3.ZERO
	if target and _target_alive():
		to = target.global_position - global_position
		to.y = 0.0
	var gap := to.length()
	if gap <= 0.001 or gap > notice_range:
		velocity.x = 0.0
		velocity.z = 0.0
	elif gap > attack_range:
		direction = to / gap
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
	else:
		direction = to / gap
		velocity.x = 0.0
		velocity.z = 0.0
		attack.light()
	move_and_slide()


## Shows or hides the enemy and switches its body collision.
func activate(value: bool) -> void:
	active = value
	if body:
		body.visible = value
	if shape:
		shape.set_deferred("disabled", not value)
	if not value:
		velocity = Vector3.ZERO


## Clears combat state after a respawn. `Respawn` calls this.
func reset_state() -> void:
	alive = true
	velocity = Vector3.ZERO
	if body:
		body.visible = active


func _target_alive() -> bool:
	var state = target.get("alive")
	return true if state == null else bool(state)


func _on_died(_source: Node) -> void:
	alive = false
	velocity = Vector3.ZERO
	if body:
		body.visible = false
