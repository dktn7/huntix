shader_type spatial;
varying vec2 ground;

void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
}

float grain(vec2 p) {
	vec3 v = fract(p.xyx * vec3(.1031,.1030,.0973));
	v += dot(v, v.yzx + 33.33);
	return fract((v.x + v.y) * v.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
	return mix(mix(grain(i),grain(i+vec2(1,0)),f.x),
		mix(grain(i+vec2(0,1)),grain(i+vec2(1,1)),f.x),f.y);
}

void fragment() {
	vec2 p = ground - vec2(0,5.55);
	float tile = grain(floor(p*.5));
	float wear = noise(p*.76)*.35 + noise(p*3.)*.19 + noise(p*13.)*.1;
	float stain = smoothstep(.20,.52,wear);
	vec2 edge = abs(fract(p*.5)-.5);
	float seam = smoothstep(.452,.50,max(edge.x,edge.y));
	ALBEDO = vec3(.265,.274,.355) * (.51+.24*tile+.39*stain-.19*seam+.14*grain(floor(p*55.)));
	ROUGHNESS = .45+.43*stain;
}
