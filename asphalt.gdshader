shader_type spatial;
uniform sampler2D road : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 ground;
void vertex(){ ground=(MODEL_MATRIX*vec4(VERTEX,1.)).xz; }
float grain(vec2 p){
	vec3 q=fract(p.xyx*vec3(.1031,.113,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
	vec2 i=floor(p), f=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(grain(i),grain(i+vec2(1,0)),f.x),mix(grain(i+vec2(0,1)),grain(i+1.),f.x),f.y);
}
void fragment(){
	vec2 p=ground;
	float grit=grain(floor(p*62.));
	float stains=noise(p*.65)*.42+noise(p*2.3)*.3+noise(p*9.)*.18+grit*.1;
	float edge=smoothstep(2.9,5.,abs(p.y)+stains);
	float soot=smoothstep(.42,.79,stains+edge*.19);
	float wet=smoothstep(.57,.66,noise(p*vec2(.46,1.45))*.75+stains*.25);
	vec3 surface=texture(road,vec2(p.y/11.+.5,p.x/11.)).rgb;
	float wear=smoothstep(.27,.56,stains);
	surface=mix(min(surface,vec3(.07)),surface,wear);
	ALBEDO=surface*vec3(.89,.92,1.22)*(.79+grit*.27)*(1.-soot*.54-wet*.16);
	ROUGHNESS=mix(.84,.49,wet);
}
