class_name SpriteSheet
extends RefCounted

## Turns a grid sheet and the manifest `tools/build_enemy_sheets.gd` writes into
## `SpriteFrames`. The enemies and the boss both stand on a billboard built this
## way, so the shape of a row is defined in one place: the manifest says how many
## frames a row has, where it sits, its speed, whether it loops, and whether the
## sheet can support it at all.


## Builds every usable row. Returns null when the sheet or the manifest is
## missing or holds no row, which leaves the caller's sprite with no animation
## rather than a half-built set.
static func build(texture: Texture2D, data_path: String) -> SpriteFrames:
	if texture == null or data_path.is_empty():
		return null
	var text := FileAccess.get_file_as_string(data_path)
	if text.is_empty():
		return null
	var data: Dictionary = JSON.parse_string(text)
	if data == null or not data.has("rows"):
		return null
	var cell: Array = data["cell"]
	var frames := SpriteFrames.new()
	frames.remove_animation("default")
	for row in data["rows"]:
		var anim := str(row["anim"])
		# The build tool marks the rows the source art cannot support; a wrapper
		# that plays one of those would show hugged fragments instead of a body.
		if not bool(row.get("usable", true)):
			continue
		frames.add_animation(anim)
		frames.set_animation_speed(anim, float(row.get("fps", 8.0)))
		frames.set_animation_loop(anim, bool(row.get("loop", true)))
		for column in int(row["frames"]):
			var atlas := AtlasTexture.new()
			atlas.atlas = texture
			atlas.region = Rect2(
				column * int(cell[0]), int(row["row"]) * int(cell[1]),
				int(cell[0]), int(cell[1]))
			frames.add_frame(anim, atlas)
	if frames.get_animation_names().is_empty():
		return null
	# Every body needs an idle row: a wrapper with no animation shows nothing at
	# all, so a sheet without one borrows its nearest standing row.
	if not frames.has_animation("idle"):
		var stand_in := "walk"
		for candidate in ["run", "walk", "telegraph", "hurt"]:
			if frames.has_animation(candidate):
				stand_in = candidate
				break
		if not frames.has_animation(stand_in):
			stand_in = str(frames.get_animation_names()[0])
		frames.add_animation("idle")
		frames.set_animation_speed("idle", frames.get_animation_speed(stand_in) * 0.6)
		for frame in frames.get_frame_count(stand_in):
			frames.add_frame("idle", frames.get_frame_texture(stand_in, frame))
	return frames
