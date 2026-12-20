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
	// Travertine bands follow the walk from the road to the station stairs.
	float path = min(abs(ground.y-12.), min(max(abs(ground.x+5.),ground.y-12.),
		max(abs(ground.x),12.-ground.y)));
	path = min(path,max(abs(abs(ground.x)-12.65),ground.y-12.));
	float walk = 1.-smoothstep(1.62,1.67,path);
	float border = 1.-smoothstep(.04,.075,abs(path-1.77));
	vec2 joint = p*vec2(.77,1.37);
	joint.x += .5*mod(floor(joint.y),2.);
	float tile = grain(floor(joint));
	vec2 dist = abs(fract(joint)-.5);
	float seam = smoothstep(.464,.5,max(dist.x,dist.y));
	float wear = noise(p*.72)*.5+noise(p*3.)*.32+noise(p*13.)*.18;
	float wall = smoothstep(13.5,16.6,abs(ground.x));
	float shade = smoothstep(7.9,10.,abs(ground.x))*(1.-smoothstep(7.45,9.8,ground.y));
	float base = length((ground-vec2(-14.,12.))*vec2(.7,1.));
	float ao = 1.-.45*wall-.38*shade-.45*(1.-smoothstep(.26,1.,base));
	vec3 stone = mix(vec3(.14,.147,.19),vec3(.26,.236,.23),walk);
	stone = mix(stone,vec3(.49,.33,.18),border);
	ALBEDO = stone*ao*(.28+.23*tile+.77*wear-.26*seam+.13*grain(floor(p*60.)));
	ROUGHNESS = .48+.42*wear;
}
