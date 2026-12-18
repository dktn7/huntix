extends SceneTree

# Editor preview resources. Reuse the runtime cuts, including the original
# idle, walk, hurt and death rows. No image data is copied into the library.
var failed := false

func _initialize():
	for id in ["grunt", "ranged", "bruiser", "vrael"]:
		var scene := load("res://%s.tscn" % id) as PackedScene
		var actor = scene.instantiate()
		var frames := SpriteSheet.build(actor.sheet_texture, actor.sheet_data)
		if actor is Enemy:
			add_pair(frames, id, id, actor.telegraph_time, actor.recover_time)
			frames.set_animation_speed("hurt", frames.get_frame_count("hurt") / actor.hurt_time)
		else:
			add_pair(frames, "swipe", "swipe", Boss.SWIPE_TELEGRAPH, Boss.SWIPE_RECOVER)
			add_pair(frames, "fire-pools", "pools", Boss.POOL_TELEGRAPH, Boss.POOL_RECOVER)
			add_pair(frames, "charge", "dash", Boss.CHARGE_TELEGRAPH, Boss.CHARGE_RECOVER)
			add_pair(frames, "charge", "dash_plus", Boss.CHARGE_PLUS_TELEGRAPH, Boss.CHARGE_PLUS_RECOVER)
		actor.free()
		if failed:
			quit(1)
			return
		var path := "res://art/enemies/%s-clips.tres" % id
		if ResourceSaver.save(frames, path) != OK:
			quit(1)
			return
		var check := ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE) as SpriteFrames
		if not check or check.get_animation_names() != frames.get_animation_names():
			quit(1)
			return
		print("PASS ",id," reloaded ",check.get_animation_names().size()," clips")
	quit()

func add_pair(frames: SpriteFrames, key: String, label: String, windup: float, release: float):
	add_clip(frames, label+"_windup", SpriteSheet.WINDUP[key], windup)
	add_clip(frames, label+"_release", SpriteSheet.RELEASE[key], release)

func add_clip(frames: SpriteFrames, label: String, keys: Array, seconds: float):
	frames.add_animation(label)
	frames.set_animation_loop(label, false)
	frames.set_animation_speed(label, 60.0)
	for i in keys.size():
		var row: String = keys[i][1]
		var column: int = keys[i][2]
		var end: float = keys[i+1][0] if i+1 < keys.size() else 1.0
		var weight: float = (end - keys[i][0]) * seconds * 60.0
		if weight <= 0 or not frames.has_animation(row) or column >= frames.get_frame_count(row):
			printerr("Invalid key in ", label, " at ", i)
			failed = true
			return
		frames.add_frame(label, frames.get_frame_texture(row, column), weight)
