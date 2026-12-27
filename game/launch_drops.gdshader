shader_type spatial;
render_mode blend_mix,cull_disabled,depth_draw_never,shadows_disabled,diffuse_lambert,specular_disabled;
// Water thrown up by a hull that runs into the sea: small round drops, lit from above.
global uniform vec4 bounce;
varying float own;
varying vec3 high;
void vertex(){own=INSTANCE_CUSTOM.x;high=normalize((MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz);}
void fragment(){
	vec2 m=UV*2.-1.;
	m.y=-m.y;
	float a=1.-smoothstep(.45,1.,length(m));
	float glint=1.-smoothstep(.05,.6,length(m-vec2(-.18,.28)));
	vec3 c=mix(vec3(.56,.82,.93),vec3(.97),.40+.60*glint);
	NORMAL=normalize((VIEW_MATRIX*vec4(high,0.)).xyz);
	ALBEDO=c*.95;
	EMISSION=c*bounce.rgb*.16;
	ROUGHNESS=1.;
	ALPHA=a*own*.80;
}
