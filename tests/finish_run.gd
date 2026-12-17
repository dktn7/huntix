extends RefCounted

# Free the live scene first so the dummy mixer can release its playback
# references before the engine performs its shutdown resource check.
static func finish(tree: SceneTree, failed: bool) -> void:
	tree.current_scene.queue_free()
	await tree.process_frame
	await tree.process_frame
	OS.delay_msec(200)
	tree.quit(1 if failed else 0)
