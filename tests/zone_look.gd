extends SceneTree

# Checks that every body can wear its zone's sheet: the recolours exist for each
# kind and zone, a body past zone 1 swaps to its zone's art and keeps playing its
# row, zone 1 keeps the sheet it was drawn with, and a body asked for a zone with
# no sheet is left alone rather than half-built.
# Run headless:
#   godot --headless --fixed-fps 60 --script tests/zone_look.gd

const KINDS := ["grunt", "ranged", "bruiser", "husk"]
const ZONES := [2, 3, 4]

var tick := 0
var missed := 0
var stage: Stage
var grunt: Enemy


func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	change_scene_to_file("res://city_breach.tscn")


func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1


func _physics_process(_delta):
	if not current_scene:
		return false
	stage = current_scene.get_node("Stage")
	tick += 1
	if tick != 1:
		return false
	for kind in KINDS:
		for zone in ZONES:
			var path := "res://art/enemies/%s-sheet-%d.png" % [kind, zone]
			verify(ResourceLoader.exists(path), "%s wears a sheet for zone %d" % [kind, zone])
	var base := load("res://art/enemies/grunt-sheet.png") as Texture2D
	var ruin := load("res://art/enemies/grunt-sheet-2.png") as Texture2D
	var shadows := load("res://art/enemies/grunt-sheet-3.png") as Texture2D
	verify(base != null and ruin != null and shadows != null, "the grunt's sheets load")
	if ruin != null and shadows != null:
		var ruin_image := ruin.get_image()
		var shadow_image := shadows.get_image()
		verify(ruin_image.get_pixel(150, 300) != shadow_image.get_pixel(150, 300),
			"two zones do not share one palette")
		var base_image := base.get_image()
		var changed := 0
		for y in range(0, base_image.get_height(), 7):
			for x in range(0, base_image.get_width(), 7):
				if base_image.get_pixel(x, y) != ruin_image.get_pixel(x, y):
					changed += 1
		verify(changed > 200, "the Ruin Den recolour moves a real share of the sheet")

	grunt = (load("res://grunt.tscn") as PackedScene).instantiate() as Enemy
	current_scene.add_child(grunt)
	var drawn := grunt.sheet_texture
	grunt.set_zone_look(1)
	verify(grunt.sheet_texture == drawn, "zone 1 keeps the sheet it was drawn with")
	grunt.set_zone_look(3)
	verify(grunt.sheet_texture != drawn, "zone 3 gives the body its zone's sheet")
	verify(grunt.sheet_texture.resource_path.ends_with("grunt-sheet-3.png"),
		"the body wears the Shadow Core sheet")
	verify(grunt.get_node("Body").sprite_frames != null
		and grunt.get_node("Body").sprite_frames.has_animation("walk"),
		"the swapped sheet still carries the rows")
	var shadowed := grunt.sheet_texture
	grunt.set_zone_look(7)
	verify(grunt.sheet_texture == shadowed, "a zone with no sheet leaves the body alone")

	# The stage is what hands the look out, so a body it scales has to come back
	# wearing the zone's art rather than the sheet its scene was built with.
	var spawned := (load("res://ranged.tscn") as PackedScene).instantiate() as Enemy
	current_scene.add_child(spawned)
	stage.zone = 4
	stage._scale_enemy(spawned)
	verify(spawned.sheet_texture.resource_path.ends_with("ranged-sheet-4.png"),
		"a body the stage scales wears the zone's sheet")
	stage.zone = 1
	print("CHECKS ", missed, " failed")
	quit(0 if missed == 0 else 1)
	return false
