shader_type spatial;
// Healing: small leaves of gold light climb the body once and go out above
// the shoulders. No flare, no lamp. One mesh of cards, one draw per patient.
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled, skip_vertex_transform;
instance uniform vec2 stage;
varying vec2 leaf;
varying float glow;
varying float gold;
float h(float p){return fract(sin(p*127.1+1.3)*43758.55);}
void vertex(){
	float i=VERTEX.z;
	float a=h(i);
	float b=h(i+21.);
	float c=h(i+43.);
	float t=clamp((stage.x-.42*a)/(.46+.12*b),.0,1.);
	float ease=t*(2.-t);
	float angle=TAU*(i*.381966+.55*ease)+stage.y;
	float ring=(.15+.05*c)*(1.-.45*t*t);
	vec3 foot=vec3(cos(angle)*ring,.06+.60*ease+.05*c,sin(angle)*ring);
	vec3 eye=(MODELVIEW_MATRIX*vec4(foot,1.)).xyz;
	float px=length(eye)*.00079;
	float size=max(.028+.018*b,px*3.)*sin(3.14159*min(1.,t*1.04));
	float lean=1.2*sin(angle*1.7+c*6.)+.4;
	vec2 q=VERTEX.xy*vec2(.46,1.);
	q=mat2(vec2(cos(lean),sin(lean)),vec2(-sin(lean),cos(lean)))*q;
	VERTEX=eye+vec3(q*size,.0);
	leaf=UV*2.-1.;
	glow=smoothstep(.0,.14,t)*(1.-smoothstep(.55,1.,t));
	gold=b;
}
void fragment(){
	// Two arcs meet in a point at both ends.
	float w=1.-leaf.y*leaf.y;
	float shape=1.-smoothstep(w*.55,w+.001,abs(leaf.x));
	float vein=exp2(-22.*leaf.x*leaf.x)*w;
	vec3 tone=mix(vec3(.20,.80,.24),vec3(.86,.86,.30),gold*gold);
	ALBEDO=tone*.95+vec3(.42,.38,.2)*vein;
	ALPHA=shape*glow*.78;
}
