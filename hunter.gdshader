shader_type spatial;
render_mode unshaded, cull_disabled;

// Keep the same cutout in the main view and the directional shadow pass.
uniform sampler2D sheet : source_color, filter_linear, repeat_disable;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(MAIN_CAM_INV_VIEW_MATRIX[0],
		MAIN_CAM_INV_VIEW_MATRIX[1], MAIN_CAM_INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}

void fragment() {
	vec4 ink = texture(sheet, UV);
	if (ink.a < 0.52) { discard; }
	vec2 pixel = 2.0 / vec2(textureSize(sheet, 0));
	float sunset = 1.0 - texture(sheet, UV + pixel * vec2(1.0, -1.0)).a;
	float bounce = 1.0 - texture(sheet, UV - pixel * vec2(1.0, 0.0)).a;
	ALBEDO = ink.rgb * COLOR.rgb * 1.18 + sunset * vec3(0.93,0.47,0.19)
		+ bounce * vec3(0.27,0.18,0.53);
}
