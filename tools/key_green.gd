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
## A strip can arrive on an opaque painted panel instead of a green screen. When
## the border is one colour, that colour is background: it is flooded from the
## edge inward so a white or grey panel leaves the same clean margin a key would.
const PANEL_REACH := 0.09
## Pixels this close to the panel colour are taken whole; the ramp up to
## PANEL_REACH leaves the antialiased edge part-transparent instead of ragged.
const PANEL_SOLID := 0.04

var missed := 0


func _initialize() -> void:
	var from := ""
	var to := ""
	var frames := 0
	var clean := false
	var white := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--in="):
			from = arg.trim_prefix("--in=")
		elif arg.begins_with("--out="):
			to = arg.trim_prefix("--out=")
		elif arg.begins_with("--frames="):
			frames = int(arg.trim_prefix("--frames="))
		elif arg == "--clean":
			clean = true
		elif arg == "--white":
			white = true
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
	keyed += _unpanel(image)
	# Fire can close a ring around a patch of the panel, so the flood from the
	# border never reaches it and a white block is left standing in the flames.
	# The neutral-white pass takes what is left of the panel and nothing painted:
	# VRAEL's glow is saturated orange, so only flat paper matches.
	if white:
		keyed += _paper(image)
	# A dying pose can come back with the parts the generator dropped still
	# floating: a hand or a plate hanging in the air beside the body. Keeping only
	# the largest island in each frame leaves the body and nothing else.
	if clean and frames > 0:
		image = _largest(image, frames)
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


## Removes a flat panel the figures were drawn on, when the generator ignored the
## green screen and painted the background instead. Only what the border can
## reach is taken, so a white highlight inside a figure stays where it is.
func _unpanel(image: Image) -> int:
	var width := image.get_width()
	var height := image.get_height()
	var panel := image.get_pixel(0, 0)
	if panel.a <= 0.5:
		return 0
	for corner in [Vector2i(width - 1, 0), Vector2i(0, height - 1), Vector2i(width - 1, height - 1)]:
		if _distance(image.get_pixel(corner.x, corner.y), panel) > PANEL_REACH:
			return 0
	var seen := PackedByteArray()
	seen.resize(width * height)
	var stack := []
	for x in width:
		stack.append(Vector2i(x, 0))
		stack.append(Vector2i(x, height - 1))
	for y in height:
		stack.append(Vector2i(0, y))
		stack.append(Vector2i(width - 1, y))
	var taken := 0
	while not stack.is_empty():
		var at: Vector2i = stack.pop_back()
		if at.x < 0 or at.y < 0 or at.x >= width or at.y >= height:
			continue
		var index := at.y * width + at.x
		if seen[index] == 1:
			continue
		seen[index] = 1
		var colour := image.get_pixel(at.x, at.y)
		if colour.a > 0.04:
			var gap := _distance(colour, panel)
			if gap <= PANEL_REACH:
				taken += 1
				var soft := clampf((gap - PANEL_SOLID) / (PANEL_REACH - PANEL_SOLID), 0.0, 1.0)
				image.set_pixel(at.x, at.y, Color(colour.r, colour.g, colour.b, soft))
			else:
				# A figure is a wall: the flood stops at its edge.
				continue
		stack.append(Vector2i(at.x + 1, at.y))
		stack.append(Vector2i(at.x - 1, at.y))
		stack.append(Vector2i(at.x, at.y + 1))
		stack.append(Vector2i(at.x, at.y - 1))
	return taken


## How far apart two colours are, on their widest channel.
func _distance(a: Color, b: Color) -> float:
	return maxf(maxf(absf(a.r - b.r), absf(a.g - b.g)), absf(a.b - b.b))


## Clears what is left of a white panel: pixels that are near-white and neutral,
## which a painted character or its flames are not. The ramp keeps a soft edge.
func _paper(image: Image) -> int:
	var taken := 0
	for y in image.get_height():
		for x in image.get_width():
			var colour := image.get_pixel(x, y)
			if colour.a <= 0.04:
				continue
			var low := minf(colour.r, minf(colour.g, colour.b))
			var spread := maxf(colour.r, maxf(colour.g, colour.b)) - low
			if low < 0.82 or spread > 0.12:
				continue
			taken += 1
			var soft := clampf((low - 0.82) / 0.06, 0.0, 1.0)
			image.set_pixel(x, y, Color(colour.r, colour.g, colour.b, 1.0 - soft))
	return taken


## Keeps the largest opaque island in each of `count` even slices of the strip
## and clears the rest, which is how a dropped hand or a detached plate goes.
func _largest(image: Image, count: int) -> Image:
	var width := image.get_width()
	var height := image.get_height()
	var piece := width / count
	var kept := 0
	for slice in count:
		var from_x := slice * piece
		var seen := {}
		var best := {}
		for y in height:
			for x in range(from_x, mini(from_x + piece, width)):
				if seen.has(Vector2i(x, y)) or image.get_pixel(x, y).a <= 0.5:
					continue
				var island := {}
				var stack := [Vector2i(x, y)]
				while not stack.is_empty():
					var at: Vector2i = stack.pop_back()
					if at.x < from_x or at.x >= mini(from_x + piece, width) or at.y < 0 or at.y >= height:
						continue
					if seen.has(at) or image.get_pixel(at.x, at.y).a <= 0.5:
						continue
					seen[at] = true
					island[at] = true
					stack.append(Vector2i(at.x + 1, at.y))
					stack.append(Vector2i(at.x - 1, at.y))
					stack.append(Vector2i(at.x, at.y + 1))
					stack.append(Vector2i(at.x, at.y - 1))
				if island.size() > best.size():
					best = island
		for y in height:
			for x in range(from_x, mini(from_x + piece, width)):
				if image.get_pixel(x, y).a > 0.5 and not best.has(Vector2i(x, y)):
					kept += 1
					image.set_pixel(x, y, Color(0, 0, 0, 0))
	print("PASS cleared ", kept, " pixels of dropped pieces")
	return image


## Cuts a strip of `count` figures into square cells, one per figure, laid out
## left to right. The sheet builder reads a strip as `width / height` square
## pieces, so a generated strip whose figures are narrow and tall has to be
## squared here or the builder cuts two figures into one cell.
##
## The cut runs down the gaps between figures rather than at even fractions of the
## width: a generator spaces its figures by feel, so a fixed boundary lands inside
## a limb and hands the next cell a fragment of the figure beside it.
func _square(image: Image, count: int) -> Image:
	var height := image.get_height()
	var width := image.get_width()
	var spans := _figure_spans(image, count)
	if spans.size() != count:
		spans = []
		var piece := width / count
		for index in count:
			spans.append(Rect2i(index * piece, 0, piece, height))
	# A pose wider than it is tall — a body lying on the road, a burst spreading
	# at the feet — does not fit a cell as tall as the strip, so the cell grows to
	# the widest pose and every pose stands on its own bottom edge inside it.
	var side := height
	for span in spans:
		side = maxi(side, span.size.x)
	var out := Image.create(count * side, side, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	for index in spans.size():
		var span: Rect2i = spans[index]
		var taken := image.get_region(span)
		# A figure narrower than the cell is centred in it, so every cell keeps
		# the same distance from the body to the edge.
		var offset := (side - span.size.x) / 2
		out.blit_rect(taken, Rect2i(0, 0, span.size.x, span.size.y),
			Vector2i(index * side + offset, side - span.size.y))
	return out


## The columns each figure occupies, cut at the empty columns between them. Empty
## means every pixel in the column is transparent, which is what the keying
## leaves between two figures.
func _figure_spans(image: Image, count: int) -> Array:
	var width := image.get_width()
	var height := image.get_height()
	var filled := []
	filled.resize(width)
	for x in width:
		var solid := false
		for y in height:
			if image.get_pixel(x, y).a > 0.04:
				solid = true
				break
		filled[x] = solid
	var spans := []
	var start := -1
	for x in width:
		if filled[x] and start < 0:
			start = x
		elif not filled[x] and start >= 0:
			spans.append(Rect2i(start, 0, x - start, height))
			start = -1
	if start >= 0:
		spans.append(Rect2i(start, 0, width - start, height))
	# A stray speck of colour would read as its own figure, so anything far
	# narrower than an even share of the strip is dropped.
	if spans.size() > count:
		var floor_width := width / (count * 4)
		var kept := []
		for span in spans:
			if span.size.x >= floor_width:
				kept.append(span)
		spans = kept
	return spans
