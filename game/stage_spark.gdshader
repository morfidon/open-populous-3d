shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never;
uniform float tall=4.;
uniform float spread=.35;
uniform float gain=1.;
uniform float size=1.;
varying float life;
varying float seed;
void vertex(){
	vec4 d=INSTANCE_CUSTOM;
	life=fract(TIME*(.13+.12*d.x)+d.y);
	seed=d.z;
	float a=d.z*6.283;
	float r=spread*(.25+life*(.8+d.w));
	vec3 off=vec3(cos(a+life*2.4)*r+life*life*.55*tall*.2,life*tall*(.6+.4*d.w),sin(a+life*2.4)*r);
	vec3 at=(MODEL_MATRIX*vec4(off,1.)).xyz;
	float s=size*(.012+.014*d.x)*(1.-life*.6);
	vec3 p=at+INV_VIEW_MATRIX[0].xyz*VERTEX.x*s*2.+INV_VIEW_MATRIX[1].xyz*VERTEX.y*s*2.;
	VERTEX=(inverse(MODEL_MATRIX)*vec4(p,1.)).xyz;
}
void fragment(){
	float r=length(UV*2.-1.);
	float on=smoothstep(0.,.06,life)*(1.-smoothstep(.55,1.,life));
	float blink=.6+.4*sin(TIME*9.+seed*50.);
	ALBEDO=mix(vec3(1.,.5,.14),vec3(1.,.2,.03),life)*exp(-r*r*4.)*(1.-smoothstep(.8,1.,r))*on*blink*3.*gain;
	ALPHA=1.;
}
