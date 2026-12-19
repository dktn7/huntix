shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

// The footprint a ground hazard leaves on the street. It is not a coloured disc:
// each element draws its own material on the deck, thick enough to read on the
// bright road and with the whole circle that hurts marked, never a shape that
// looks safe where it still hurts:
//
// - Flame chars a near-black coal bed with broken glowing cracks and embers.
// - Shadow spreads a deep indigo smoke smear with creeping violet haze.
// - Void tears a black well with a sharp pale torn lip and glowing veins.
// - Lightning fills the field with deep charge and a jagged hot rim; the crisp
//   white-blue bolts that cross it are real meshes from `FxArcs`.
//
// The circle that hurts is `edge`, measured here from the middle of the quad to
// its half width; `ElementZone` sets it to `2 / FOOTPRINT_SCALE` so the geometry
// and the damage agree by construction. Two rules keep the drawing honest:
//
// - coverage fades only *outside* `d == fade.x` (1.0), so the whole damaging
//   circle is marked before anything fades, and each element keeps a body
//   opacity floor across it, so no part of the circle reads empty or safe;
// - `reach` is never below `edge`, so the outline and the ink sit on or outside
//   the circle that hurts and can only overstate the hazard, never understate it.
//
// `shape` picks the silhouette — 0 a burning patch, 1 a shadow smear, 2 a torn
// void rift, 3 a storm field. `seed` gives each element its own outline,
// `seconds` drives embers, smoke, cracks and arcs, and `strength` scales the
// whole opacity (the zone fades it out near its end).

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

float fbm(vec2 p) {
	return noise(p) * .55 + noise(p * 2.03 + vec2(7.1, 3.4)) * .28 + noise(p * 4.01 - vec2(3.7, 5.2)) * .17;
}

// A thin bright filament wherever `n` crosses the middle of its range.
float ridge(float n, float sharp) {
	return pow(clamp(1.0 - abs(n * 2.0 - 1.0), 0.0, 1.0), sharp);
}

void fragment() {
	vec2 p = UV * 2. - 1.;
	float r = length(p);
	float ang = atan(p.y, p.x);
	float amp;    // how far the spill reaches past the circle that hurts
	float wag;    // the shape of that spill, 0 to 1
	if (shape < 0.5) {
		amp = .20;
		wag = noise(p * 2.3 + seed) * .65 + noise(p * 5.1 - seed) * .35;
	} else if (shape < 1.5) {
		amp = .30;
		wag = noise(p * 1.7 + seed);
	} else if (shape < 2.5) {
		amp = .24;
		wag = noise(p * 8. + seed) * .5 + noise(vec2(ang * 5. + seed, r * 2.)) * .5;
	} else {
		amp = .22;
		wag = noise(p * 3.3 + seed) * .55 + noise(vec2(ang * 8. + seed, r * 1.6)) * .45;
	}
	float reach = edge * (1. + amp * wag);
	float d = r / reach;
	float cover = 1. - smoothstep(fade.x, fade.y, d);
	// A hot lip just inside the outline, wherever the outline has reached.
	float lip = smoothstep(.80, .95, d) * (1. - smoothstep(.98, 1.04, d));
	vec3 col = ink.rgb;
	float alpha = 0.;
	if (shape < 0.5) {
		// Burning patch: near-black coal bed, broken glowing cracks, embers.
		float n1 = fbm(p * 2.8 + seed);
		float n2 = fbm(p * 6.5 - seed + vec2(0., -seconds * .3));
		float n3 = noise(p * 11. - seed + vec2(seconds * .2, -seconds * .6));
		float coals = smoothstep(.58, .85, n2) * (1. - smoothstep(.3, .92, d));
		vec3 charred = mix(ink.rgb * .96, fill.rgb * .08, n1 * .55);
		col = mix(charred, fill.rgb * .5, coals * .4);
		float crack_mask = smoothstep(.46, .78, fbm(p * 1.9 - seed + vec2(seconds * .07, 0.)));
		float crack = ridge(n3 + n1 * .25, 6.0) * crack_mask * (1. - smoothstep(.5, .95, d));
		col = mix(col, mix(fill.rgb, hot.rgb, .12), clamp(crack * (.7 + .3 * sin(seconds * 4. + seed)), 0., 1.) * .55);
		float rim_break = smoothstep(.35, .68, noise(vec2(ang * 7. + seed, seconds * .25)));
		float ember = lip * rim_break;
		col = mix(col, mix(fill.rgb, hot.rgb, .4), ember * .7);
		col = mix(col, fill.rgb * .4, (1. - smoothstep(.1, .55, d)) * .2);
		alpha = cover * clamp(.64 + .16 * coals + .2 * crack + .25 * ember, 0., 1.);
	} else if (shape < 1.5) {
		// Shadow smear: deep near-black indigo smoke, creeping violet haze.
		float n1 = fbm(p * 2.2 + seed + vec2(seconds * .04, seconds * .07));
		float n2 = noise(p * 5.6 - seed + vec2(-seconds * .1, seconds * .05));
		float swirl = ridge(n1, 1.5);
		float smoke = fbm(p * 3.3 - seed * 1.3 + vec2(-seconds * .06, seconds * .09));
		// Smoke leans grey-violet so it reads apart from the saturated void tear.
		vec3 ash = mix(fill.rgb, vec3(.46, .43, .53), .5);
		vec3 dark = mix(ink.rgb * .8, vec3(.075, .065, .11), n1);
		col = mix(dark, ash * .6, clamp(swirl * .45 + smoke * .35 + n2 * .08, 0., 1.));
		col = mix(col, ash * .72, smoke * .24);
		col = mix(col, fill.rgb * .5, (1. - smoothstep(.1, .7, d)) * .16);
		float rim = lip * (.12 + .3 * noise(vec2(ang * 7. - seed, seconds * .3)));
		col = mix(col, fill.rgb * .55, rim);
		col = mix(col, ink.rgb * .8 + fill.rgb * .12, smoothstep(.98, 1.1, d) * .5);
		alpha = cover * clamp(.68 + .12 * n1 + .08 * rim, 0., 1.);
	} else if (shape < 2.5) {
		// Void rift: black well across the whole tear, sharp pale torn lip.
		float n1 = fbm(vec2(ang * 2.4 + seed, r * 3. - seconds * .3));
		float n2 = fbm(p * 4.4 - seed + vec2(seconds * .05, -seconds * .04));
		float teeth = ridge(noise(vec2(ang * 8. + seed, r * 2.4 + seconds * .1)), 2.6);
		float well = 1. - smoothstep(.6, 1.02, d);
		vec3 abyss = mix(ink.rgb * .45, vec3(.045, .01, .08), n2);
		col = mix(abyss, fill.rgb * .32, clamp(teeth * .28 * (1. - well * .6) + n1 * .12, 0., 1.));
		float rift = ridge(noise(vec2(p.x * 1.4 + seed, p.y * 6. + n1 * 2.)), 5.0) * (1. - smoothstep(.35, .9, d)) * smoothstep(.05, .25, r);
		col = mix(col, fill.rgb * 1.05, rift * .55);
		float lip_band = smoothstep(.89, .95, d) * (1. - smoothstep(.965, 1.005, d));
		float lip_jag = .25 + .75 * ridge(noise(vec2(ang * 12. + seed, seconds * .4)), 1.9);
		col = mix(col, mix(fill.rgb * 1.3, hot.rgb, .25), lip_band * lip_jag);
		col = mix(col, ink.rgb * .9 + fill.rgb * .15, smoothstep(.98, 1.1, d) * .55);
		alpha = cover * clamp(.84 + .1 * (1. - well) + .22 * lip_band * lip_jag + .08 * teeth, 0., 1.);
	} else {
		// Storm field: a dark charged blue body with slow rolling build-up and a
		// jagged hot rim. The bold jagged bolts are real meshes from FxArcs, so
		// they stay crisp and bright on top of this deep field.
		float t = seconds;
		float flow = fbm(p * 2.2 + vec2(t * .6, -t * .4));
		float warp = fbm(p * 4.2 - vec2(t * .3, t * .45) + seed);
		vec3 deep = mix(vec3(.008, .02, .07), fill.rgb * .13, .2 + .4 * warp);
		col = mix(deep, fill.rgb * .28, smoothstep(.45, .8, flow) * .3);
		float inner = smoothstep(.55, .9, d) * (1. - smoothstep(.9, .99, d));
		col = mix(col, fill.rgb * .42, inner * .25);
		float lip_band = smoothstep(.87, .94, d) * (1. - smoothstep(.965, 1.01, d));
		float jag = .2 + .8 * ridge(noise(vec2(ang * 13. + seed, t * .8)), 1.9);
		col = mix(col, mix(fill.rgb * 1.2, hot.rgb, .72), lip_band * jag);
		float flick = .92 + .08 * sin(t * 26. + r * 18.);
		alpha = cover * clamp((.84 + .08 * warp + .08 * inner + .26 * lip_band * jag) * flick, 0., 1.);
	}
	// Never touch the quad's own edge, or its cut shows as a rectangle.
	alpha *= 1. - smoothstep(.94, 1., max(abs(p.x), abs(p.y)));
	ALBEDO = col;
	ALPHA = clamp(alpha * strength, 0., 1.);
}
