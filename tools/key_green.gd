extends SceneTree

# Turns a green-screen strip from the image generator into an RGBA strip the
# sheet builder can cut frames out of. The generators pour a flat or slightly
# graded green behind the character because they cannot reliably produce alpha,
# so the background is keyed out here by how much green dominates each pixel.
#
# Run headless with the input and output paths:
#   godot --headless --script tools/key_green.gd -- --in=art/enemies/raw/vrael-idle.png --out=art/enemies/vrael-idle.png
#
# `--threshold` is how far green must lead red and blue before a pixel counts as
# background. The characters carry olive cloth, which is greenish too, so the
# value is well above what cloth reaches and below what the screen does.

## How far green must beat red and blue to be called background.
const THRESHOLD := 46.0
## Green every background pixel has at least. A dark olive cloth pixel keeps
## under this, which keeps the trousers.
const FLOOR := 118.0
## Pixels this far short of the threshold stay fully opaque, so a soft edge keeps
## its colour instead of haloing.
const SOFT := 26.0

var missed := 0


func _initialize() -> void:
	var from := ""
	var to := ""
	var frames := 0
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--in="):
			from = arg.trim_prefix("--in=")
		elif arg.begins_with("--out="):
			to = arg.trim_prefix("--out=")
		elif arg.begins_with("--frames="):
			frames = int(arg.trim_prefix("--frames="))
	if from.is_empty() or to.is_empty():
		print("USAGE --in=<image> --out=<image>")
		quit(1)
		return
	var image := Image.load_from_file(ProjectSettings.globalize_path(from))
	if image == null:
		print("MISSING ", from)
		quit(1)
		return
	image.convert(Image.FORMAT_RGBA8)
	var keyed := 0
	for y in image.get_height():
		for x in image.get_width():
			var colour := image.get_pixel(x, y)
			var lead := colour.g * 255.0 - maxf(colour.r, colour.b) * 255.0
			# The ramp starts below the threshold, so a pixel just short of it keeps
			# its colour at partial alpha instead of being skipped and left opaque.
			var ramp := THRESHOLD - SOFT
			if colour.g * 255.0 < FLOOR or lead <= ramp:
				continue
			keyed += 1
			var soft := clampf((lead - ramp) / SOFT, 0.0, 1.0)
			image.set_pixel(x, y, Color(colour.r, colour.g, colour.b, 1.0 - soft))
	if frames > 0:
		image = _square(image, frames)
	var error := image.save_png(ProjectSettings.globalize_path(to))
	if error != OK:
		print("FAIL saving ", to)
		quit(1)
		return
	var total := image.get_width() * image.get_height()
	print("PASS keyed ", keyed, " of ", total, " pixels (",
		roundf(100.0 * keyed / total), "%)")
	if frames > 0:
		print("PASS squared into ", frames, " cells of ", image.get_height(), " px")
	quit(0)


## Cuts a strip of `count` figures into square cells, one per figure, laid out
## left to right. The sheet builder reads a strip as `width / height` square
## pieces, so a generated strip whose figures are narrow and tall has to be
## squared here or the builder cuts two figures into one cell.
func _square(image: Image, count: int) -> Image:
	var height := image.get_height()
	var width := image.get_width()
	var piece := width / count
	var out := Image.create(count * height, height, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	for index in count:
		var from := Rect2i(index * piece, 0, piece, height)
		var taken := image.get_region(from)
		# A figure narrower than the cell is centred in it, so every cell keeps
		# the same distance from the body to the edge.
		var offset := (height - piece) / 2
		out.blit_rect(taken, Rect2i(0, 0, piece, height), Vector2i(index * height + offset, 0))
	return out
