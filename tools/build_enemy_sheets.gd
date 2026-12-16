extends SceneTree

# Builds the enemy sprite sheets the Godot scenes use from the legacy
# TexturePacker atlases, and fixes what the generator got wrong on the way.
#
#   godot --headless --script tools/build_enemy_sheets.gd -- --kind=grunt
#
# Per frame it: puts the trimmed rect back on its source canvas, removes an
# opaque background panel by flood filling from the border, drops frames that
# are only a slice of the character, and lines every kept frame up on a shared
# baseline so a walk cycle does not bob.
#
# Writes art/enemies/<kind>-sheet.png and <kind>-sheet.json. The JSON lists the
# rows, the frames of each animation, the dropped indices and the pixel size
# the scene should use.

const ORDER := [
	"idle", "walk", "telegraph", "attack", "recover",
	"retreat", "strafe", "shove", "hurt", "dead",
]
## Background pixels within this distance of the panel colour are removed.
const BACKGROUND_TOLERANCE := 0.07
## Two corners closer than this share one panel colour.
const PANEL_SAME := 0.03
## A border darker than this can be a panel rather than the character.
const PANEL_MAX_LUMA := 0.20
## A frame narrower than this share of the kind's median frame is a slice.
const SLIVER_RATIO := 0.45
## A frame with less than this share of the median area is a fragment.
const FRAGMENT_AREA := 0.20
## Blank margin under the feet.
const BASELINE_MARGIN := 0
## Playback speed per animation, from the legacy AnimationDefinitions.
const FPS := {
	"idle": 6.0, "walk": 12.0, "telegraph": 8.0, "attack": 12.0, "recover": 8.0,
	"retreat": 12.0, "strafe": 10.0, "shove": 10.0, "hurt": 8.0, "dead": 12.0,
}
## Animations that hold their last frame instead of looping.
const ONCE := ["attack", "hurt", "dead"]

func _initialize() -> void:
	var kind := "grunt"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--kind="):
			kind = arg.trim_prefix("--kind=")
	build(kind)
	quit(0)


func build(kind: String) -> void:
	var json_path := "res://art/enemies/%s-atlas.json" % kind
	var tex_path := "res://art/enemies/%s-atlas.webp" % kind
	var text := FileAccess.get_file_as_string(json_path)
	if text.is_empty():
		print("MISSING ", json_path)
		return
	var data: Dictionary = JSON.parse_string(text)
	var frames: Dictionary = data["frames"]
	var src := Image.load_from_file(ProjectSettings.globalize_path(tex_path))
	if src == null:
		print("MISSING ", tex_path)
		return
	src.convert(Image.FORMAT_RGBA8)
	var anims := {}
	var cell := Vector2i(0, 0)
	for key in frames.keys():
		var frame: Dictionary = frames[key]
		var size: Dictionary = frame["sourceSize"]
		cell.x = maxi(cell.x, int(size["w"]))
		cell.y = maxi(cell.y, int(size["h"]))
		var base := String(key).get_basename()
		var cut := base.rfind("_")
		var anim := base.substr(0, cut)
		if not anims.has(anim):
			anims[anim] = {}
		anims[anim][int(base.substr(cut + 1))] = frame
	var rows := []
	for anim in ORDER:
		if anims.has(anim):
			rows.append(anim)
	for anim in anims.keys():
		if not ORDER.has(anim):
			rows.append(anim)

	# First pass: compose every frame on its canvas, clean it up, measure it.
	var cleared := 0
	var composed := {}
	var boxes := {}
	var widths := []
	var areas := []
	for anim in rows:
		composed[anim] = {}
		boxes[anim] = {}
		for index in anims[anim].keys():
			var frame: Dictionary = anims[anim][index]
			var image := _compose(src, frame, cell)
			if _clear_background(image, frame):
				cleared += 1
			var box := _box(image)
			composed[anim][index] = image
			boxes[anim][index] = box
			widths.append(box.size.x)
			areas.append(box.size.x * box.size.y)
	var median_width := _median(widths)
	# One ground line for the whole kind, taken from the idle pose. Per-frame
	# alignment would stand a telegraph frame on its own ground aura and lift the
	# body off the road.
	var ground_bottoms := []
	var ground_row: String = "idle" if boxes.has("idle") else String(rows[0])
	for index in boxes[ground_row].keys():
		var b: Rect2i = boxes[ground_row][index]
		ground_bottoms.append(b.position.y + b.size.y)
	var ground := _median(ground_bottoms)
	var median_area := _median(areas)
	# Second pass: drop the frames that are a slice or a fragment.
	var dropped := {}
	for anim in rows:
		dropped[anim] = []
		for index in boxes[anim].keys():
			var box: Rect2i = boxes[anim][index]
			var area := box.size.x * box.size.y
			if box.size.x < median_width * SLIVER_RATIO or area < median_area * FRAGMENT_AREA:
				dropped[anim].append(index)
				print("  drop %s_%d %dx%d (median %dx%.0f)" % [
					anim, index, box.size.x, box.size.y, median_width, sqrt(median_area)])
				composed[anim].erase(index)
	var columns := 0
	for anim in rows:
		columns = maxi(columns, composed[anim].size())
	var sheet := Image.create(columns * cell.x, rows.size() * cell.y, false, Image.FORMAT_RGBA8)
	var manifest := {"cell": [cell.x, cell.y], "columns": columns, "rows": [], "source": "%s-atlas.webp" % kind}
	for row in rows.size():
		var anim: String = rows[row]
		var indices: Array = composed[anim].keys()
		indices.sort()
		var details := []
		for column in indices.size():
			var image: Image = composed[anim][indices[column]]
			# The generator placed each frame on its own canvas at a slightly
			# different height, so every frame is stood on the same ground line.
			var box := _box(image)
			# Stand the frame on the shared ground line, but never push content
			# past the bottom of the cell: a frame that fills its canvas keeps
			# its own placement.
			var want := row * cell.y + cell.y - BASELINE_MARGIN - int(ground)
			var at := Vector2i(
				column * cell.x + (cell.x - box.size.x) / 2 - box.position.x,
				mini(want, row * cell.y + cell.y - (box.position.y + box.size.y)))
			_stamp(sheet, image, at)
			details.append({"index": indices[column], "w": box.size.x, "h": box.size.y,
				"x": at.x + box.position.x, "y": at.y + box.position.y})
		# A row is usable only when its frames share the ground line. The
		# generator drew some wind-up frames with a ground aura under a lifted
		# body, which reads as a floating enemy; those rows fall back in game.
		var clipped := false
		for detail in details:
			var local_bottom := int(detail["y"]) - row * cell.y + int(detail["h"])
			if local_bottom > cell.y:
				clipped = true
		manifest["rows"].append({
			"anim": anim, "row": row, "frames": indices.size(),
			"dropped": dropped[anim], "detail": details,
			"fps": FPS.get(anim, 8.0), "loop": not ONCE.has(anim),
			"usable": indices.size() > 0 and not clipped,
		})
		print("  row %d %-9s %d kept, %d dropped %s" % [
			row, anim, indices.size(), dropped[anim].size(), str(dropped[anim])])
	var out_png := "res://art/enemies/%s-sheet.png" % kind
	sheet.save_png(ProjectSettings.globalize_path(out_png))
	var file := FileAccess.open(ProjectSettings.globalize_path("res://art/enemies/%s-sheet.json" % kind), FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest, "  "))
	file.close()
	print("SAVED %s %dx%d cell %dx%d rows %d columns %d backgrounds cleared %d" % [
		out_png, sheet.get_width(), sheet.get_height(), cell.x, cell.y,
		rows.size(), columns, cleared])


## Puts a trimmed atlas frame back on its source canvas.
func _compose(src: Image, frame: Dictionary, cell: Vector2i) -> Image:
	var image := Image.create(cell.x, cell.y, false, Image.FORMAT_RGBA8)
	var rect: Dictionary = frame["frame"]
	var source: Dictionary = frame["spriteSourceSize"]
	var from := Rect2i(int(rect["x"]), int(rect["y"]), int(rect["w"]), int(rect["h"]))
	var at := Vector2i(int(source["x"]), int(source["y"]))
	image.blit_rect(src, from, at)
	return image


## Removes an opaque background panel: flood fills from the border where the
## colour is close to the corner colour. Returns true when it removed anything.
func _clear_background(image: Image, frame: Dictionary) -> bool:
	var width := image.get_width()
	var height := image.get_height()
	var corners := [
		Vector2i(1, 1), Vector2i(width - 2, 1),
		Vector2i(1, height - 2), Vector2i(width - 2, height - 2),
	]
	# The panel is a flat dark region that reaches the frame border. Look at the
	# border corners of the trimmed rect: when they agree on one dark colour the
	# frame carries a panel; when they disagree the character touches the border
	# and the frame is left alone.
	var source: Dictionary = frame["spriteSourceSize"]
	var rect: Dictionary = frame["frame"]
	var rect_left := int(source["x"])
	var rect_top := int(source["y"])
	var rect_right := rect_left + int(rect["w"]) - 1
	var rect_bottom := rect_top + int(rect["h"]) - 1
	var border := []
	for x in range(rect_left, rect_right + 1):
		border.append(Vector2i(x, rect_top))
		border.append(Vector2i(x, rect_bottom))
	for y in range(rect_top, rect_bottom + 1):
		border.append(Vector2i(rect_left, y))
		border.append(Vector2i(rect_right, y))
	# The panel is the most common dark colour on the frame border. A character
	# that reaches the border adds its own colours, so the panel has to be the
	# dominant one, not merely present.
	var buckets := {}
	var opaque_border := 0
	for point in border:
		var colour := image.get_pixelv(point)
		if colour.a <= 0.5:
			continue
		opaque_border += 1
		var key := Vector3i(
			int(colour.r * 24.0), int(colour.g * 24.0), int(colour.b * 24.0))
		buckets[key] = buckets.get(key, 0) + 1
	if opaque_border == 0:
		return false
	var best_key := Vector3i.ZERO
	var best_count := 0
	for key in buckets.keys():
		if buckets[key] > best_count:
			best_count = buckets[key]
			best_key = key
	if float(best_count) / float(opaque_border) < 0.35:
		return false
	var seed_colour := Color(
		(best_key.x + 0.5) / 24.0, (best_key.y + 0.5) / 24.0, (best_key.z + 0.5) / 24.0)
	var luma := (seed_colour.r + seed_colour.g + seed_colour.b) / 3.0
	if luma > PANEL_MAX_LUMA:
		return false
	var seen := PackedByteArray()
	seen.resize(width * height)
	var stack := []
	for x in width:
		stack.append(Vector2i(x, 0))
		stack.append(Vector2i(x, height - 1))
	for y in height:
		stack.append(Vector2i(0, y))
		stack.append(Vector2i(width - 1, y))
	# A generated frame can carry a background panel inside the trimmed rect,
	# so seed from the rect border as well.
	for x in range(rect_left, rect_right + 1):
		stack.append(Vector2i(x, rect_top))
		stack.append(Vector2i(x, rect_bottom))
	for y in range(rect_top, rect_bottom + 1):
		stack.append(Vector2i(rect_left, y))
		stack.append(Vector2i(rect_right, y))
	var changed := 0
	while not stack.is_empty():
		var point: Vector2i = stack.pop_back()
		if point.x < 0 or point.y < 0 or point.x >= width or point.y >= height:
			continue
		var key := point.y * width + point.x
		if seen[key] == 1:
			continue
		seen[key] = 1
		var colour := image.get_pixelv(point)
		if colour.a <= 0.5:
			continue
		if _near(colour, seed_colour):
			image.set_pixelv(point, Color(0, 0, 0, 0))
			changed += 1
			stack.append(Vector2i(point.x + 1, point.y))
			stack.append(Vector2i(point.x - 1, point.y))
			stack.append(Vector2i(point.x, point.y + 1))
			stack.append(Vector2i(point.x, point.y - 1))
	return changed > 0


func _median(values: Array) -> float:
	if values.is_empty():
		return 0.0
	var sorted := values.duplicate()
	sorted.sort()
	return float(sorted[sorted.size() / 2])


func _near(a: Color, b: Color) -> bool:
	return Vector3(a.r - b.r, a.g - b.g, a.b - b.b).length() <= BACKGROUND_TOLERANCE


## Bounding box of the visible pixels, ignoring specks: a row or column needs at
## least two opaque pixels to count, so one stray pixel cannot throw the
## baseline off and leave the character floating.
func _box(image: Image) -> Rect2i:
	var width := image.get_width()
	var height := image.get_height()
	var rows := PackedInt32Array()
	rows.resize(height)
	var columns := PackedInt32Array()
	columns.resize(width)
	for y in height:
		for x in width:
			if image.get_pixel(x, y).a <= 0.04:
				continue
			rows[y] += 1
			columns[x] += 1
	var min_y := -1
	var max_y := -1
	var min_x := -1
	var max_x := -1
	for y in height:
		if rows[y] < 2:
			continue
		if min_y < 0:
			min_y = y
		max_y = y
	for x in width:
		if columns[x] < 2:
			continue
		if min_x < 0:
			min_x = x
		max_x = x
	if min_x < 0 or min_y < 0:
		return Rect2i(0, 0, 0, 0)
	return Rect2i(min_x, min_y, max_x - min_x + 1, max_y - min_y + 1)


## Copies the visible pixels of `image` onto `sheet` at `at`.
func _stamp(sheet: Image, image: Image, at: Vector2i) -> void:
	for y in image.get_height():
		for x in image.get_width():
			var colour := image.get_pixel(x, y)
			if colour.a <= 0.04:
				continue
			var target := Vector2i(at.x + x, at.y + y)
			if target.x < 0 or target.y < 0 or target.x >= sheet.get_width() or target.y >= sheet.get_height():
				continue
			sheet.set_pixelv(target, colour)
