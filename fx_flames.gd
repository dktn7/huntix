extends Node3D

## Animated flame field for a ground zone: a few camera-facing quads drawn by
## `fx_flame.gdshader`, each with its own seed so their tongues do not match.
## `Fx.zone` adds one under `FxZone` for a flame zone. It drifts the shader
## clock in `_process` and dies with its owner. Presentation only.
# The shader is loaded by path so this script has no cyclic class reference.

## Element whose tones tint the flame, normally `Elements.FLAME`.
var element: StringName = &"flame"
## Radius of the burning patch in metres.
var radius := 1.6

var _time := 0.0
var _materials: Array[ShaderMaterial] = []


func _ready() -> void:
	var shader := load("res://fx_flame.gdshader") as Shader
	if shader == null:
		return
	var r := maxf(0.4, radius)
	var hot := Elements.hot_of(element)
	var fill := Elements.color_of(element)
	var deep := Elements.soft_of(element).lerp(Color(0.28, 0.04, 0.01), 0.45)
	var spots := [
		Vector3(-0.42, 0.0, -0.18), Vector3(0.38, 0.0, -0.06), Vector3(0.02, 0.0, 0.34),
		Vector3(-0.18, 0.0, -0.42), Vector3(0.56, 0.0, 0.36), Vector3(-0.55, 0.0, 0.32),
	]
	var count := clampi(int(round(r * 3.6)), 3, spots.size())
	for i in count:
		var spot: Vector3 = spots[i]
		var width := r * (0.95 + 0.12 * float((i * 7) % 3))
		var height := r * (1.25 + 0.16 * float((i * 5) % 4))
		var quad := QuadMesh.new()
		quad.size = Vector2(width, height)
		var material := ShaderMaterial.new()
		material.shader = shader
		material.set_shader_parameter("hot", hot)
		material.set_shader_parameter("fill", fill)
		material.set_shader_parameter("deep", deep)
		material.set_shader_parameter("seed", float(i) * 13.7 + r * 3.1)
		material.set_shader_parameter("seconds", 0.0)
		material.set_shader_parameter("strength", 1.0)
		quad.material = material
		var node := MeshInstance3D.new()
		node.name = "FlameQuad%d" % i
		node.mesh = quad
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.position = Vector3(spot.x * r, height * 0.5 - 0.04, spot.z * r)
		add_child(node)
		_materials.append(material)


func _process(delta: float) -> void:
	if _materials.is_empty():
		return
	_time += delta
	for i in _materials.size():
		_materials[i].set_shader_parameter("seconds", _time + float(i) * 1.37)
