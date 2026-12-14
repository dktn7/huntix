extends SceneTree

# Phase 01, Step 5: shows the prepared poses in the real City Breach scene.
# Nothing is saved into the scene; this only runs for a screenshot.

const DIR := "res://docs/phase-01/poses/"
const FILES := [
	"pose-01-front.png",
	"pose-02-front-3q.png",
	"pose-03-side.png",
	"pose-04-rear-3q.png",
	"pose-05-back.png",
]

var tick := 0
var built := false

func _initialize() -> void:
	change_scene_to_file("res://city_breach.tscn")

func _physics_process(_dt):
	if not current_scene:
		return false
	tick += 1
	if tick == 4 and not built:
		built = true
		var hunter := current_scene.get_node_or_null("Dabik")
		if hunter:
			hunter.visible = false
		for i in FILES.size():
			# An optional override shows a proposal in slot 04 without touching docs/.
			var path: String = DIR + FILES[i]
			var args := OS.get_cmdline_user_args()
			if i == 3 and args.size() > 0:
				path = args[0]
			# docs/ is not imported, so build the texture from the file itself.
			var img := Image.load_from_file(ProjectSettings.globalize_path(path))
			if img == null:
				push_error("cannot open " + path)
				continue
			var sprite := Sprite3D.new()
			sprite.texture = ImageTexture.create_from_image(img)
			sprite.pixel_size = 0.0078
			sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
			sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
			# Same boot anchor as the game sprite, so the feet sit on the road.
			sprite.offset = Vector2(0, 182)
			sprite.position = Vector3(-4.4 + i * 2.2, 0.0, 0.0)
			current_scene.add_child(sprite)
	if tick == 10:
		quit(0)
	return false
