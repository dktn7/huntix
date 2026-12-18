extends SceneTree

# Phase 01: keys a generated JPEG pose, then puts it on the game canvas.
# Uniform scale and boot anchoring only. Writes to docs/phase-01/proposals/.
# Usage: --script tools/key_generated.gd -- <input.jpg> <output.png>

const OUT := "res://docs/phase-01/proposals/"
const CELL := Vector2i(320, 384)
const FOOT := 373
const TARGET_H := 360
# Colour distance to the backdrop. Below NEAR the pixel is background.
const NEAR := 0.16
const FAR := 0.34

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		print("usage: -- <input.jpg> <output.png>")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var img := Image.load_from_file(ProjectSettings.globalize_path(args[0]))
	if img == null:
		push_error("cannot open " + args[0])
		quit(1)
		return
	img.convert(Image.FORMAT_RGBA8)
	var key := _backdrop(img)
	print("backdrop ", key.to_html(false), "  border spread ", "%.3f" % _spread(img, key))
	_key(img, key)
	var box := _alpha_box(img)
	if box.size.x <= 0:
		push_error("keyed image is empty")
		quit(1)
		return
	var subject := img.get_region(box)
	var canvas := _anchor(subject)
	canvas.save_png(ProjectSettings.globalize_path(OUT + args[1]))
	print("wrote ", OUT + args[1], " from box ", box)
	quit(0)

func _backdrop(img: Image) -> Color:
	var w := img.get_width()
	var h := img.get_height()
	var samples := []
	for i in 40:
		var sx := mini(int(w * (i / 39.0)), w - 1)
		var sy := mini(int(h * (i / 39.0)), h - 1)
		samples.append(img.get_pixel(sx, 2))
		samples.append(img.get_pixel(sx, h - 3))
		samples.append(img.get_pixel(2, sy))
		samples.append(img.get_pixel(w - 3, sy))
	var r := 0.0
	var g := 0.0
	var b := 0.0
	for c in samples:
		r += c.r
		g += c.g
		b += c.b
	return Color(r / samples.size(), g / samples.size(), b / samples.size())

func _spread(img: Image, key: Color) -> float:
	var w := img.get_width()
	var h := img.get_height()
	var worst := 0.0
	for i in 40:
		var sx := mini(int(w * (i / 39.0)), w - 1)
		var sy := mini(int(h * (i / 39.0)), h - 1)
		for p in [Vector2i(sx, 2), Vector2i(sx, h - 3), Vector2i(2, sy), Vector2i(w - 3, sy)]:
			worst = maxf(worst, _dist(img.get_pixel(p.x, p.y), key))
	return worst

func _dist(c: Color, key: Color) -> float:
	var dr := c.r - key.r
	var dg := c.g - key.g
	var db := c.b - key.b
	return sqrt(dr * dr + dg * dg + db * db)

func _key(img: Image, key: Color) -> void:
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			var d := _dist(c, key)
			if d <= NEAR:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			if d >= FAR:
				continue
			# Soft edge: fade out and pull the magenta cast back toward the fill.
			var a := (d - NEAR) / (FAR - NEAR)
			var limit := maxf(c.g, c.b) + 0.05
			var fixed := Color(minf(c.r, limit), c.g, minf(c.b, maxf(c.g, limit)), a)
			img.set_pixel(x, y, fixed)

func _alpha_box(img: Image) -> Rect2i:
	var min_x := img.get_width()
	var min_y := img.get_height()
	var max_x := -1
	var max_y := -1
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.6:
				min_x = mini(min_x, x)
				min_y = mini(min_y, y)
				max_x = maxi(max_x, x)
				max_y = maxi(max_y, y)
	if max_x < 0:
		return Rect2i()
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)

func _anchor(subject: Image) -> Image:
	var scale := float(TARGET_H) / maxf(1.0, subject.get_height())
	var scaled := subject.duplicate()
	scaled.resize(maxi(1, int(round(subject.get_width() * scale))), TARGET_H, Image.INTERPOLATE_LANCZOS)
	var canvas := Image.create(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
	var x: int = int((CELL.x - scaled.get_width()) / 2.0)
	canvas.blit_rect(scaled, Rect2i(0, 0, scaled.get_width(), TARGET_H), Vector2i(x, FOOT - TARGET_H + 1))
	return canvas
