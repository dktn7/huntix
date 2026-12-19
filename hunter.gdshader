shader_type spatial;
render_mode unshaded, cull_disabled;

// Keep the same cutout in the main view and the directional shadow pass.
uniform sampler2D sheet : source_color, filter_linear, repeat_disable;
// Turn the billboard about the world up axis so diagonals read in depth.
uniform float yaw = 0.0;
// Narrow the card during a pivot so a facing change reads as a step, not a snap.
uniform float squash : hint_range(0.2, 1.0) = 1.0;
// The two edge lights are the zone's, not the shader's: what catches a hunter on a
// sunlit street is not what catches him in a tunnel lit by fissures. Defaults are
// City Breach's, so that scene is unchanged.
uniform vec4 rim_color : source_color = vec4(0.93, 0.47, 0.19, 1.0);
uniform vec4 bounce_color : source_color = vec4(0.27, 0.18, 0.53, 1.0);
uniform float rim_strength = 1.0;
uniform float bounce_strength = 1.0;
uniform float exposure = 1.18;
// An ink edge, in sheet texels. Zero by default, so a scene that has not asked for
// it draws exactly as it did; the Ruin Den asks because its stonework is inked.
uniform float ink_width = 0.0;
uniform vec4 ink_color : source_color = vec4(0.05, 0.04, 0.03, 1.0);
// A zone tint on the art itself: a cool-toned hunter in a tunnel of warm stone
// reads as a sticker unless the light of the place gets into him.
uniform vec4 tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);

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
	vec2 pixel = 2.0 / vec2(textureSize(sheet, 0));
	if (ink.a < 0.52) {
		if (ink_width > 0.0) {
			// Outside the silhouette: draw the edge if the art is within reach.
			float near = 0.0;
			vec2 step_uv = vec2(ink_width) / vec2(textureSize(sheet, 0));
			for (int i = 0; i < 8; i++) {
				float a = float(i) * 0.7853982;
				near = max(near, texture(sheet, UV + vec2(cos(a), sin(a)) * step_uv).a);
			}
			if (near < 0.52) { discard; }
		} else {
			discard;
		}
		ALBEDO = ink_color.rgb;
	} else {
	float sunset = 1.0 - texture(sheet, UV + pixel * vec2(1.0, -1.0)).a;
	float bounce = 1.0 - texture(sheet, UV - pixel * vec2(1.0, 0.0)).a;
	ALBEDO = ink.rgb * COLOR.rgb * tint.rgb * exposure + sunset * rim_color.rgb * rim_strength
		+ bounce * bounce_color.rgb * bounce_strength;
	}
}
