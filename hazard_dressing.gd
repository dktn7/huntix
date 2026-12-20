class_name HazardDressing
extends RefCounted

## The matter a ground hazard leaves lying in it: lumps of charred debris the
## player's feet have to read as solid, with one element prop standing among them
## — a flame tongue, a wisp, a shard, a charged rod. The footprint shader is the
## stain; this is what is stuck in it.
##
## Cheap by rule: a dozen small meshes, shared materials, no physics, no shadows.
## Every node is a child of the zone, so the dressing dies with it, and the break
## is drawn from the zone's own seed so the same hazard always cracks the same
## way instead of shimmering as it is rebuilt.

## Most lumps of debris one hazard puts down.
const MAX_CHUNKS := 12
## Size of the rock a lump is cut from, in metres, before its own jitter.
const CHUNK_SIZE := 0.34
## How far out from the middle the debris is scattered, as a share of `radius`.
const SPREAD := 0.72
## Props standing among the debris, per element.
const PROPS := {
	Elements.FLAME: 4,
	Elements.SHADOW: 4,
	Elements.VOID: 3,
	Elements.LIGHTNING: 3,
}

static var _chunk_mesh: CylinderMesh
static var _chunk_material: StandardMaterial3D
static var _rod_mesh: BoxMesh


## Builds the debris and props for `zone` under a child node named "Dressing" and
## returns it, or null when the zone is not in the tree yet.
static func dress(zone: ElementZone) -> Node3D:
	if zone == null or not zone.is_inside_tree():
		return null
	if zone.get_node_or_null("Dressing") != null:
		return zone.get_node("Dressing") as Node3D
	var root := Node3D.new()
	root.name = "Dressing"
	zone.add_child(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(zone.element) ^ int(zone.radius * 100.0)
	_chunks(root, zone, rng)
	_props(root, zone, rng)
	return root


## Lumps of charred road, thrown flat and tilted, never floating.
static func _chunks(root: Node3D, zone: ElementZone, rng: RandomNumberGenerator) -> void:
	var count := clampi(int(zone.radius * 4.5), 5, MAX_CHUNKS)
	for index in count:
		var lump := MeshInstance3D.new()
		lump.name = "Chunk%d" % index
		lump.mesh = chunk_mesh()
		var size := rng.randf_range(0.7, 1.6)
		lump.scale = Vector3(size, rng.randf_range(0.45, 0.95) * size, size * rng.randf_range(0.7, 1.3))
		lump.rotation = Vector3(rng.randf_range(-0.18, 0.18), rng.randf_range(0.0, TAU), rng.randf_range(-0.18, 0.18))
		var at := _spot(zone, rng)
		lump.position = Vector3(at.x, 0.02 + 0.02 * size, at.y)
		lump.material_override = chunk_material()
		lump.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(lump)


## One element's answer to "what is standing in this": flame tongues, wisps,
## shards or charged rods, placed among the lumps rather than under them.
static func _props(root: Node3D, zone: ElementZone, rng: RandomNumberGenerator) -> void:
	var count := int(PROPS.get(zone.element, 3))
	for index in count:
		var prop := MeshInstance3D.new()
		prop.name = "Prop%d" % index
		var at := _spot(zone, rng) * 0.8
		match zone.element:
			Elements.FLAME:
				prop.mesh = tongue_mesh(rng.randf_range(0.5, 0.95))
				prop.material_override = Fx.glow_material(Elements.FLAME, Fx.STAR)
				prop.position = Vector3(at.x, rng.randf_range(0.16, 0.34), at.y)
			Elements.SHADOW:
				prop.mesh = tongue_mesh(rng.randf_range(0.35, 0.6))
				prop.material_override = Fx.glow_material(Elements.SHADOW, Fx.DOT)
				prop.position = Vector3(at.x, rng.randf_range(0.1, 0.22), at.y)
			Elements.VOID:
				prop.mesh = tongue_mesh(rng.randf_range(0.22, 0.4))
				prop.material_override = Fx.glow_material(Elements.VOID, Fx.SHARD)
				prop.position = Vector3(at.x, rng.randf_range(0.3, 0.62), at.y)
				prop.rotation = Vector3(rng.randf_range(-0.5, 0.5), rng.randf_range(0.0, TAU), rng.randf_range(-0.5, 0.5))
			_:
				var rod := MeshInstance3D.new()
				rod.name = "Rod%d" % index
				rod.mesh = rod_mesh()
				rod.scale = Vector3(rng.randf_range(0.7, 1.2), rng.randf_range(0.8, 1.6), rng.randf_range(0.7, 1.2))
				rod.position = Vector3(at.x, 0.18, at.y)
				rod.rotation = Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(0.0, TAU), rng.randf_range(-0.12, 0.12))
				rod.material_override = chunk_material()
				rod.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				root.add_child(rod)
				prop.mesh = tongue_mesh(0.16)
				prop.material_override = Fx.glow_material(Elements.LIGHTNING, Fx.DOT)
				prop.position = Vector3(at.x, 0.42, at.y)
		prop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(prop)


## A point in the hazard, given as flat (x, z), between the middle and `SPREAD`.
static func _spot(zone: ElementZone, rng: RandomNumberGenerator) -> Vector2:
	var angle := rng.randf_range(0.0, TAU)
	var reach := zone.radius * SPREAD * sqrt(rng.randf_range(0.08, 1.0))
	return Vector2(cos(angle) * reach, sin(angle) * reach)


## Shared faceted rock the lumps are cut from: five sides catch the street light
## on different faces, where a cube reads as a black card lying on the deck.
static func chunk_mesh() -> CylinderMesh:
	if _chunk_mesh == null:
		_chunk_mesh = CylinderMesh.new()
		_chunk_mesh.top_radius = CHUNK_SIZE * 0.42
		_chunk_mesh.bottom_radius = CHUNK_SIZE * 0.5
		_chunk_mesh.height = CHUNK_SIZE * 0.62
		_chunk_mesh.radial_segments = 5
		_chunk_mesh.rings = 1
	return _chunk_mesh


## Shared charred stone the lumps and rods are drawn with.
static func chunk_material() -> StandardMaterial3D:
	if _chunk_material == null:
		_chunk_material = StandardMaterial3D.new()
		_chunk_material.albedo_color = Color(0.19, 0.16, 0.15)
		_chunk_material.roughness = 0.95
		_chunk_material.metallic = 0.0
	return _chunk_material


## A standing quad for the element props, billboarded by the glow material so it
## reads the same from the side-on camera wherever the hunter stands.
static func tongue_mesh(size: float) -> QuadMesh:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(size, size * 1.15)
	return mesh


## Shared upright rod a storm field stands in the road.
static func rod_mesh() -> BoxMesh:
	if _rod_mesh == null:
		_rod_mesh = BoxMesh.new()
		_rod_mesh.size = Vector3(0.06, 0.36, 0.06)
	return _rod_mesh
