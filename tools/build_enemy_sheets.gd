extends SceneTree

# Builds the enemy sprite sheets the Godot scenes use from the legacy
# TexturePacker atlases, and fixes what the generator got wrong on the way.
#
#   godot --headless --script tools/build_enemy_sheets.gd -- --kind=grunt
#
# A kind listed in STRIP_ONLY has no legacy atlas: every row is a redrawn strip,
# which is how the City Breach boss is built.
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
## Filename suffixes of a redrawn row, in order: the first strip has no suffix.
const STRIP_PARTS := ["", "-b", "-c"]
## Kinds drawn entirely as strips, with no legacy atlas to fall back on. The
## value is the cell size their strips are cut to, in pixels.
const STRIP_ONLY := {"vrael": 320, "husk": 224, "zarth": 384, "kibad": 384, "thyxis": 384}
## Rows a kind may carry beyond ORDER, in the order they are laid out.
const EXTRA_ROWS := ["run", "charge_windup", "charge_active", "pool_spawn"]
## Rows that have been drawn again as their own strip, art/enemies/<kind>-<anim>.png:
## four square cells in a row, a repaint of the legacy pose at the same scale. A
## strip wins over the atlas row it replaces.
## Rows the source atlas cannot support: two half-bodies instead of a pose, two
## poses in a row that no trim separates, a burst drawn over the character, or a
## frame number burnt into the art. They are flagged unusable and the game falls
## back to a neighbouring row until they are regenerated.
const ROWS_OFF := {
	"grunt": ["idle", "recover"],
	"ranged": ["idle", "telegraph", "recover"],
	"bruiser": ["attack", "recover", "shove", "hurt"],
}
## Brightness every kind is graded to, so no enemy reads as a black mass against
## a lit street. Measured on Dabik's own sheet, which sits at 0.18.
const TARGET_LUMA := 0.21
## A kind drawn deliberately dark needs more lift than the rest to hold its shape
## against the road: the husk is charred plate, and at the shared target it read
## as a silhouette at the far end of the arena.
const KIND_LUMA := {"husk": 0.30}
## How far each kind is pulled toward grey, to sit nearer Dabik's near-neutral
## palette than the warm brown or the blue the generator used.
const DESATURATE := 0.5
## Split tone across the luminance: violet in the shade, warm in the light, the
## same two colours Dabik's rim throws.
const SHADE_TINT := Color(0.94, 0.97, 1.08, 1.0)
const LIGHT_TINT := Color(1.07, 1.0, 0.93, 1.0)
## Cel pass: an ink line around the silhouette, flat colour bands inside it, so
## the enemies read in Dabik's painted-cel style instead of as soft renders.
const INK_SHADE := 0.38
## Colour levels per channel after posterising.
const INK_LEVELS := 10
## How far a frame may be slid sideways to put its feet on the middle of the
## cell, as a share of the cell. Beyond this the cut edge costs more than the
## drift it fixes.
const FOOT_SHIFT := 0.12
## Scales outside this range are left alone: a frame that far from the kind's
## drawn size is a different drawing, not the same one at another size.
const SCALE_MIN := 0.7
const SCALE_MAX := 1.6
## Blank margin under the feet.
const BASELINE_MARGIN := 0
## Quarter turn anti-clockwise, to undo the packing TexturePacker applied.
const TURN_BACK := COUNTERCLOCKWISE
## Playback speed per animation, in frames per second. These are ours: the legacy
## rows were six frames long, the redrawn ones are four, so the legacy rates would
## run a cycle half again as fast.
const FPS := {
	"idle": 4.0, "walk": 8.0, "telegraph": 8.0, "attack": 10.0, "recover": 8.0,
	"retreat": 9.0, "strafe": 9.0, "shove": 9.0, "hurt": 10.0, "dead": 8.0,
	"run": 9.0, "charge_windup": 8.0, "charge_active": 12.0, "pool_spawn": 9.0,
}
## Animations that hold their last frame instead of looping.
const ONCE := ["attack", "hurt", "dead", "charge_windup", "pool_spawn"]

func _initialize() -> void:
	var kind := "grunt"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--kind="):
			kind = arg.trim_prefix("--kind=")
	build(kind)
	quit(0)


func build(kind: String) -> void:
	var strip_only := STRIP_ONLY.has(kind)
	var anims := {}
	var cell := Vector2i(0, 0)
	var src: Image = null
	if strip_only:
		cell = Vector2i(int(STRIP_ONLY[kind]), int(STRIP_ONLY[kind]))
	else:
		var json_path := "res://art/enemies/%s-atlas.json" % kind
		var tex_path := "res://art/enemies/%s-atlas.webp" % kind
		var text := FileAccess.get_file_as_string(json_path)
		if text.is_empty():
			print("MISSING ", json_path)
			return
		var data: Dictionary = JSON.parse_string(text)
		var frames: Dictionary = data["frames"]
		src = Image.load_from_file(ProjectSettings.globalize_path(tex_path))
		if src == null:
			print("MISSING ", tex_path)
			return
		src.convert(Image.FORMAT_RGBA8)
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
	# A strip-only kind has no atlas to name its rows, so a row exists when its
	# strip does. Reading every candidate once here keeps that check off the
	# compose pass.
	var candidates: Array = ORDER.duplicate()
	candidates.append_array(EXTRA_ROWS)
	for anim in anims.keys():
		if not candidates.has(anim):
			candidates.append(anim)
	var rows := []
	var strips := {}
	for anim in candidates:
		strips[anim] = _strip(kind, anim, cell)
		if not strips[anim].is_empty() or anims.has(anim):
			rows.append(anim)

	# First pass: compose every frame on its canvas, clean it up, keep one pose.
	var cleared := 0
	var composed := {}
	var patched := {}
	for anim in rows:
		composed[anim] = {}
		if not strips[anim].is_empty():
			patched[anim] = true
			for index in strips[anim].size():
				composed[anim][index] = strips[anim][index]
			continue
		for index in anims[anim].keys():
			var frame: Dictionary = anims[anim][index]
			var image := _compose(src, frame, cell)
			if _clear_background(image, frame):
				cleared += 1
			composed[anim][index] = _one_pose(image, "%s_%d" % [anim, index])
	var boxes := {}
	for anim in rows:
		boxes[anim] = {}
		for index in composed[anim].keys():
			boxes[anim][index] = _box(composed[anim][index])
	# Every frame stands on the bottom of its cell. The scenes put the cell's
	# bottom edge on the road (the body node sits half a cell up), so a shared
	# pixel row above the canvas bottom is what makes the feet touch the deck. The
	# old median of the idle row's content bottoms held the legacy art in place but
	# left the redrawn strips, which are drawn with a margin, hovering half a metre
	# above the road.
	# Grade the whole kind together: a generator that draws one enemy in warm
	# brown and another almost black leaves them looking like another game's art
	# next to Dabik's near-neutral violet.
	var luma_sum := 0.0
	var luma_count := 0
	for anim in rows:
		for index in composed[anim].keys():
			var image: Image = composed[anim][index]
			for y in range(0, image.get_height(), 3):
				for x in range(0, image.get_width(), 3):
					var colour := image.get_pixel(x, y)
					if colour.a < 0.6:
						continue
					luma_sum += (colour.r + colour.g + colour.b) / 3.0
					luma_count += 1
	var mean_luma := luma_sum / maxf(1.0, float(luma_count))
	# A curve under 1 lifts the darks, over 1 darkens: a kind that already comes
	# out brighter than the target has to be pulled down, not lifted further.
	var target := float(KIND_LUMA.get(kind, TARGET_LUMA))
	var curve := clampf(log(target) / log(maxf(0.01, mean_luma)), 0.55, 1.5)
	print("  grade mean luma %.3f, curve %.2f" % [mean_luma, curve])
	for anim in rows:
		for index in composed[anim].keys():
			composed[anim][index] = _grade(composed[anim][index], curve)
	# Frames in these atlases are drawn at different sizes: one row fills the
	# canvas, another is drawn at a third of it. The longest side of a drawing is
	# the honest measure of its scale, because a crouch widens the box without
	# shrinking the drawing itself. Every frame is matched to the kind's median so
	# a small drawing cannot make the enemy pop in size between its states.
	for anim in rows:
		boxes[anim] = {}
		for index in composed[anim].keys():
			boxes[anim][index] = _box(composed[anim][index])
	var longest := []
	for anim in rows:
		for index in boxes[anim].keys():
			var box: Rect2i = boxes[anim][index]
			longest.append(maxi(box.size.x, box.size.y))
	var scale_ref := _median(longest)
	for anim in rows:
		for index in boxes[anim].keys():
			var box: Rect2i = boxes[anim][index]
			var extent := float(maxi(box.size.x, box.size.y))
			if extent <= 0.0 or scale_ref <= 0.0:
				continue
			var factor := clampf(scale_ref / extent, SCALE_MIN, SCALE_MAX)
			if absf(factor - 1.0) <= 0.05:
				continue
			# Never grow a pose past the cell it has to live in.
			factor = minf(factor, minf(float(cell.x) / box.size.x, float(cell.y) / box.size.y))
			composed[anim][index] = _grow(composed[anim][index], box, factor)
			boxes[anim][index] = _box(composed[anim][index])
			print("  scale %s_%d %dx%d x%.2f" % [anim, index, box.size.x, box.size.y, factor])
	# A drawing wider or taller than its cell cannot be placed whole, so it is
	# shrunk until it fits. Without this the cell clip trims its outer columns and
	# a limb disappears for one frame.
	for anim in rows:
		for index in composed[anim].keys():
			var box: Rect2i = boxes[anim][index]
			if box.size.x <= cell.x and box.size.y <= cell.y:
				continue
			var fit := minf(float(cell.x) / maxf(1.0, float(box.size.x)),
				float(cell.y) / maxf(1.0, float(box.size.y)))
			composed[anim][index] = _grow(composed[anim][index], box, fit)
			boxes[anim][index] = _box(composed[anim][index])
			print("  fit %s_%d %dx%d x%.2f" % [anim, index, box.size.x, box.size.y, fit])
	# Ink the frames after the grade, so the outline is drawn on the final colour.
	for anim in rows:
		for index in composed[anim].keys():
			composed[anim][index] = _ink(composed[anim][index])
	var ground := float(cell.y - BASELINE_MARGIN)
	var widths := []
	var areas := []
	for anim in rows:
		for index in boxes[anim].keys():
			widths.append(boxes[anim][index].size.x)
			areas.append(boxes[anim][index].size.x * boxes[anim][index].size.y)
	var median_width := _median(widths)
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
	var manifest := {"cell": [cell.x, cell.y], "columns": columns, "rows": [],
		"source": "" if strip_only else "%s-atlas.webp" % kind}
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
			# Stand the frame's own feet on the shared ground line. The offset
			# has to account for where this frame's content sits in its canvas:
			# a flat offset per row left a frame whose drawing ends higher up
			# floating above the road, which bobbed every walk cycle.
			var floor_y := row * cell.y + int(ground) - BASELINE_MARGIN
			# Anchor every frame by the middle of its feet. The collision capsule
			# sits on the node origin, so the feet have to as well, or the body
			# drifts sideways away from its own hitbox frame by frame. A bounding
			# box centre is wrong here: a raised fist or a long bow pulls it off.
			var drift: int = cell.x / 2 - _foot_centre(image, box)
			# Never slide a drawing out of its own cell: a centred frame that loses
			# a strip of itself to the clip is worse than an off-centre one. A
			# drawing that already fills the cell keeps the loose cap instead.
			var room_left := box.position.x
			var room_right := cell.x - (box.position.x + box.size.x)
			if room_left >= 0 and room_right >= 0:
				drift = clampi(drift, -room_left, room_right)
			else:
				drift = clampi(drift, -int(cell.x * FOOT_SHIFT), int(cell.x * FOOT_SHIFT))
			var at := Vector2i(
				column * cell.x + drift,
				clampi(floor_y - (box.position.y + box.size.y),
					row * cell.y - box.position.y,
					row * cell.y + cell.y - (box.position.y + box.size.y)))
			_stamp(sheet, image, at,
				Rect2i(column * cell.x, row * cell.y, cell.x, cell.y))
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
			"usable": indices.size() > 0 and not clipped and (
				patched.has(anim) or not ROWS_OFF.get(kind, []).has(anim)),
		})
		print("  row %d %-9s %d kept, %d dropped %s%s" % [
			row, anim, indices.size(), dropped[anim].size(), str(dropped[anim]),
			" (drawn again)" if patched.has(anim) else ""])
	var out_png := "res://art/enemies/%s-sheet.png" % kind
	sheet.save_png(ProjectSettings.globalize_path(out_png))
	var file := FileAccess.open(ProjectSettings.globalize_path("res://art/enemies/%s-sheet.json" % kind), FileAccess.WRITE)
	file.store_string(JSON.stringify(manifest, "  "))
	file.close()
	print("SAVED %s %dx%d cell %dx%d rows %d columns %d backgrounds cleared %d" % [
		out_png, sheet.get_width(), sheet.get_height(), cell.x, cell.y,
		rows.size(), columns, cleared])


## Puts a trimmed atlas frame back on its source canvas. TexturePacker packs some
## frames on their side: the rect then names the unrotated sprite, the pixels on
## disk are that sprite turned a quarter clockwise, and the packed region is the
## other way round. Those frames are cropped the other way and turned back.
func _compose(src: Image, frame: Dictionary, cell: Vector2i) -> Image:
	var image := Image.create(cell.x, cell.y, false, Image.FORMAT_RGBA8)
	var rect: Dictionary = frame["frame"]
	var source: Dictionary = frame["spriteSourceSize"]
	var wide := int(rect["w"])
	var tall := int(rect["h"])
	var rotated := bool(frame.get("rotated", false))
	var from := Rect2i(int(rect["x"]), int(rect["y"]),
		tall if rotated else wide, wide if rotated else tall)
	from = from.intersection(Rect2i(0, 0, src.get_width(), src.get_height()))
	var piece := src.get_region(from)
	if rotated:
		piece.rotate_90(TURN_BACK)
	var at := Vector2i(int(source["x"]), int(source["y"]))
	image.blit_rect(piece, Rect2i(Vector2i.ZERO, piece.get_size()), at)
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


## Keeps one body when a generated cell holds two poses stacked one above the
## other. The lower pose is kept, because it is the one that stands on the
## frame's ground line; the upper one reads in game as a ghost enemy floating
## over the first. A band has to carry a real share of the frame to count as a
## pose, so a dropped weapon or a puff of dust is left in place.
func _one_pose(image: Image, label: String) -> Image:
	var width := image.get_width()
	var height := image.get_height()
	var counts := PackedInt32Array()
	counts.resize(height)
	for y in height:
		var count := 0
		for x in width:
			if image.get_pixel(x, y).a > 0.04:
				count += 1
		counts[y] = count
	# A gap between two poses is any run of rows where the frame nearly empties
	# out. Counting only fully empty rows misses a gap that a stray pixel of a
	# fire trail bridges, which is how the grunt's wind-up kept both bodies.
	var thin := int(_median(counts) * 0.2)
	var bands := []
	var start := -1
	for y in height:
		if counts[y] > thin:
			if start < 0:
				start = y
		elif start >= 0:
			bands.append(Vector2i(start, y - 1))
			start = -1
	if start >= 0:
		bands.append(Vector2i(start, height - 1))
	if bands.size() < 2:
		return image
	var total := 0
	for y in height:
		total += counts[y]
	var poses := []
	for band in bands:
		var count := 0
		for y in range(band.x, band.y + 1):
			count += counts[y]
		if band.y - band.x + 1 >= int(height * 0.15) and count * 6 >= total:
			poses.append(band)
	if poses.size() < 2:
		return image
	var keep: Vector2i = poses[poses.size() - 1]
	print("  trim %s to one pose, %d stacked, y %d..%d kept" % [
		label, poses.size(), keep.x, keep.y])
	var kept := Image.create(width, height, false, Image.FORMAT_RGBA8)
	for y in range(keep.x, keep.y + 1):
		for x in width:
			var colour := image.get_pixel(x, y)
			if colour.a <= 0.04:
				continue
			kept.set_pixel(x, y, colour)
	return kept


## Lifts the darks toward the target brightness, pulls the frame toward grey and
## splits the tone violet in the shade and warm in the light, so every enemy
## shares one grade with Dabik. A power curve lifts the darks without blowing the
## highlights, which a straight multiply did to the archer's crystal.
func _grade(image: Image, curve: float) -> Image:
	var out := image.duplicate() as Image
	var width := out.get_width()
	var height := out.get_height()
	for y in height:
		for x in width:
			var colour := out.get_pixel(x, y)
			if colour.a <= 0.04:
				continue
			var luma := (colour.r + colour.g + colour.b) / 3.0
			colour.r = lerpf(colour.r, luma, DESATURATE)
			colour.g = lerpf(colour.g, luma, DESATURATE)
			colour.b = lerpf(colour.b, luma, DESATURATE)
			colour.r = pow(clampf(colour.r, 0.0, 1.0), curve)
			colour.g = pow(clampf(colour.g, 0.0, 1.0), curve)
			colour.b = pow(clampf(colour.b, 0.0, 1.0), curve)
			var light := clampf(luma * 1.6, 0.0, 1.0)
			var tint := Color(
				lerpf(SHADE_TINT.r, LIGHT_TINT.r, light),
				lerpf(SHADE_TINT.g, LIGHT_TINT.g, light),
				lerpf(SHADE_TINT.b, LIGHT_TINT.b, light))
			colour = Color(
				clampf(colour.r * tint.r, 0.0, 1.0),
				clampf(colour.g * tint.g, 0.0, 1.0),
				clampf(colour.b * tint.b, 0.0, 1.0), colour.a)
			out.set_pixel(x, y, colour)
	return out


## Slices a redrawn row strip into cell-sized frames, or returns an empty array
## when that row was not drawn again. The strip is a row of square cells, so the
## frame count is its width over its height.
## A row may be drawn in more than one strip: `-a.png` is the first four frames,
## `-b.png` continues the cycle, and so on, which is how a walk gets eight frames
## at a readable resolution instead of squeezing them into one long strip.
func _strip(kind: String, anim: String, cell: Vector2i) -> Array:
	var frames := []
	for part in STRIP_PARTS:
		var path := "res://art/enemies/%s-%s%s.png" % [kind, anim, part]
		if not FileAccess.file_exists(path):
			continue
		var strip := Image.load_from_file(ProjectSettings.globalize_path(path))
		if strip == null:
			continue
		strip.convert(Image.FORMAT_RGBA8)
		var side := strip.get_height()
		var count := maxi(1, strip.get_width() / side)
		for index in count:
			var piece := strip.get_region(Rect2i(index * side, 0, side, side))
			piece = _clear_screen(piece)
			piece.resize(cell.x, cell.y, Image.INTERPOLATE_BILINEAR)
			frames.append(piece)
	return frames


## Rubs out a green screen behind a redrawn frame. Strips are drawn on a flat
## backdrop the character never wears; a stone body is grey, brown and red, so
## keying on green separates the two cleanly where keying on "not the panel
## colour" could not. Only the screen connected to the border goes, which keeps a
## green-lit fissure inside the silhouette.
static func _clear_screen(image: Image) -> Image:
	var out := image.duplicate() as Image
	out.convert(Image.FORMAT_RGBA8)
	var width := out.get_width()
	var height := out.get_height()
	if width < 3 or height < 3:
		return out
	var screen := _is_screen(out.get_pixel(1, 1))
	if not screen:
		return out
	var stack: Array[Vector2i] = []
	for x in width:
		stack.append(Vector2i(x, 1))
		stack.append(Vector2i(x, height - 2))
	for y in height:
		stack.append(Vector2i(1, y))
		stack.append(Vector2i(width - 2, y))
	while not stack.is_empty():
		var at: Vector2i = stack.pop_back()
		if at.x < 0 or at.y < 0 or at.x >= width or at.y >= height:
			continue
		if out.get_pixelv(at).a <= 0.04:
			continue
		if not _is_screen(out.get_pixelv(at)):
			continue
		out.set_pixelv(at, Color(0.0, 0.0, 0.0, 0.0))
		stack.append(at + Vector2i(1, 0))
		stack.append(at + Vector2i(-1, 0))
		stack.append(at + Vector2i(0, 1))
		stack.append(at + Vector2i(0, -1))
	return out


## True for the greens a generated strip uses as its screen: green well clear of
## both other channels.
static func _is_screen(colour: Color) -> bool:
	return colour.g > 0.30 and colour.g - maxf(colour.r, colour.b) > 0.14


## Scales the content of `box` up about its bottom centre, so the grown pose
## still stands on the ground line it was drawn on.
func _grow(image: Image, box: Rect2i, factor: float) -> Image:
	var content := image.get_region(box)
	content.resize(maxi(1, int(box.size.x * factor)), maxi(1, int(box.size.y * factor)),
		Image.INTERPOLATE_BILINEAR)
	var out := Image.create(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8)
	# Keep the grown pose inside the cell as well: the ground line needs the feet
	# where they were, and a pose that runs off the side is worse than a small one.
	var at := Vector2i(
		clampi(box.position.x - (content.get_width() - box.size.x) / 2,
			0, image.get_width() - content.get_width()),
		clampi(box.position.y - (content.get_height() - box.size.y),
			0, image.get_height() - content.get_height()))
	out.blit_rect(content, Rect2i(Vector2i.ZERO, content.get_size()), at)
	return out


## Draws an ink line where a frame's silhouette meets its transparent margin and
## flattens the colours into bands, which is the look Dabik's sheet carries: an
## outline, a light plane and a shade plane, rather than a soft render.
func _ink(image: Image) -> Image:
	var out := image.duplicate() as Image
	var width := out.get_width()
	var height := out.get_height()
	var edge := []
	for y in height:
		for x in width:
			if out.get_pixel(x, y).a <= 0.5:
				continue
			var open := false
			for step in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var next: Vector2i = Vector2i(x, y) + step
				if next.x < 0 or next.y < 0 or next.x >= width or next.y >= height:
					open = true
					break
				if out.get_pixelv(next).a <= 0.5:
					open = true
					break
			if open:
				edge.append(Vector2i(x, y))
	# Where the outline lands, use the shade colour rather than black: the ink on
	# Dabik's sheet is a dark violet, not a void.
	for point in edge:
		var colour := out.get_pixelv(point)
		var shade := (colour.r + colour.g + colour.b) / 3.0 * INK_SHADE
		out.set_pixelv(point, Color(shade * 0.92, shade * 0.9, shade * 1.12, colour.a))
	for y in height:
		for x in width:
			var colour := out.get_pixel(x, y)
			if colour.a <= 0.04:
				continue
			out.set_pixel(x, y, Color(
				roundf(colour.r * INK_LEVELS) / INK_LEVELS,
				roundf(colour.g * INK_LEVELS) / INK_LEVELS,
				roundf(colour.b * INK_LEVELS) / INK_LEVELS, colour.a))
	return out


## Horizontal middle of the feet: the mean x of the opaque pixels in the lowest
## twelfth of the frame's content.
func _foot_centre(image: Image, box: Rect2i) -> int:
	if box.size.x <= 0 or box.size.y <= 0:
		return image.get_width() / 2
	var bottom := box.position.y + box.size.y
	var depth := maxi(3, int(box.size.y * 0.12))
	var from := maxi(box.position.y, bottom - depth)
	var sum := 0
	var count := 0
	for y in range(from, bottom):
		for x in range(box.position.x, box.position.x + box.size.x):
			if image.get_pixel(x, y).a > 0.04:
				sum += x
				count += 1
	if count == 0:
		return box.position.x + box.size.x / 2
	return int(round(float(sum) / float(count)))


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
func _stamp(sheet: Image, image: Image, at: Vector2i, clip: Rect2i) -> void:
	for y in image.get_height():
		for x in image.get_width():
			var colour := image.get_pixel(x, y)
			if colour.a <= 0.04:
				continue
			var target := Vector2i(at.x + x, at.y + y)
			# A frame may be slid sideways to centre its feet; the overhang must
			# not land in the neighbouring frame's cell.
			if not clip.has_point(target):
				continue
			if target.x < 0 or target.y < 0 or target.x >= sheet.get_width() or target.y >= sheet.get_height():
				continue
			sheet.set_pixelv(target, colour)
