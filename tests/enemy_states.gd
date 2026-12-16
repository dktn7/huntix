extends SceneTree

# The state machine's transition table, checked as data. Run headless:
#   godot --headless --fixed-fps 60 --script tests/enemy_states.gd

var missed := 0

func _initialize() -> void:
	var table: Dictionary = Enemy.CAN_ENTER
	_allows(table, Enemy.State.IDLE, Enemy.State.AGGRO, "idle to aggro")
	_allows(table, Enemy.State.IDLE, Enemy.State.RETREAT,
		"idle to retreat, so a ranged body spawning close backs off")
	_allows(table, Enemy.State.IDLE, Enemy.State.TELEGRAPH, "idle to telegraph")
	_allows(table, Enemy.State.AGGRO, Enemy.State.TELEGRAPH, "aggro to telegraph")
	_allows(table, Enemy.State.TELEGRAPH, Enemy.State.ATTACK, "telegraph to attack")
	_allows(table, Enemy.State.ATTACK, Enemy.State.RECOVER, "attack to recover")
	_allows(table, Enemy.State.ATTACK, Enemy.State.HURT, "a hit interrupts a swing")
	_allows(table, Enemy.State.HURT, Enemy.State.AGGRO, "hurt back to aggro")
	_allows(table, Enemy.State.RECOVER, Enemy.State.AGGRO, "recover back to aggro")
	_allows(table, Enemy.State.TELEGRAPH, Enemy.State.HURT, "a hit interrupts a wind-up")
	_allows(table, Enemy.State.IDLE, Enemy.State.DEAD, "idle to dead")
	_refuses(table, Enemy.State.ATTACK, Enemy.State.TELEGRAPH, "a swing cannot start a wind-up")
	_refuses(table, Enemy.State.DEAD, Enemy.State.AGGRO, "a dead body cannot wake up")
	_refuses(table, Enemy.State.DEAD, Enemy.State.TELEGRAPH, "a dead body cannot wind up")
	_refuses(table, Enemy.State.RETREAT, Enemy.State.ATTACK, "a retreat skips the state machine")
	for state in table.keys():
		verify(table[state].size() > 0, "every state leads somewhere")
	print("CHECKS ", missed, " failed")
	quit(0 if missed == 0 else 1)

func verify(ok: bool, label: String) -> void:
	print("PASS " if ok else "FAIL ", label)
	if not ok:
		missed += 1

func _allows(table: Dictionary, from, to, label: String) -> void:
	verify(table.has(from) and table[from].has(to), label)

func _refuses(table: Dictionary, from, to, label: String) -> void:
	verify(not table.has(from) or not table[from].has(to), label)
