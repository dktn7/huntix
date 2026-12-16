extends RefCounted

# Two test profiles for one compatible pose family. Keep clips and stats together.
const SETS = [
	{"label":"Twin daggers","hits":[9,11,18,29],"mana":5,"guard":preload("res://legacy/guard.png"),"clips":preload("res://legacy/polished.tres")},
	{"label":"Frost twins","hits":[8,10,16,25],"mana":10,"guard":preload("res://legacy/guard.png"),"clips":preload("res://legacy/polished.tres")}
]
var slot := 0
var current: Dictionary = SETS[0]
func swap(actor):
	slot = (slot+1)%SETS.size()
	current = SETS[slot]
	actor.library = current.clips
	actor.sprite.material_override.set_shader_parameter("frost",slot==1)

# The layer uses the same frame UVs as the actor, including horizontal mirrors.
var layers := {
	preload("res://art/dabik.png"):preload("res://legacy/layers/side.png"),
	preload("res://art/dabik-city.png"):preload("res://legacy/layers/city.png"),
	preload("res://art/dabik-depth.png"):preload("res://legacy/layers/depth.png"),
	preload("res://art/dabik-front.png"):preload("res://legacy/layers/front.png"),
	preload("res://art/dabik-rear.png"):preload("res://legacy/layers/rear.png"),
	preload("res://legacy/guard.png"):preload("res://legacy/layers/guard.png"),
	preload("res://legacy/legacy.png"):preload("res://legacy/layers/legacy.png"),
	preload("res://legacy/skills.png"):preload("res://legacy/layers/skills.png")
}
var bound: Texture2D
func sync(s: Sprite3D):
	if bound==s.texture: return
	bound = s.texture
	s.material_override.set_shader_parameter("item_layer",layers.get(bound))
	s.material_override.set_shader_parameter("frost",slot==1 and layers.has(bound))
