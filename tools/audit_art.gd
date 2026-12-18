extends SceneTree

# Measures the original Dabik art without changing it.
# Writes docs/phase-01/audit-data.json and prints a short summary.
# Reads the read-only legacy sheets through absolute OS paths.

const OUT := "res://docs/phase-01/audit-data.json"
const LEGACY := "/mnt/c/Users/dktk/AppData/Local/Temp/legacy/assets/flow-output/dabik/"
const ATLAS := {"path": "res://art/dabik.png", "cell": Vector2i(320, 384), "columns": 6, "rows": 5}
const SHEETS := {
	"directional": "dabik-directional_202604250050.jpeg",
	"idle": "dabik-idle_202604250050.jpeg",
	"run": "dabik-run_202604250050.jpeg",
	"jump": "dabik-jump_202604250050.jpeg",
	"weapon-swap": "dabik-weapon-swap_202604250050.jpeg",
}

func _initialize() -> void:
	var report := {}
	report["atlas"] = _atlas(ATLAS["path"], ATLAS["cell"], ATLAS["columns"], ATLAS["rows"])
	var legacy := {}
	for name in SHEETS:
		legacy[name] = _sheet(LEGACY + SHEETS[name])
	report["legacy"] = legacy
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://docs/phase-01"))
	var file := FileAccess.open(OUT, FileAccess.WRITE)
	file.store_string(JSON.stringify(report, "  "))
	file.close()
	print("wrote ", OUT)
	for name in legacy:
		print(name, " poses=", legacy[name]["poses"].size())
	quit(0)

func _atlas(path: String, cell: Vector2i, columns: int, rows: int) -> Dictionary:
	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null:
		return {"error": "cannot open " + path}
	img.convert(Image.FORMAT_RGBA8)
	var frames := []
	for row in rows:
		for col in columns:
			var box := img.get_region(Rect2i(col * cell.x, row * cell.y, cell.x, cell.y))
			var entry := _measure(box)
			entry["index"] = row * columns + col
			frames.append(entry)
	return {"size": [img.get_width(), img.get_height()], "cell": [cell.x, cell.y], "frames": frames, "palette": _palette(img, 12)}

func _sheet(path: String) -> Dictionary:
	var img := Image.load_from_file(path)
	if img == null or img.get_width() == 0:
		return {"error": "cannot open " + path, "poses": []}
	img.convert(Image.FORMAT_RGBA8)
	var width := img.get_width()
	var height := img.get_height()
	# Key the green backdrop, then split the row into poses at empty columns.
	var filled := []
	for x in width:
		var count := 0
		for y in height:
			if not _green(img.get_pixel(x, y)):
				count += 1
		filled.append(count)
	var poses := []
	var start := -1
	for x in width:
		if filled[x] > 2 and start < 0:
			start = x
		elif filled[x] <= 2 and start >= 0:
			poses.append(_measure(img.get_region(Rect2i(start, 0, x - start, height))))
			start = -1
	if start >= 0:
		poses.append(_measure(img.get_region(Rect2i(start, 0, width - start, height))))
	return {"file": path.get_file(), "size": [width, height], "poses": poses, "palette": _palette(img, 12)}

func _green(c: Color) -> bool:
	# The backdrop is a saturated green screen; character greys never reach it.
	return c.g > 0.55 and c.g - c.r > 0.25 and c.g - c.b > 0.25

func _measure(img: Image) -> Dictionary:
	var min_x := img.get_width()
	var min_y := img.get_height()
	var max_x := -1
	var max_y := -1
	var opaque := 0
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.5 and not _green(c):
				opaque += 1
				min_x = mini(min_x, x)
				min_y = mini(min_y, y)
				max_x = maxi(max_x, x)
				max_y = maxi(max_y, y)
	if max_x < 0:
		return {"empty": true}
	return {
		"box": [min_x, min_y, max_x - min_x + 1, max_y - min_y + 1],
		"height": max_y - min_y + 1,
		"width": max_x - min_x + 1,
		"foot_line": max_y,
		"pixels": opaque,
	}

func _palette(img: Image, count: int) -> Array:
	var bins := {}
	var step := 12
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var c := img.get_pixel(x, y)
			if c.a < 0.5 or _green(c):
				continue
			var key := "%02x%02x%02x" % [int(c.r * 255) / step * step, int(c.g * 255) / step * step, int(c.b * 255) / step * step]
			bins[key] = bins.get(key, 0) + 1
	var keys := bins.keys()
	keys.sort_custom(func(a, b): return bins[a] > bins[b])
	var top := []
	for i in mini(count, keys.size()):
		top.append({"hex": keys[i], "pixels": bins[keys[i]]})
	return top
