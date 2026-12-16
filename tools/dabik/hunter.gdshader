shader_type spatial;
render_mode unshaded, cull_disabled;

// Keep the same cutout in the main view and the directional shadow pass.
uniform sampler2D sheet : source_color, filter_linear, repeat_disable;
// Turn the billboard about the world up axis so diagonals read in depth.
uniform float yaw = 0.0;
// Narrow the card during a pivot so a facing change reads as a step, not a snap.
uniform float squash : hint_range(0.2, 1.0) = 1.0;

void vertex() {
	vec3 right = MAIN_CAM_INV_VIEW_MATRIX[0].xyz;
	vec3 up = MAIN_CAM_INV_VIEW_MATRIX[1].xyz;
	vec3 back = MAIN_CAM_INV_VIEW_MATRIX[2].xyz;
	float c = cos(yaw);
	float s = sin(yaw);
	right = vec3(right.x * c + right.z * s, right.y, -right.x * s + right.z * c);
	back = vec3(back.x * c + back.z * s, back.y, -back.x * s + back.z * c);
	right *= squash;
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right, 0.0), vec4(up, 0.0),
		vec4(back, 0.0), MODEL_MATRIX[3]);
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
