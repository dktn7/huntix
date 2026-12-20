shader_type spatial;
uniform sampler2D paint : source_color, hint_default_white;
uniform sampler2D lamps : source_color, hint_default_black;
uniform vec3 tint : source_color;
uniform float damage = 1.0;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float hash(vec2 p) {
	vec3 v = fract(p.xyx*vec3(.1031,.1030,.0973));
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}

float grime(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash(cell),hash(cell+vec2(1,0)),f.x),
		mix(hash(cell+vec2(0,1)),hash(cell+vec2(1,1)),f.x),f.y);
}

void fragment() {
	vec2 p = world.xy + world.z*vec2(.31,.18);
	float dust = grime(p*1.6)*.51+grime(p*6.)*.29+grime(p*25.)*.2;
	float runs = grime(p*vec2(7.,.8));
	float scorch = smoothstep(.48,.81,dust+.17*runs+.15*cos(p.x*2.4)) * damage;
	float edge = smoothstep(.0,.7,world.y);
	vec3 base = texture(paint,UV).rgb;
	ALBEDO = mix(base*tint,vec3(.024,.016,.027),scorch*.85)*(.55+.45*edge);
	EMISSION = texture(lamps,UV).rgb*tint*.42*(1.-scorch);
	// Warm skylight on exposed masonry, strongest toward containment.
	vec3 n = normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
	float rim = max(dot(n,normalize(vec3(.85,.58,.24))),0.);
	float sky = smoothstep(.7,5.,world.y)*(.32+.68*smoothstep(0.,120.,world.x));
	EMISSION += vec3(.36,.092,.028)*sky*(.14+rim)*(.45+dust)*(1.-scorch*.55);
	ROUGHNESS = .85;
}
