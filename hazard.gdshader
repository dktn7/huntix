shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// The footprint a ground hazard leaves on the street. It is not a coloured disc:
// it is an inked, irregular patch of the element's tone, charred in the body with
// a hot ridge inside a broken ink edge, and the element picks both the interior
// and the way the mess spills. A patch of road on fire, a smear, a tear, a field.
//
// The circle that hurts is `edge`, measured here from the middle of the quad to
// its half width; `ElementZone` sets it to `2 / FOOTPRINT_SCALE` so the geometry
// and the damage agree by construction. Two rules keep the drawing honest:
//
// - coverage fades only *outside* `d == fade.x` (1.0), so the whole damaging
//   circle is marked before anything fades, and
// - `reach` is never below `edge`, so the outline and the ink sit on or outside
//   the circle that hurts and can only overstate the hazard, never understate it.
//
// `shape` picks the silhouette — 0 a burning patch, 1 a shadow smear, 2 a torn
// void rift, 3 a storm ring. `seed` gives each element its own outline, `seconds`
// drifts the embers and `strength` scales the whole opacity.

uniform vec4 fill : source_color = vec4(1.0, 0.38, 0.12, 1.0);
uniform vec4 hot : source_color = vec4(1.0, 0.86, 0.52, 1.0);
uniform vec4 ink : source_color = vec4(0.035, 0.025, 0.045, 1.0);
uniform float shape = 0.0;
uniform float seed = 0.0;
uniform float seconds = 0.0;
uniform float strength = 0.9;
uniform float edge = 0.769;
uniform vec2 fade = vec2(1.0, 1.22);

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
	float r = length(p);
	float ang = atan(p.y, p.x);
	float amp;    // how far the spill reaches past the circle that hurts
	float wag;    // the shape of that spill, 0 to 1
	float detail; // mottling inside the patch
	float spark;  // embers, slit glow, the storm band
	float tear;   // what darkens toward ink in the middle
	if (shape < 0.5) {
		// A burning patch: lumpy, embers through the body, char between them.
		amp = .26;
		wag = noise(p * 2.3 + seed) * .7 + noise(p * 5.1 - seed) * .3;
		detail = noise(p * 6.5 + seed + vec2(0., -seconds * .4)) * .65
			+ noise(p * 13. + seed) * .35;
		spark = smoothstep(.46, .9, detail) * smoothstep(.05, .5, r / edge);
		tear = 0.;
	} else if (shape < 1.5) {
		// A shadow smear: the softest of the four, reaching furthest.
		amp = .34;
		wag = noise(p * 1.7 + seed);
		detail = noise(p * 4.2 - seed) * .7 + noise(p * 9. + seconds * .2) * .3;
		spark = smoothstep(.72, .96, detail) * .45;
		tear = 0.;
	} else if (shape < 2.5) {
		// A void rift: torn into splinters at the edge, a dark slit across it.
		amp = .28;
		wag = noise(p * 8. + seed) * .55 + noise(vec2(ang * 5. + seed, r * 2.)) * .45;
		float slit = 1. - smoothstep(.0, .13, abs(p.y + (noise(vec2(p.x * 3.1 + seed, seed * 2.)) - .5) * .3));
		detail = noise(vec2(p.x * 2.6 + seed, p.y * 7.)) * .3;
		spark = slit * smoothstep(.05, .45, r / edge);
		tear = slit;
	} else {
		// A storm ring: charged band across a spiked field, nothing left clear.
		amp = .30;
		wag = noise(p * 3.3 + seed) * .6 + noise(vec2(ang * 7. + seed, r * 1.6)) * .4;
		detail = noise(p * 7.5 + seed + vec2(seconds * .15, 0.));
		spark = (1. - smoothstep(.0, .16, abs(r / edge - .62))) * .9;
		tear = 0.;
	}
	float reach = edge * (1. + amp * wag);
	float d = r / reach;
	float cover = 1. - smoothstep(fade.x, fade.y, d);
	float ridge = smoothstep(.74, .96, d) * cover;
	float lip = smoothstep(.95, 1.04, d) * cover;
	vec3 charred = mix(fill.rgb * .34, ink.rgb, .24 + .48 * (1. - detail));
	vec3 col = mix(charred, fill.rgb, clamp(detail, 0., 1.) * .6);
	col = mix(col, hot.rgb, clamp(spark, 0., 1.) * (.55 + .45 * sin(seconds * 2.3 + seed * 6. + r * 5.)));
	col = mix(col, fill.rgb * 1.3, ridge * .62);
	col = mix(col, ink.rgb * .5, clamp(tear, 0., 1.) * .7);
	col = mix(col, ink.rgb, lip * .8);
	float alpha = cover * (.32 + .30 * ridge + .42 * clamp(spark, 0., 1.)) * strength;
	// Never touch the quad's own edge, or its cut shows as a rectangle.
	alpha *= 1. - smoothstep(.94, 1., max(abs(p.x), abs(p.y)));
	ALBEDO = col;
	ALPHA = clamp(alpha, 0., 1.);
}
