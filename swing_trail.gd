extends MeshInstance3D

# The clip faces left/right. This tapered arc locates the actual swing in
# world space, even while the hunter runs out of its original position.
func show_swing(origin: Vector3, aim: Vector3, heavy: bool, reach: float):
	position = origin
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var strip := ImmediateMesh.new()
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	glow.vertex_color_use_as_albedo = true
	strip.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,glow)
	for i in 23:
		var u := i/22.
		var power := sin(u*PI)
		var ray := aim.rotated(Vector3.UP,(u-.5)*(1.34 if heavy else 1.08))
		var height := Vector3.UP*(u-.5)*(-.98 if heavy else .66)
		strip.surface_set_color(Color(.49,.23,1.,.12*power))
		strip.surface_add_vertex(ray*(reach-power*.58)+height-Vector3.UP*.1*power)
		strip.surface_set_color(Color(.89,.76,1.,power))
		strip.surface_add_vertex(ray*reach+height)
	strip.surface_end()
	mesh = strip
	var tween := create_tween()
	tween.tween_property(self,"transparency",1.,.21 if heavy else .14)
	tween.tween_callback(queue_free)
