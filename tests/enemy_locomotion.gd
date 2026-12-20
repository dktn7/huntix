extends SceneTree

## A sprite in a 3D lane has to move at the speed its legs claim: walking at half
## pace plays the walk at half rate, and a body that stops stops animating through
## the row it stopped in.

var passed := 0
var failed := 0
var body
var tick := 0


func _initialize() -> void:
	var scene: PackedScene = load("res://grunt.tscn")
	body = scene.instantiate()
	root.add_child(body)


func _physics_process(_delta: float) -> bool:
	tick += 1
	if tick < 3:
		return false
	body.active = true
	body.target = null
	var sprite: AnimatedSprite3D = body.get_node_or_null("Body")
	if sprite == null or sprite.sprite_frames == null:
		verify(false, "the body carries a sprite sheet")
		return finish()
	verify(body._locomotion_row() == "idle", "a body standing still is idle")
	sprite.play("walk")
	body.velocity = Vector3(body.speed, 0.0, 0.0)
	body._apply_body(1.0 / 60.0)
	verify(is_equal_approx(sprite.speed_scale, 1.0), "a full-speed walk plays at its own rate")
	body.velocity = Vector3(body.speed * 0.5, 0.0, 0.0)
	body._apply_body(1.0 / 60.0)
	verify(sprite.speed_scale < 0.75 and sprite.speed_scale > 0.4, "half pace plays the walk at half rate")
	body.velocity = Vector3(0.0, 0.0, body.speed)
	body._apply_body(1.0 / 60.0)
	verify(sprite.speed_scale >= 0.95, "moving at full pace in depth is not slowed")
	sprite.play("attack")
	body._apply_body(1.0 / 60.0)
	verify(is_equal_approx(sprite.speed_scale, 1.0), "an action row is not tied to the ground speed")
	return finish()


func finish() -> bool:
	print("TOTAL pass=%d fail=%d" % [passed, failed])
	quit(0 if failed == 0 else 1)
	return true


func verify(ok: bool, what: String) -> void:
	if ok:
		passed += 1
		print("PASS ", what)
	else:
		failed += 1
		print("FAIL ", what)
