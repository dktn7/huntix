shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// One camera-facing flame sheet drawn as fire, not as a tinted sprite: rising
// domain-warped noise builds licking tongues, deep red at the fringe, saturated
// orange in the body and a white-yellow core near the base. `Fx.zone` adds a
// handful of these under `FlameField` for a flame zone, each with its own seed
// and clock offset, so they merge into one moving fire. `strength` scales the
// whole sheet's opacity.

uniform vec4 hot : source_color = vec4(1.0, 0.93, 0.62, 1.0);
uniform vec4 fill : source_color = vec4(1.0, 0.42, 0.1, 1.0);
uniform vec4 deep : source_color = vec4(0.62, 0.1, 0.02, 1.0);
uniform float seed = 0.0;
uniform float seconds = 0.0;
uniform float strength = 1.0;

float hash(vec2 p) {
	vec3 v = fract(p.xyx * vec3(.1031, .1030, .0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	return noise(p) * .58 + noise(p * 2.07 + vec2(5.2, 1.3)) * .27 + noise(p * 4.1 - vec2(3.1, 6.2)) * .15;
}

void vertex() {
	// Face the camera while keeping the quad's own width and height, anchored
	// at the instance's world position.
	mat4 model = MODEL_MATRIX;
	float sx = length(model[0].xyz);
	float sy = length(model[1].xyz);
	mat4 billboard = mat4(
		vec4(sx, 0.0, 0.0, 0.0),
		vec4(0.0, sy, 0.0, 0.0),
		vec4(0.0, 0.0, 1.0, 0.0),
		vec4(model[3].xyz, 1.0)
	);
	MODELVIEW_MATRIX = VIEW_MATRIX * billboard;
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float h = clamp(1.0 - UV.y, 0.0, 1.0); // 0 at the base, 1 at the tip
	float t = seconds;
	float sway = (fbm(vec2(h * 2.1 + seed, t * 0.85 + seed)) - 0.5) * 0.9 * h;
	float px = x + sway;
	float n = fbm(vec2(px * 2.3 + seed, h * 2.7 - t * 1.75));
	float fine = fbm(vec2(px * 5.2 - seed * 1.7, h * 5.4 - t * 3.0 + seed));
	// The third octave breaks the silhouette into crisp curls instead of a soft
	// airbrushed blob, which matters most when the camera is close to the fire.
	float micro = fbm(vec2(px * 8.5 + seed * 2.1, h * 8.0 - t * 4.4));
	// Noise must beat the height for a tongue to reach the tip.
	float body = n * 0.9 + fine * 0.38 + (micro - 0.5) * 0.34 - h * 0.95;
	float edge = smoothstep(1.0, 0.55, abs(px));
	float base = smoothstep(0.0, 0.05, h);
	float tip = smoothstep(1.0, 0.84, h);
	float flame = smoothstep(0.0, 0.16, body) * edge * base * tip;
	float core = smoothstep(0.26, 0.62, body) * edge * base * (1.0 - h * 0.6);
	vec3 col = mix(deep.rgb, fill.rgb, smoothstep(-0.02, 0.2, body));
	col = mix(col, fill.rgb * 1.15 + hot.rgb * 0.15, smoothstep(0.18, 0.42, body));
	col = mix(col, hot.rgb, smoothstep(0.48, 0.8, body) * (1.0 - h * 0.55));
	ALBEDO = col;
	ALPHA = clamp(flame * (0.84 + 0.22 * core) * strength, 0.0, 1.0);
}
