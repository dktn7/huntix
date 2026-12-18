shader_type spatial;
uniform float centre;
uniform int district;
varying vec2 ground;
void vertex() {
	ground = (MODEL_MATRIX * vec4(VERTEX,1.)).xz - vec2(centre,5.5);
}
float hash(vec2 p) {
	vec3 q = fract(p.xyx * vec3(.1031,.1030,.0973));
	q += dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
float band(float d,float width) {
	return 1.-smoothstep(width,width+.025,abs(d));
}
void fragment() {
	vec2 p = ground;
	float wear = noise(p*.86)*.44+noise(p*4.)*.24+noise(p*18.)*.17+hash(floor(p*60.))*.15;
	float paint = smoothstep(.26,.62,wear);
	vec2 seam = abs(fract(p*.5)-.5);
	float tiles = smoothstep(.48,.5,max(seam.x,seam.y));
	vec3 base = vec3(.19,.19,.235) * (.5+.91*wear+.19*hash(floor(p*.5))-.36*tiles);
	float x = abs(p.x);
	if (district == 1) {
		float bay = mod(p.x+3.,6.)-3.;
		float lines = max(band(abs(bay)-2.8,.062)*step(1.,p.y),band(p.y-1.,.06));
		float hatch = step(.5,fract((p.x+p.y)*1.65))*band(p.y-7.7,.47);
		float tyres = band(abs(bay)-1.04,.18);
		base *= 1.-tyres*.28;
		base = mix(base,vec3(.64,.4,.13),paint*max(lines,hatch));
	} else if (district == 2) {
		float channel = band(x-6.,.73);
		base = mix(base,vec3(.025,.052,.075)+vec3(.08)*step(.52,fract(p.y*4.)),channel);
		base += vec3(.1,.27,.3)*band(abs(x-6.)-.88,.045)*paint;
		base *= vec3(.77,.92,1.);
	} else {
		vec2 d = p-vec2(0.,.5);
		float r = length(d);
		float angle = atan(d.y,d.x);
		float ring = max(band(r-5.5,.11),band(r-6.4,.06));
		float segments = band(r-5.96,.23)*step(.4,fract(angle*10.186));
		base *= .34+.66*smoothstep(1.,6.7,r+wear*1.45);
		base = mix(base,vec3(.44,.24,.12),max(segments,ring)*paint);
	}
	float end = district == 1 ? 9.6 : (district == 2 ? 7.1 : 13.1);
	float outside = smoothstep(end,end+.45,p.y);
	base = mix(base,vec3(.055,.049,.07)*(.4+wear),outside);
	ALBEDO = base;
	ROUGHNESS = .4+wear*.48;
}
