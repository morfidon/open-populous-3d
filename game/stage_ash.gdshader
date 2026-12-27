shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
// Ash that falls like snow and is not snow. INSTANCE_CUSTOM is four seeds.
uniform float age=0.;
uniform float grown=1.;
uniform float high=4.5;
uniform vec3 tint:source_color=vec3(.62,.58,.56);
varying float show;
varying float turn;
void vertex(){
	vec4 d=INSTANCE_CUSTOM;
	float life=fract(age*(.045+.035*d.x)+d.y);
	vec3 off=vec3(sin(age*(.5+.7*d.z)+d.w*40.)*.22+life*.9,(1.-life)*high,cos(age*(.4+.5*d.w)+d.z*37.)*.22+life*.35);
	vec3 at=(MODEL_MATRIX*vec4(off,1.)).xyz;
	float far=length(at-CAMERA_POSITION_WORLD);
	float s=.009+.012*d.x;
	float a=age*(.8+d.z)+d.w*6.283;
	vec2 q=vec2(VERTEX.x*cos(a)-VERTEX.y*sin(a)*.55,VERTEX.x*sin(a)+VERTEX.y*cos(a)*.55)*s*2.;
	vec3 p=at+INV_VIEW_MATRIX[0].xyz*q.x+INV_VIEW_MATRIX[1].xyz*q.y;
	VERTEX=(inverse(MODEL_MATRIX)*vec4(p,1.)).xyz;
	show=smoothstep(0.,.08,life)*(1.-smoothstep(.93,1.,life))*smoothstep(.5,1.3,far)*step(d.w,grown);
	turn=.7+.3*sin(a*2.);
}
void fragment(){
	float r=length(UV*2.-1.);
	ALBEDO=tint*turn;
	ALPHA=(1.-smoothstep(.45,1.,r))*show*.8;
}
