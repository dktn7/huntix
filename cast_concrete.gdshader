shader_type spatial;
uniform vec3 stone : source_color;
varying vec3 p;
void vertex(){
	p = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float grit(vec2 q){
	vec3 v = fract(q.xyx*vec3(.1031,.1030,.0973));
	v += dot(v,v.yzx+33.33);
	return fract((v.x+v.y)*v.z);
}
float weather(vec2 q){
	vec2 f = smoothstep(vec2(0.),vec2(1.),fract(q));
	vec2 i = floor(q);
	return mix(mix(grit(i),grit(i+vec2(1,0)),f.x),mix(grit(i+vec2(0,1)),grit(i+1.),f.x),f.y);
}
void fragment(){
	vec3 n = abs((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
	vec2 uv = vec2(p.x+p.z*n.x,p.y+p.z*n.y);
	float soot = weather(uv*1.2)*.56+weather(uv*6.)*.3+weather(uv*23.)*.14;
	float streak = weather(uv*vec2(14.,.72));
	vec2 line = abs(fract(uv*vec2(.55,1.)+.33)-.5);
	float joint = smoothstep(.47,.5,max(line.x,line.y));
	float patina = .21+.44*soot+.29*streak+.21*grit(floor(uv*60.))-.3*joint;
	ALBEDO = stone*patina*mix(.48,1.,smoothstep(.1,1.15,p.y));
	ROUGHNESS = .91;
}
