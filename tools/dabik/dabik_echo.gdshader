shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D sheet : source_color, filter_linear, repeat_disable;
uniform float opacity = 0.65;
uniform float yaw = 0.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(cos(yaw),0.,-sin(yaw),0.),
		vec4(INV_VIEW_MATRIX[1].xyz,0.),vec4(INV_VIEW_MATRIX[2].xyz,0.),MODEL_MATRIX[3]);
}

void fragment() {
	vec4 source = texture(sheet,UV);
	if (source.a < 0.02) { discard; }
	vec2 dx = vec2(2.0 / float(textureSize(sheet,0).x),0.);
	float edge = 1. - min(texture(sheet,UV+dx).a,texture(sheet,UV-dx).a);
	float light = dot(source.rgb,vec3(.25,.6,.15));
	ALBEDO = mix(vec3(.095,.015,.24),vec3(.56,.27,1.),light)
		+ vec3(.30,.11,.47)*edge;
	ALPHA = source.a * opacity;
}
