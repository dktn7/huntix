shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

// All flame cards share this clock, which stops with the district.
uniform float seconds;
uniform float strength = 1.0;
varying float seed;
void vertex() {
	seed = MODEL_MATRIX[3].x * 1.73 + MODEL_MATRIX[3].z;
}
float hash(vec2 p) {
	vec3 v = fract(p.xyx * vec3(.1031,.1030,.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),
		mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);
}
void fragment() {
	float t = seconds * (1.6 + .32*sin(seed));
	float h = 1.0-UV.y;
	float x = UV.x-.5 + h*(.105 + .065*sin(seed+2.4*t-5.*h));
	vec2 p = vec2(x*8.4+seed, h*3.3-t);
	float bend = noise(p*1.3 + vec2(0.,t*.36))-.5;
	p.x += bend*(.4+h*1.7);
	float n = noise(p)*.51 + noise(p*2.6)*.31 + noise(p*6.3)*.18;
	float fuel = .49 + (n-.5)*1.55 - h*.87 - pow(abs(x)*2.,2.)*.76;
	float edge = smoothstep(.0,.08,h)*smoothstep(.0,.12,UV.x)*smoothstep(.0,.12,1.-UV.x)*(1.-smoothstep(.77,1.,h));
	float flame = smoothstep(-.025,.035,fuel);
	vec3 fire = mix(vec3(.92,.14,.012), vec3(1.,.49,.045), smoothstep(.02,.19,fuel));
	fire = mix(fire,vec3(1.,.91,.48),smoothstep(.2,.43,fuel));
	fire = mix(fire,vec3(1.,.99,.86),smoothstep(.49,.63,fuel));
	float halo = max(0.,1.-length(vec2(x*1.92,h-.19)))*.55;
	ALBEDO = mix(vec3(1.,.24,.015),fire,flame);
	ALPHA = strength*edge*max(halo,flame*.97);
}
