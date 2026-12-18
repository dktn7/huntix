shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// The footprint a ground hazard leaves on the street. It is not a coloured disc:
// it is an inked, irregular patch of the element's tone with a charred body, a
// hot lip and a broken outline, so a zone reads as ground that is on fire, torn
// or electrified rather than as a shape pasted on the road.
//
// `ElementZone` builds one footprint per zone from `Elements`:
// - `fill` and `hot` are the element's body and spark tones,
// - `shape` picks the silhouette: 0 a burning patch, 1 a shadow smear, 2 a torn
//   void rift, 3 a jagged storm ring,
// - `seed` gives each element its own outline,
// - `seconds` drifts the embers, and `strength` scales the whole opacity.
uniform vec4 fill : source_color = vec4(1.0, 0.38, 0.12, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.86, 0.52, 1.0);
uniform vec4 ink : source_color = vec4(0.035, 0.025, 0.045, 1.0);
uniform float shape = 0.0;
uniform float seed = 0.0;
uniform float seconds = 0.0;
uniform float strength = 0.85;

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

void fragment() {
	vec2 p = UV * 2. - 1.;
	float d;     // 0 in the middle of the patch, 1 at its nominal edge
	float grain; // mottling inside the patch
	float heat;  // hot embers along the lip and through the body
	if (shape < 0.5) {
		// A burning patch: round, eaten on one side by char, embers in the lip.
		float wobble = (noise(p * 2.1 + seed) - 0.5) * 0.46
			+ (noise(p * 4.7 - seed) - 0.5) * 0.16;
		d = length(p) / (1. + wobble);
		grain = noise(p * 6.5 + seed + vec2(0., -seconds * 0.4)) * 0.65
			+ noise(p * 13. + seed) * 0.35;
		heat = smoothstep(0.52, 0.92, grain) * smoothstep(0.18, 0.78, d);
	} else if (shape < 1.5) {
		// A shadow smear: wide, soft, spilling further than it burns.
		vec2 q = vec2(p.x * 1.1, p.y * 0.78);
		d = length(q) / (1. + (noise(p * 1.7 + seed) - 0.5) * 0.52);
		grain = noise(p * 4.2 - seed) * 0.7 + noise(p * 9. + seconds * 0.2) * 0.3;
		heat = smoothstep(0.78, 0.98, grain) * 0.5;
	} else if (shape < 2.5) {
		// A void rift: long, narrow and torn along its length, hard inked lip.
		float tear = (noise(vec2(p.x * 3.1 + seed, seed * 2.)) - 0.5) * 0.42;
		vec2 q = vec2(p.x * 0.92, (p.y + tear) * 2.3);
		d = length(q) / (1. + (noise(p * 8. + seed) - 0.5) * 0.26);
		// The rift is a hole: almost no element tone in the body, all of it on
		// the lip, so it cannot be mistaken for the shadow smear.
		grain = noise(vec2(p.x * 2.6 + seed, p.y * 7.)) * 0.3;
		heat = smoothstep(0.58, 1., 1. - abs(p.y) * 2.4) * 0.9;
	} else {
		// A storm ring: a jagged annulus, empty in the middle, sparks on the edge.
		float jag = 1. + (noise(p * 3.3 + seed) - 0.5) * 0.34;
		d = abs(length(p) * jag - 0.66) / 0.4;
		grain = noise(p * 7.5 + seed + vec2(seconds * 0.15, 0.));
		heat = smoothstep(0.55, 0.95, grain) * 0.8;
	}
	float cover = 1. - smoothstep(0.88, 1., d);
	// The lip is where the hazard is legible: a band of the element's tone just
	// inside a thin ink line, so the patch has a drawn edge instead of a fade.
	float rim = smoothstep(0.5, 0.78, d) * cover;
	float lip = smoothstep(0.8, 0.94, d) * cover;
	float hollow = 1. - smoothstep(0.35, 0.78, d);
	vec3 charred = mix(fill.rgb * 0.34, ink.rgb, 0.22 + 0.5 * (1. - grain));
	vec3 col = mix(charred, fill.rgb, clamp(grain * hollow * 1.2, 0., 1.) * 0.6);
	col = mix(col, hot.rgb, clamp(heat, 0., 1.)
		* (0.5 + 0.5 * sin(seconds * 2.3 + seed * 6. + d * 5.)));
	col = mix(col, fill.rgb * 1.25, rim * 0.75);
	col = mix(col, ink.rgb, lip * 0.85);
	float alpha = cover * (0.52 + 0.34 * rim + 0.38 * clamp(heat, 0., 1.)) * strength;
	// Never touch the quad's own edge, or its cut shows as a rectangle.
	alpha *= 1. - smoothstep(0.9, 1., max(abs(p.x), abs(p.y)));
	ALBEDO = col;
	ALPHA = clamp(alpha, 0., 1.);
}
