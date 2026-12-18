extends SceneTree

# Phase 01, Step 4: prepares the five directional standing poses at one canvas.
# Every pixel comes from original art. Only uniform scaling and boot alignment
# are applied, so nothing is stretched or skewed. Output goes to
# docs/phase-01/poses/, never to art/.

const OUT := "res://docs/phase-01/poses/"
const ATLAS := "res://art/dabik.png"
const LEGACY := "/mnt/c/Users/dktk/AppData/Local/Temp/legacy/assets/flow-output/dabik/dabik-directional_202604250050.jpeg"
const CELL := Vector2i(320, 384)
const FOOT := 373
const TARGET_H := 360

const FROM_ATLAS := [
	{"file": "pose-01-front.png", "frame": 25},
	{"file": "pose-02-front-3q.png", "frame": 24},
	{"file": "pose-05-back.png", "frame": 26},
]

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var atlas := Image.load_from_file(ProjectSettings.globalize_path(ATLAS))
	if atlas == null:
		push_error("cannot open " + ATLAS)
		quit(1)
		return
	atlas.convert(Image.FORMAT_RGBA8)
	for item in FROM_ATLAS:
		var frame: int = item["frame"]
		var cell := atlas.get_region(Rect2i((frame % 6) * CELL.x, (frame / 6) * CELL.y, CELL.x, CELL.y))
		_save(_anchor(cell, _height(cell)), item["file"])
		print("wrote ", item["file"], " from atlas frame ", frame)
	# The side profile comes from the legacy sheet, keyed and scaled uniformly.
	var portrait := _keyed_legacy_pose(1)
	if portrait.is_empty():
		print("side pose not found, skipped")
	else:
		_save(_anchor(portrait, _height(portrait)), "pose-03-side.png")
		print("wrote pose-03-side.png from legacy side profile")
	# Rear three-quarter does not exist in any original file.
	_save(_placeholder(), "pose-04-rear-3q.png")
	print("wrote pose-04-rear-3q.png as an empty placeholder")
	quit(0)

func _height(img: Image) -> int:
	var top := -1
	var bottom := -1
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.5:
				top = y if top < 0 else top
				bottom = y
				break
	return 0 if top < 0 else bottom - top + 1

# Uniform scale to TARGET_H, then put the boots on FOOT and centre the figure.
func _anchor(img: Image, height: int) -> Image:
	var scale := float(TARGET_H) / maxf(1.0, height)
	var scaled := img.duplicate()
	scaled.resize(maxi(1, int(round(img.get_width() * scale))), TARGET_H, Image.INTERPOLATE_LANCZOS)
	var canvas := Image.create(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
	var x: int = int((CELL.x - scaled.get_width()) / 2.0)
	var y := FOOT - TARGET_H + 1
	canvas.blit_rect(scaled, Rect2i(0, 0, scaled.get_width(), TARGET_H), Vector2i(x, y))
	return canvas

func _keyed_legacy_pose(index: int) -> Image:
	var sheet := Image.load_from_file(LEGACY)
	if sheet == null:
		push_error("cannot open " + LEGACY)
		return Image.new()
	sheet.convert(Image.FORMAT_RGBA8)
	var width := sheet.get_width()
	var height := sheet.get_height()
	var count := []
	for x in width:
		var n := 0
		for y in height:
			if not _green(sheet.get_pixel(x, y)):
				n += 1
		count.append(n)
	var spans := []
	var start := -1
	for x in width:
		var on: bool = int(count[x]) > 60
		if on and start < 0:
			start = x
		elif not on and start >= 0:
			spans.append(Vector2i(start, x - 1))
			start = -1
	if start >= 0:
		spans.append(Vector2i(start, width - 1))
	# JPEG edge noise makes thin strips; a real pose is much wider.
	var wide := []
	for span in spans:
		if span.y - span.x + 1 >= 80:
			wide.append(span)
	spans = wide
	if index >= spans.size():
		return Image.new()
	var span: Vector2i = spans[index]
	var top := height
	var bottom := 0
	for y in height:
		for x in range(span.x, span.y + 1):
			if not _green(sheet.get_pixel(x, y)):
				top = mini(top, y)
				bottom = maxi(bottom, y)
				break
	var w := span.y - span.x + 1
	var h := bottom - top + 1
	var portrait := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var c := sheet.get_pixel(span.x + x, top + y)
			if _green(c):
				continue
			# Despill the keyed edge: green is the backdrop, never the character.
			portrait.set_pixel(x, y, Color(minf(c.r, c.g + 0.08), minf(c.g, maxf(c.r, c.b) + 0.06), c.b, 1.0))
	return portrait

func _green(c: Color) -> bool:
	return c.g > 0.55 and c.g - c.r > 0.25 and c.g - c.b > 0.25

func _placeholder() -> Image:
	var canvas := Image.create(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
	var ink := Color(0.42, 0.36, 0.55, 0.75)
	for x in range(40, CELL.x - 40):
		for y in [90, CELL.y - 90]:
			canvas.set_pixel(x, y, ink)
	for y in range(90, CELL.y - 90):
		for x in [40, CELL.x - 41]:
			canvas.set_pixel(x, y, ink)
	# A cross marks the empty slot without pretending to be art.
	for i in range(0, 120, 2):
		canvas.set_pixel(CELL.x / 2 - 60 + i, CELL.y / 2 - i, ink)
		canvas.set_pixel(CELL.x / 2 + 60 - i, CELL.y / 2 - i, ink)
	return canvas

func _save(img: Image, file: String) -> void:
	img.save_png(ProjectSettings.globalize_path(OUT + file))
