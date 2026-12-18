shader_type spatial;
render_mode unshaded, depth_draw_never;
uniform float heat = 1.;
void fragment(){
	vec2 p=UV*2.-1.;
	float ash=fract(sin(dot(floor(UV*vec2(64.,154.)),vec2(3.31,17.2)))*417.9);
	float edge=abs(p.x)+sin(p.y*32.)*.05+ash*.21;
	float track=1.-smoothstep(.23,1.,edge);
	float ember=step(.86,ash)*smoothstep(.33,.62,edge);
	ALBEDO=mix(vec3(.012,.008,.013),vec3(1.,.18,.025),ember*heat);
	ALPHA=track*(1.-smoothstep(.8,1.,abs(p.y)))*.77;
}
