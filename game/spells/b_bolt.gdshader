shader_type spatial;
// Tapered lightning ribbon. UV.x crosses the channel, UV.y runs along it.
render_mode unshaded,blend_add,depth_draw_never,cull_disabled,shadows_disabled,fog_disabled;
uniform float flash;
uniform float seen=1.;
void vertex(){
	vec3 eye=normalize(CAMERA_POSITION_WORLD-(MODEL_MATRIX*vec4(VERTEX,1.)).xyz);
	vec3 side=normalize(cross(NORMAL,eye));
	float far=distance(CAMERA_POSITION_WORLD,VERTEX);
	VERTEX+=side*(UV.x*max(COLOR.r,far*.0012)*(1.+3.2*COLOR.g));
}
void fragment(){
	float x=abs(UV.x);
	float core=exp2(-90.*x*x);
	float shell=exp2(-9.*x*x)*(1.-smoothstep(.6,1.,x));
	// The stroke has no beginning: it fades out of the cloud. Forks start lower.
	float shown=step(UV.y,seen)*smoothstep(0.,.18,UV.y);
	ALBEDO=vec3(1.5,1.8,2.6)*core*3.2+vec3(.30,.42,1.25)*shell*.62;
	ALPHA=clamp(flash*shown*(1.-.55*COLOR.b),0.,1.)*(core+.5*shell);
}
