shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled,shadows_disabled;
uniform float gain=0.;
void fragment(){
	// Farther from the shell the square is wider and softer.
	float far=UV.y;
	float w=.17+.24*far;
	float soft=.02+.10*far;
	float x=abs(UV.x-.5);
	float on=(1.-smoothstep(w-soft,w+soft,x))*smoothstep(.04,.14,far)*(1.-smoothstep(.62,.98,far));
	on*=1.-.6*(1.-smoothstep(.012,.03+.03*far,x));
	on*=1.-.5*(1.-smoothstep(.02,.06,abs(far-.46)));
	ALBEDO=vec3(1.,.56,.20)*on*gain*(.62-.3*far);
	ALPHA=1.;
}
