extends SceneTree

# Checks the bar over a body: a whole body shows nothing, a hurt one shows a bar
# that matches what it has left, the bar shrinks with the damage, a dead body
# stops showing it, and the stage's own bodies carry one.
# Run headless:
#   godot --headless --fixed-fps 60 --script tests/enemy_health.gd

var tick := 0
var missed := 0
var actor
var grunt: Enemy


func _initialize():
	if not OS.is_debug_build():
		quit(1)
		return
	change_scene_to_file("res://city_breach.tscn")


func verify(ok: bool, description: String):
	print("PASS " if ok else "FAIL ", description)
	if not ok:
		missed += 1


func _physics_process(_delta):
	if not current_scene:
		return false
	actor = current_scene.get_node("Dabik")
	tick += 1
	if tick == 1:
		var enter := InputEventKey.new()
		enter.keycode = KEY_ENTER
		enter.physical_keycode = KEY_ENTER
		enter.pressed = true
		Input.parse_input_event(enter)
		Input.flush_buffered_events()
		current_scene.get_node("Stage").stop()
		return false
	if tick == 2:
		grunt = (load("res://grunt.tscn") as PackedScene).instantiate() as Enemy
		current_scene.add_child(grunt)
		grunt.global_position = actor.global_position + Vector3(4.0, 0.0, 0.0)
		grunt.target = null
		grunt.activate(true)
		verify(not grunt.pip_shown(), "a whole body shows no bar over it")
		verify(is_equal_approx(grunt.pip_ratio(), 1.0), "a whole body reads as full")
		return false
	if tick == 4:
		var half: float = grunt.health.max_health * 0.5
		grunt.health.damage(grunt.health.current_health - half, grunt)
		verify(grunt.pip_shown(), "a hurt body shows its bar")
		verify(absf(grunt.pip_ratio() - 0.5) < 0.02,
			"the bar matches what the body has left (%.2f)" % grunt.pip_ratio())
		var narrow: float = grunt.pip_fill_share()
		verify(narrow < 0.55 and narrow > 0.45, "the fill shrinks to half the bar")
		grunt.health.damage(grunt.health.current_health * 0.6, grunt)
		verify(grunt.pip_fill_share() < narrow, "more damage makes a shorter bar")
		# A billboard throws the node's scale away unless it is told to keep it,
		# so the bar would read full width while the numbers said half.
		var fill := grunt.get_node_or_null("HealthPip/Fill") as MeshInstance3D
		var material := fill.material_override as StandardMaterial3D if fill != null else null
		verify(material != null and material.billboard_keep_scale,
			"the billboard keeps the fill's width")
		return false
	if tick == 6:
		grunt.health.kill()
		verify(not grunt.pip_shown(), "a dead body stops showing a bar")
		# A body the stage spawns carries one too: it is built in _ready, not by
		# whoever remembers to ask for it.
		var spawned := (load("res://ranged.tscn") as PackedScene).instantiate() as Enemy
		current_scene.add_child(spawned)
		spawned.activate(true)
		spawned.health.damage(10.0, spawned)
		verify(spawned.pip_shown(), "a body off the wave list has a bar as well")
		print("CHECKS ", missed, " failed")
		quit(0 if missed == 0 else 1)
	return false
