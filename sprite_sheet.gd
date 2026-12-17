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


# Each cue is [fraction of the gameplay phase, row, column]. Contact is
# always the first release key. Never let a looping row restart a wind-up.
const WINDUP := {
	"grunt": [[0,"telegraph",0], [.22,"telegraph",1], [.42,"telegraph",2], [.62,"telegraph",3], [.88,"attack",1]],
	"ranged": [[0,"telegraph",0], [.18,"telegraph",1], [.42,"telegraph",2], [.7,"telegraph",3]],
	"bruiser": [[0,"telegraph",0], [.15,"telegraph",1], [.3,"telegraph",2], [.42,"telegraph",3],
		[.5,"attack",0], [.64,"attack",1], [.78,"attack",2], [.92,"attack",3]],
	"swipe": [[0,"telegraph",0], [.19,"telegraph",1], [.4,"telegraph",2], [.61,"telegraph",3], [.85,"attack",1]],
	"charge": [[0,"charge_windup",0], [.18,"charge_windup",1], [.45,"charge_windup",2], [.72,"charge_windup",3]],
	"fire-pools": [[0,"pool_spawn",0], [.25,"pool_spawn",1], [.58,"pool_spawn",2]],
}
const RELEASE := {
	"grunt": [[0,"attack",2], [.24,"attack",3], [.43,"recover",0], [.61,"recover",1], [.8,"recover",2]],
	# The bolt is a real scene. Skip the legacy row's second, painted arrow.
	"ranged": [[0,"attack",0], [.21,"recover",0], [.44,"recover",1], [.65,"recover",2], [.84,"recover",3]],
	"bruiser": [[0,"attack",4], [.15,"attack",5], [.41,"attack",6], [.56,"attack",7],
		[.68,"recover",1], [.8,"recover",2], [.91,"recover",3]],
	"swipe": [[0,"attack",3], [.19,"attack",5], [.36,"attack",4], [.53,"recover",0], [.7,"recover",1], [.86,"recover",2]],
	"charge": [[0,"recover",0], [.24,"recover",1], [.48,"recover",2], [.76,"recover",3]],
	"fire-pools": [[0,"pool_spawn",3], [.34,"recover",0], [.53,"recover",1], [.72,"recover",2], [.86,"recover",3]],
}


static func cue(sprite: AnimatedSprite3D, key: StringName, release: bool, progress: float) -> void:
	var track: Array = (RELEASE if release else WINDUP).get(key, [])
	for i in range(track.size()-1, -1, -1):
		if progress + 0.00001 >= track[i][0]:
			pose(sprite, track[i][1], track[i][2])
			return


static func pose(sprite: AnimatedSprite3D, row: StringName, column: int) -> void:
	if not sprite or not sprite.sprite_frames or not sprite.sprite_frames.has_animation(row):
		return
	sprite.pause()
	sprite.animation = row
	sprite.frame = mini(column, sprite.sprite_frames.get_frame_count(row)-1)


# The art faces right. Keep the last side through a narrow centre lane.
static func face(sprite: AnimatedSprite3D, dx: float) -> void:
	if sprite and absf(dx) > 0.12:
		sprite.flip_h = dx < 0
