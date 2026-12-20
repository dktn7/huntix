extends SceneTree

## The strip key: a redrawn frame comes off the generator on a green screen, and
## the sheet has to come out with the screen gone and the body whole. The body is
## stone — neutral, warm and red — so the screen is separated by how far green
## sits above the other two channels, not by "not the backdrop colour", which ate
## the stone itself.

const Builder = preload("res://tools/build_enemy_sheets.gd")

var passed := 0
var failed := 0


func _initialize() -> void:
	var image := Image.create(40, 40, false, Image.FORMAT_RGBA8)
	image.fill(Color("1fd11f"))
	# The body: a neutral stone block with a warm edge and a red fissure through it.
	for y in range(10, 30):
		for x in range(10, 30):
			image.set_pixel(x, y, Color("8d8579"))
	for x in range(10, 30):
		image.set_pixel(x, 10, Color("b58a5a"))
		image.set_pixel(x, 20, Color("ff6a30"))
	# A green sliver the character carries: inside the body, it must survive,
	# because only the screen that reaches the border is removed.
	image.set_pixel(15, 15, Color("3ad13a"))
	var cleared := Builder._clear_screen(image)
	verify(cleared.get_pixel(1, 1).a <= 0.05, "the screen at the border is gone")
	verify(cleared.get_pixel(20, 38).a <= 0.05, "the screen along the bottom is gone")
	verify(cleared.get_pixel(20, 15).a > 0.9, "the stone body is untouched")
	verify(cleared.get_pixel(20, 10).a > 0.9, "the warm edge is untouched")
	verify(cleared.get_pixel(20, 20).a > 0.9, "the red fissure is untouched")
	verify(cleared.get_pixel(15, 15).a > 0.9, "a green detail inside the body survives")
	# A frame with no screen at all is left exactly as it was.
	var plain := Image.create(8, 8, false, Image.FORMAT_RGBA8)
	plain.fill(Color("404040"))
	var kept := Builder._clear_screen(plain)
	verify(kept.get_pixel(4, 4).a > 0.9, "a frame with no screen is left alone")
	print("TOTAL pass=%d fail=%d" % [passed, failed])
	quit(0 if failed == 0 else 1)


func verify(ok: bool, what: String) -> void:
	if ok:
		passed += 1
		print("PASS ", what)
	else:
		failed += 1
		print("FAIL ", what)
