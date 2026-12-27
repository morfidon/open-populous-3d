shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
// Windows and lamps far away. INSTANCE_CUSTOM: r second it is lit, g size, b seed.
uniform float age=0.;
uniform float gain=1.;
uniform vec3 tint=vec3(1.,.58,.2);
varying float on;
varying float seed;
void vertex(){
	vec4 d=INSTANCE_CUSTOM;
	seed=d.b;
	on=smoothstep(0.,1.1,age-d.r)*(.9+.1*sin(TIME*(2.+3.*seed)+seed*40.));
	vec3 at=MODEL_MATRIX[3].xyz;
	float far=length(at-CAMERA_POSITION_WORLD);
	float s=d.g*(.75+.02*far);
	vec3 p=at+(INV_VIEW_MATRIX[0].xyz*VERTEX.x+INV_VIEW_MATRIX[1].xyz*VERTEX.y)*s*2.;
	VERTEX=(inverse(MODEL_MATRIX)*vec4(p,1.)).xyz;
}
void fragment(){
	vec2 q=abs(UV*2.-1.);
	float r=length(q);
	// A small square pane with a soft halo round it.
	float pane=1.-smoothstep(.1,.16,max(q.x,q.y*.8));
	float halo=exp(-r*r*7.)*(1.-smoothstep(.7,1.,r));
	ALBEDO=(vec3(1.,.8,.5)*pane*1.7+tint*halo*.75)*on*gain;
	ALPHA=1.;
}
