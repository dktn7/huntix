extends Node3D

## City Breach's story, built into the street the way the Ruin Den's is built into
## its tunnel. The sheets are explicit that this zone is not a war zone but a
## containment failure, and that the facility has no name because the signage burned
## with everything else — so the place is told with what is still standing:
##
## - the reinforced door frame of the facility, with its access panel still
##   blinking green at nobody
## - containment cylinders, cracked and empty, one still sealed and full of fire
## - a facility ID badge fused into melted floor, its serial partly legible
## - a fire-suppression unit still cycling on a building with no roof
## - two signs, one letter short of what they said
##
## Everything is placed against the street city.gd already lays down, and nothing
## here changes gameplay: it is read, not fought over.

const FRAME := "2f2c3a"
const STEEL := "55576a"
const GLASS := "7f8aa0"
const BADGE := "e8e4d4"
const EMBER := "ff7a3c"

var surfaces := {}


func _ready() -> void:
	name = "CityStory"
	_facility_door(Vector3(-9.0, 0.0, -7.6))
	_cylinders()
	_badge(Vector3(1.6, 0.0, 2.4))
	_suppression(Vector3(9.5, 0.0, -7.2))
	_signs()


func _paint(colour: String, lit := false) -> StandardMaterial3D:
	var key := colour if not lit else colour + "|lit"
	if not surfaces.has(key):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(colour)
		if lit:
			mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		surfaces[key] = mat
	return surfaces[key]


func _box(at: Vector3, dims: Vector3, colour: String, lit := false) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = dims
	box.material = _paint(colour, lit)
	obj.mesh = box
	obj.position = at
	add_child(obj)
	return obj


## The frame still standing, walls gone around it, panel still saying yes.
func _facility_door(at: Vector3) -> void:
	for side in [-1.0, 1.0]:
		_box(at + Vector3(side * 0.95, 1.45, 0.0), Vector3(0.24, 2.9, 0.34), FRAME)
	_box(at + Vector3(0.0, 3.0, 0.0), Vector3(2.2, 0.28, 0.36), FRAME)
	# The door itself, off its track and leaning into the rubble.
	var leaf := _box(at + Vector3(0.2, 1.2, 0.5), Vector3(1.5, 2.4, 0.1), STEEL)
	leaf.rotation.z = 0.16
	leaf.rotation.y = 0.2
	# The access panel: green, blinking, nobody left to enter.
	_box(at + Vector3(1.35, 1.5, 0.1), Vector3(0.16, 0.3, 0.12), "1a1f1c")
	var light := _box(at + Vector3(1.36, 1.52, 0.18), Vector3(0.1, 0.1, 0.04), "59d68a", true)
	light.name = "AccessPanel"
	var glow := OmniLight3D.new()
	glow.light_color = Color("59d68a")
	glow.light_energy = 0.7
	glow.omni_range = 2.6
	glow.omni_attenuation = 2.2
	glow.position = at + Vector3(1.36, 1.52, 0.4)
	add_child(glow)
	# Rubble where the wall used to be.
	for i in 9:
		var a := float(i) * 0.7
		var chip := _box(at + Vector3(-2.6 + a, 0.12 + fmod(a, 0.5), 0.6 + fmod(a * 0.7, 0.8)),
			Vector3(0.6, 0.24, 0.5), "3a3644")
		chip.rotation.y = a


## Cylinders: cracked and empty, one still sealed and full of fire.
func _cylinders() -> void:
	var spots := [
		Vector3(-3.4, 0.0, -7.9), Vector3(-1.9, 0.0, -8.6), Vector3(-2.6, 0.0, -6.7),
		Vector3(4.6, 0.0, -7.4),
	]
	for i in spots.size():
		var at: Vector3 = spots[i]
		var barrel := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.42
		cyl.bottom_radius = 0.46
		cyl.height = 1.5
		cyl.radial_segments = 12
		barrel.mesh = cyl
		barrel.position = at + Vector3(0, 0.75, 0)
		add_child(barrel)
		var sealed := i == spots.size() - 1
		barrel.material_override = _paint("ffb35c" if sealed else GLASS, sealed)
		barrel.name = "ContainmentSealed" if sealed else "Containment%d" % i
		barrel.rotation.z = 0.04 * float(i % 3)
		# Collar and the power line running nowhere.
		_box(at + Vector3(0, 1.58, 0), Vector3(0.7, 0.12, 0.7), STEEL)
		if not sealed:
			var line := _box(at + Vector3(0.9, 1.5, 0), Vector3(1.6, 0.05, 0.05), "2a2c33")
			line.rotation.z = 0.22
	if true:
		var fire := OmniLight3D.new()
		fire.light_color = Color(EMBER)
		fire.light_energy = 1.9
		fire.omni_range = 5.0
		fire.omni_attenuation = 1.9
		fire.position = spots[spots.size() - 1] + Vector3(0, 1.1, 0)
		add_child(fire)


## The badge: a pale card fused into floor that melted around it.
func _badge(at: Vector3) -> void:
	var pool := _box(at + Vector3(0, 0.02, 0), Vector3(2.6, 0.06, 2.0), "241f24")
	pool.rotation.y = 0.3
	pool.name = "MeltedFloor"
	var card := _box(at + Vector3(0.1, 0.06, 0.1), Vector3(0.3, 0.02, 0.2), BADGE)
	card.rotation.y = 0.5
	card.name = "FacilityBadge"
	var serial := Label3D.new()
	serial.text = "14-B-0729"
	serial.font_size = 20
	serial.pixel_size = 0.0018
	serial.position = at + Vector3(0.1, 0.1, 0.1)
	serial.rotation.x = -PI * 0.5
	serial.modulate = Color("2a2622")
	serial.outline_size = 0
	add_child(serial)


## Suppression still cycling: vapour hits gate fire and is gone before it lands.
func _suppression(at: Vector3) -> void:
	_box(at + Vector3(0, 2.4, 0), Vector3(0.9, 0.5, 0.4), STEEL).name = "Suppression"
	_box(at + Vector3(0, 2.16, 0.02), Vector3(0.6, 0.08, 0.3), "8ea0b8", true)
	for i in 3:
		var vapour := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 0.1
		cone.bottom_radius = 0.42 + 0.1 * float(i)
		cone.height = 1.1
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_color = Color(0.82, 0.86, 0.9, 0.07)
		cone.material = mat
		vapour.mesh = cone
		vapour.position = at + Vector3(0, 1.55 - 0.3 * float(i), 0.1)
		vapour.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		vapour.name = "Vapour%d" % i
		add_child(vapour)


## Signage, one letter short of what it said.
func _signs() -> void:
	var words := ["—EARCH FA—", "—CILITY"]
	var spots := [Vector3(-6.0, 3.4, -8.4), Vector3(6.8, 3.1, -8.2)]
	for i in words.size():
		var label := Label3D.new()
		label.text = words[i]
		label.font_size = 40
		label.pixel_size = 0.006
		label.position = spots[i]
		label.modulate = Color("b9a68e")
		label.outline_size = 6
		label.outline_modulate = Color("201a18")
		label.name = "Sign%d" % i
		add_child(label)
