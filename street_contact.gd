extends Node3D

## A body check is presentation only. Damage and knockback belong to combat.
signal bumped(other: Node, normal: Vector3, speed: float)
const MIN_SPEED := 3.0
var quiet := 0.0
var sound := AudioStreamPlayer.new()
var flash := MeshInstance3D.new()
var ink := StandardMaterial3D.new()
var reaction: Tween
var resting := Vector3.ZERO
@onready var hunter: CharacterBody3D = get_parent()
@onready var art: Sprite3D = hunter.get_node("Hunter")

static func solid(parent: Node3D, at: Vector3, size: Vector3) -> StaticBody3D:
	var body := preload("res://street_obstacle.gd").new()
	body.half = Vector2(size.x,size.z)*.5
	body.add_to_group(&"street_obstacles")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	parent.add_child(body)
	return body

func _ready():
	resting = art.position
	sound.bus = &"SFX"
	add_child(sound)
	# Three short tapered marks, drawn once and reused for every contact.
	var marks := ImmediateMesh.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.cull_mode = BaseMaterial3D.CULL_DISABLED
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.no_depth_test = true
	ink.render_priority = Material.RENDER_PRIORITY_MAX
	marks.surface_begin(Mesh.PRIMITIVE_TRIANGLES, ink)
	for i in [-1,0,1]:
		var axis := Vector3.RIGHT.rotated(Vector3.BACK, i*.68)
		var tip := axis * (.59 if i == 0 else .43)
		var side := axis.cross(Vector3.BACK)*.048
		marks.surface_add_vertex(axis*.1+side)
		marks.surface_add_vertex(axis*.1-side)
		marks.surface_add_vertex(tip)
	marks.surface_end()
	flash.mesh = marks
	flash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flash.hide()
	add_child(flash)

func clear():
	if reaction: reaction.kill()
	flash.hide()
	art.position = resting
	quiet = 0.0

func check_motion(dt: float, incoming: Vector3, clipped: Vector3):
	quiet = maxf(0, quiet-dt)
	if quiet > 0 or Vector2(incoming.x, incoming.z).length_squared() < MIN_SPEED * MIN_SPEED: return
	# The moving arena boundary is clamped after move_and_slide.
	var normal := clipped.normalized()
	var other: Node = null
	var speed := -incoming.dot(normal)
	for i in hunter.get_slide_collision_count():
		var hit := hunter.get_slide_collision(i)
		# The floor and a side contact can share a single slide result.
		for j in hit.get_collision_count():
			var n := hit.get_normal(j)
			if absf(n.y) > .5: continue
			n.y = 0
			n = n.normalized()
			var closing := -incoming.dot(n)
			if closing > speed:
				speed = closing
				normal = n
				other = hit.get_collider(j)
	if speed < MIN_SPEED: return
	var creature := other is Enemy or other is Boss
	quiet = .28
	var force := clampf(speed / 8.0, .55, 1.35) * (1.25 if creature else 1.0)
	sound.stream = preload("res://audio/sfx/hit.wav") if creature else preload("res://audio/sfx/land.wav")
	sound.pitch_scale = .76 if creature else 1.18
	sound.volume_db = -13 + force*3
	sound.play()
	# Recoil only the illustration, leaving the capsule free to slide.
	art.position = resting + (normal*.23 - Vector3.UP*.08)*force
	flash.position = Vector3.UP*(1.72 if creature else 1.1) - normal*.43
	ink.albedo_color = Color("ffd08b") if creature else Color("d9eaff")
	var screen := Vector2(-normal.x, normal.z*.45)
	var camera := get_viewport().get_camera_3d()
	flash.basis = (camera.global_basis if camera else Basis.IDENTITY) * Basis(Vector3.BACK, screen.angle())
	flash.scale = Vector3.ONE * force
	flash.show()
	reaction = create_tween().set_parallel()
	reaction.tween_property(art,"position",resting,.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	reaction.tween_property(flash,"scale",Vector3.ONE*force*1.42,.16)
	reaction.tween_property(ink,"albedo_color:a",0.,.12).set_delay(.04)
	reaction.chain().tween_callback(flash.hide)
	bumped.emit(other, normal, speed)
