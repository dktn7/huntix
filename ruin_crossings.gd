extends Node3D

## The three chambers the Ruin Den's waves are fought in, and the doors between
## them. The interface is `crossings.gd`'s: a gate per boundary that opens when
## the courtyard behind is clear, guide lights along the way through, and a
## refresh driven by the stage.
##
## From `huntix-legacy/docs/zones/RUIN-DEN.md`: crumbled support columns and pipe
## sections, collapsed archways, rubble mounds that eat the edges of the lane, and
## the last chamber being not a chamber — a far wall that was always the boss. The
## walls here rise when the fight starts, which is the arena gesture the doc asks
## for in ZARTH's second phase; phasing proper waits for his scene.

@onready var city = get_parent()
@onready var stage: Stage = city.get_node("Stage")

const EARTH_DARK := "2a241f"
const STONE := "4a443d"
const FISSURE := "ff7a3c"
const GATE_IRON := "241f1b"
const GUIDE := "ff8a4a"

var gates: Array[Node3D] = []
var guide_lights: Array[Node3D] = []
## Rubble walls that rise when the boss starts, narrowing the last chamber.
var closing_walls: Array[Node3D] = []
## The far wall of the last chamber, which Zarth stands up out of.
var far_wall: Node3D
var wall_plates: Array[Node3D] = []
var wall_light: OmniLight3D
var _sealed := false
var _wall_open := false


func _ready() -> void:
	name = "RuinedCrossings"
	for index in range(1, 4):
		_build(index)
	stage.changed.connect(refresh)
	stage.boss_started.connect(_seal_arena)
	refresh()


func refresh() -> void:
	for i in gates.size():
		var open := stage.route_open and stage.wave == i + 1
		gates[i].position.x = 4.0 if stage.block_x > i * Stage.BLOCK else 0.0
		gates[i].visible = not open
		guide_lights[i].visible = open


## One chamber, dressed as a place seven people stopped coming back from.
func _build(index: int) -> void:
	var x := Stage.BLOCK * index
	_south_rubble(x, index)
	_support_columns(x, index)
	# A collapsed archway over the west side of each chamber: the way in was
	# wider once.
	_arch(x - 12.0, index)
	# Pipe sections stacked along the north wall, some still bracketed.
	for i in 6:
		var at := Vector3(x - 13.0 + i * 5.0, 1.1 + (i % 3) * 0.42, -7.6)
		var pipe = city.block(at, Vector3(4.4, 0.36, 0.36), STONE)
		pipe.rotation.z = 0.04 * float((i % 3) - 1)
		if i % 2 == 0:
			city.block(at + Vector3(0.0, 0.0, 0.34), Vector3(0.4, 0.6, 0.2), EARTH_DARK)
	_gate(x - 16.0, index)
	if index == 3:
		_boss_chamber(x)


## Rubble mounds that eat the edges of the fighting floor. The lane stays clear,
## the shoulders do not.
func _south_rubble(x: float, index: int) -> void:
	var south: float = Stage.SOUTH[index] - 2.2
	for i in 16:
		var at := Vector3(x - 16.0 + i * 2.0, 0.0, south + rng_offset(i, index) * 1.4)
		var size := Vector3(1.5 + rng_offset(i + 7, index) * 1.2, 0.5 + rng_offset(i + 3, index) * 0.9, 1.1)
		var rock = city.block(at + Vector3(0.0, size.y * 0.5, 0.0), size, STONE)
		rock.rotation.y = rng_offset(i + 11, index) * 0.8
		if i % 5 == 2:
			city.block(at + Vector3(0.0, size.y, 0.0), Vector3(0.9, 0.1, 0.2), FISSURE, true)

## Crumbled support columns: the midground that makes a tunnel read as a room.
func _support_columns(x: float, index: int) -> void:
	for i in 3:
		var at := Vector3(x - 9.0 + i * 9.0, 0.0, -7.0)
		var height := 5.2 - rng_offset(i, index) * 2.4
		city.block(at + Vector3(0.0, height * 0.5, 0.0), Vector3(0.9, height, 0.9), STONE)
		city.block(at + Vector3(0.0, height + 0.2, 0.0), Vector3(1.4, 0.4, 1.4), EARTH_DARK)
		# Broken lengths of it lie where they fell.
		var fall = city.block(at + Vector3(1.1, 0.42, 1.3), Vector3(0.8, 0.8, 2.6), STONE)
		fall.rotation.y = 0.4


## The way in, half fallen: two stubby piers and a lintel that no longer meets.
func _arch(x: float, index: int) -> void:
	for side in [-1, 1]:
		city.block(Vector3(x, 2.1, side * 6.4), Vector3(1.1, 4.2, 0.9), STONE)
		city.block(Vector3(x, 4.3, side * 6.4), Vector3(1.5, 0.5, 1.3), EARTH_DARK)
	var lintel = city.block(Vector3(x, 4.5, -6.0), Vector3(1.0, 0.6, 12.2), EARTH_DARK)
	lintel.rotation.z = 0.03 * float(index)


## A bulkhead across the lane: the doors the waves open one at a time.
func _gate(x: float, index: int) -> void:
	var gate := Node3D.new()
	add_child(gate)
	var guide := Node3D.new()
	add_child(guide)
	gates.append(gate)
	guide_lights.append(guide)
	city.block_mesh(gate, Vector3(x, 0.0, 0.0), Vector3(0.7, 6.2, 22.0), GATE_IRON)
	city.block_mesh(gate, Vector3(x, 3.0, 0.0), Vector3(0.9, 0.35, 22.0), "3a332c")
	for i in 9:
		city.block_mesh(gate, Vector3(x, 0.7 + i * 0.62, 0.0), Vector3(0.85, 0.08, 21.0), "4a4238")
	for side in [-1, 1]:
		for j in 6:
			city.block_mesh(guide, Vector3(x + 1.2, 0.03, side * (1.4 + j * 1.5)), Vector3(0.5, 0.03, 0.16), GUIDE, true)
		city.block_mesh(guide, Vector3(x + 0.9, 1.2, side * 9.2), Vector3(0.18, 1.6, 0.18), GUIDE, true)


## The last chamber is the boss: a far wall that was never a wall, and rubble that
## rises to take the room back once the fight starts.
##
## The far wall is built as stacked plates under its own node, because it is not
## scenery: it is what Zarth was standing in. `open_wall()` is the reveal — the
## plates grind and settle and the seams flare — and it is driven by
## `zarth_entrance.gd` while the camera holds on it.
func _boss_chamber(x: float) -> void:
	far_wall = Node3D.new()
	far_wall.name = "ZarthWall"
	add_child(far_wall)
	for i in 5:
		var plate = city.block_mesh(far_wall, Vector3(x + 16.5, 0.72 + i * 1.36, 0.0),
			Vector3(1.4, 1.32, 22.0), STONE)
		wall_plates.append(plate)
	for i in 9:
		city.block_mesh(far_wall, Vector3(x + 16.1, 0.6 + i * 0.7, 0.0),
			Vector3(0.2, 0.1, 18.0), FISSURE if i % 2 else EARTH_DARK, i % 2 == 0)
	# The seams light is what makes the wall read as a body before it moves.
	wall_light = OmniLight3D.new()
	wall_light.name = "WallLight"
	wall_light.light_color = Color("ff7a3c")
	wall_light.light_energy = 0.6
	wall_light.omni_range = 14.0
	wall_light.omni_attenuation = 1.6
	wall_light.position = Vector3(x + 14.0, 2.6, 0.0)
	add_child(wall_light)
	for side in [-1, 1]:
		var wall := Node3D.new()
		add_child(wall)
		city.block_mesh(wall, Vector3(x + side * 6.0, -3.2, 0.0), Vector3(1.6, 6.4, 14.0), STONE)
		city.block_mesh(wall, Vector3(x + side * 6.0, -3.0, 0.0), Vector3(1.2, 6.0, 14.0), EARTH_DARK)
		closing_walls.append(wall)


## The reveal: the far wall grinds, the plates settle out of line and the seams
## flare. Nothing here changes the fight's numbers; it is the body arriving.
func open_wall() -> void:
	if _wall_open:
		return
	_wall_open = true
	if wall_light:
		var flare := create_tween()
		flare.tween_property(wall_light, "light_energy", 9.0, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		flare.tween_property(wall_light, "light_energy", 3.2, 1.6).set_trans(Tween.TRANS_SINE)
	for i in wall_plates.size():
		var plate: Node3D = wall_plates[i]
		var grind := plate.create_tween()
		grind.tween_property(plate, "position:x", plate.position.x + 0.42 + 0.16 * float(i), 0.85).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		grind.parallel().tween_property(plate, "position:y", plate.position.y - 0.34 - 0.1 * float(i), 1.15)
		grind.parallel().tween_property(plate, "rotation:z", 0.035 * (1.0 if i % 2 == 0 else -1.0), 1.15)


## Puts the wall back the way it was built, for a cancelled reveal.
func close_wall() -> void:
	if not _wall_open:
		return
	_wall_open = false
	if wall_light:
		wall_light.light_energy = 0.6
	for i in wall_plates.size():
		var plate: Node3D = wall_plates[i]
		plate.position.x -= 0.42 + 0.16 * float(i)
		plate.position.y += 0.34 + 0.1 * float(i)
		plate.rotation.z = 0.0


## The far wall moves in once the fight starts. Presentation and geometry only:
## the fight's own numbers do not change.
func _seal_arena(_boss: Node) -> void:
	if _sealed:
		return
	_sealed = true
	for i in closing_walls.size():
		var wall := closing_walls[i]
		var tween := wall.create_tween()
		tween.tween_property(wall, "position:y", 3.2, 1.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func rng_offset(index: int, salt: int) -> float:
	var n := sin(float(index) * 12.9898 + float(salt) * 78.233) * 43758.5453
	return n - floor(n)
