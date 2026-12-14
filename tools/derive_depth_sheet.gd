extends SceneTree

# Builds the front and back walk cycles for Dabik from his own sheet.
# No new character design: every pixel comes from frames 25 and 26.
# Row 0 is the back cycle, row 1 is the front cycle.
# Columns 0-5 are the walk phases, column 6 is the air tuck, column 7 is the landing crouch.

const SRC := "res://art/dabik.png"
const OUT := "res://art/dabik-depth.png"
const CELL := Vector2i(320, 384)
const HIP := 232
const WALK := 6
const LIFT := 0.14
const SHEAR := 0.045
const BOB := 2

func _initialize() -> void:
	var sheet := Image.load_from_file(ProjectSettings.globalize_path(SRC))
	if sheet == null:
		push_error("Cannot open " + SRC)
		quit(1)
		return
	# Frame 26 is the original back pose, frame 25 is the original front pose.
	var sources := [
		sheet.get_region(Rect2i(CELL.x * 2, CELL.y * 4, CELL.x, CELL.y)),
		sheet.get_region(Rect2i(CELL.x * 1, CELL.y * 4, CELL.x, CELL.y)),
	]
	var out := Image.create(CELL.x * (WALK + 2), CELL.y * 2, false, Image.FORMAT_RGBA8)
	for row in 2:
		var source: Image = sources[row]
		for phase in WALK:
			var swing := sin(TAU * phase / WALK)
			var frame := _frame(source, maxf(0.0, swing), maxf(0.0, -swing), swing, -int(round(BOB * absf(swing))))
			_place(out, frame, Vector2i(CELL.x * phase, CELL.y * row))
		# Air: both knees come up and the body rises.
		_place(out, _frame(source, 1.0, 1.0, 0.0, -18), Vector2i(CELL.x * WALK, CELL.y * row))
		# Landing: both knees bend and the body drops.
		_place(out, _frame(source, 0.34, 0.34, 0.0, 10), Vector2i(CELL.x * (WALK + 1), CELL.y * row))
	out.save_png(ProjectSettings.globalize_path(OUT))
	print("wrote ", OUT, " ", out.get_size(), " cells ", WALK + 2, "x2")
	quit(0)

func _place(dst: Image, src: Image, at: Vector2i) -> void:
	dst.blit_rect(src, Rect2i(Vector2i.ZERO, CELL), at)

func _frame(src: Image, lift_left: float, lift_right: float, swing: float, offset_y: int) -> Image:
	var img := Image.create(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
	# Torso and head stay rigid so the hip line never creases.
	for y in HIP:
		for x in CELL.x:
			img.set_pixel(x, y, src.get_pixel(x, y))
	# Each leg compresses about the hip, so a shorter leg lifts the boot off the ground.
	_leg(img, src, 0, 160, lift_left, -swing)
	_leg(img, src, 160, CELL.x, lift_right, swing)
	return _shift(img, 0, offset_y)

func _leg(dst: Image, src: Image, x0: int, x1: int, lift: float, swing: float) -> void:
	var ratio := 1.0 - lift * LIFT
	for x in range(x0, x1):
		for y in range(HIP, CELL.y):
			var sy := HIP + int(round((y - HIP) / ratio))
			if sy >= CELL.y:
				dst.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			# The lower the row, the further the boot swings, so the hip stays attached.
			var shift := int(round(swing * SHEAR * (y - HIP)))
			var sx := x - shift
			if sx < 0 or sx >= CELL.x or sx < x0 or sx >= x1:
				dst.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			dst.set_pixel(x, y, src.get_pixel(sx, sy))

func _shift(src: Image, dx: int, dy: int) -> Image:
	var out := Image.create(CELL.x, CELL.y, false, Image.FORMAT_RGBA8)
	for y in CELL.y:
		var sy := y - dy
		if sy < 0 or sy >= CELL.y:
			continue
		for x in CELL.x:
			var sx := x - dx
			if sx < 0 or sx >= CELL.x:
				continue
			out.set_pixel(x, y, src.get_pixel(sx, sy))
	return out
