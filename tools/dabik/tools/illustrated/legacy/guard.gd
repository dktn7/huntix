extends RefCounted

const TEXTURE = preload("res://legacy/guard.png")
const ENTER := 4.0
const LEAVE := 4.8
const LINGER := 72
const BRIDGE := 6
var remaining := 0
var age := 0
var side := 1

func update(delta: Vector3, alive: bool, attacking: bool):
	var distance := Vector2(delta.x,delta.z).length()
	var radius := LEAVE if remaining>BRIDGE else ENTER
	if alive and (distance<=radius or attacking):
		remaining = LINGER
	elif remaining:
		remaining -= 1
	if not remaining:
		age = 0
		return
	age += 1
	if alive and not attacking and absf(delta.x)>0.24:
		side = -1 if delta.x<0 else 1

func pose() -> int:
	if age<=BRIDGE or remaining<=BRIDGE:
		return 9
	# 1.6 s per breath. Close the eyes briefly once every other cycle.
	var tick := (age-BRIDGE-1)%192
	if tick>=96 and tick<102:
		return 8
	return int(tick/12)%8
