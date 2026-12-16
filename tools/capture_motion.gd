extends SceneTree

# Captures one enemy's animation frames in order, side by side, so a sequence can
# be read as a sequence rather than guessed from a sheet. Run with a display:
#   godot --path . --audio-driver Dummy --resolution 1280x720 --script tools/capture_motion.gd

const ROWS := ["walk", "telegraph", "attack"]
const SHOT_SIZE := Vector2i(300, 420)

var kind := "bruiser"

var tick := 0
var actor
var enemy: Enemy
var body: AnimatedSprite3D
var shots := {}
var row_index := 0
var frame_index := 0
var waiting := 0

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--kind="):
			kind = arg.trim_prefix("--kind=")
	change_scene_to_file("res://city_breach.tscn")

## The frame, cropped around the enemy so every tile frames the same body.
func shot() -> Image:
	var image := current_scene.get_viewport().get_texture().get_image()
	var cam: Camera3D = current_scene.get_viewport().get_camera_3d()
	var middle := cam.unproject_position(enemy.global_position + Vector3.UP * 1.4)
	var size := image.get_size()
	var at := Vector2i(
		clampi(int(middle.x) - SHOT_SIZE.x / 2, 0, maxi(0, size.x - SHOT_SIZE.x)),
		clampi(int(middle.y) - SHOT_SIZE.y / 2, 0, maxi(0, size.y - SHOT_SIZE.y)))
	return image.get_region(Rect2i(at, SHOT_SIZE))

func _physics_process(_delta):
	if not current_scene:
		return false
	tick += 1
	actor = current_scene.get_node("Dabik")
	if tick == 1:
		current_scene.get_node("HUD/Title").begin()
	if tick == 2:
		current_scene.get_node("Stage").stop()
		current_scene.get_node("HUD/WaveBanner").visible = false
	if tick == 4:
		enemy = (load("res://%s.tscn" % kind) as PackedScene).instantiate()
		current_scene.add_child(enemy)
		enemy.global_position = actor.global_position + Vector3(1.6, 0, -1.4)
		enemy.target = actor
		enemy.activate(true)
		enemy.set_physics_process(false)
		body = enemy.get_node("Body")
	if tick >= 8:
		if waiting < 2:
			waiting += 1
			return false
		waiting = 0
		var row: String = ROWS[row_index]
		body.play(row)
		body.frame = frame_index
		body.speed_scale = 0.0
		shots["%s_%d" % [row, frame_index]] = shot()
		frame_index += 1
		if frame_index >= 4:
			frame_index = 0
			row_index += 1
			if row_index >= ROWS.size():
				compose()
				quit(0)
	return false

func compose() -> void:
	var cell: Image = shots["walk_0"]
	var out := Image.create(cell.get_width() * 4, cell.get_height() * ROWS.size(), false, Image.FORMAT_RGBA8)
	for row in ROWS.size():
		for frame in 4:
			var piece: Image = shots["%s_%d" % [ROWS[row], frame]]
			out.blit_rect(piece, Rect2i(Vector2i.ZERO, piece.get_size()),
				Vector2i(frame * cell.get_width(), row * cell.get_height()))
	out.save_png(ProjectSettings.globalize_path("res://docs/stage-01/enemy-motion-%s.png" % kind))
	print("SAVED enemy-motion-%s " % kind, out.get_size())
