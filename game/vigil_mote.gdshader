shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;
// Breath and light leave each person kneeling and sink into the foot of the
// stone, low, so they never cross its face. A few leave it again at the top.
uniform vec3 folk[8];
uniform int people=0;
uniform vec3 base;
uniform float girth=.7;
uniform float tall=2.;
uniform vec3 up;
uniform float clock;
uniform vec4 paint : source_color=vec4(1.,.75,.35,1.);
uniform float power=0.;
varying vec2 q;
varying float a;
float h(float p){return fract(sin(p*213.31)*12391.247);}
void vertex(){
	float i=float(INSTANCE_ID);
	float t=fract(clock*(.17+.11*h(i+3.))+h(i+9.));
	float e=t*t*(3.-2.*t);
	vec3 p;
	float size=(.022+.034*h(i+5.))*(1.-.45*t);
	float gone=smoothstep(0.,.14,t)*(1.-smoothstep(.86,1.,t));
	if(i<54.){
		int k=people>0?int(mod(i,float(people))):0;
		vec3 from=folk[k]+up*.34;
		vec3 way=from-base;
		way=normalize(way-up*dot(way,up)+vec3(.0001));
		vec3 side=cross(up,way);
		vec3 to=base+girth*normalize(way+side*(h(i+7.)-.5)*1.5)+up*(.10+.16*h(i+2.));
		p=mix(from,to,e)+up*(.24*sin(PI*t)*(.4+h(i+1.)));
		p+=side*sin(t*6.+h(i)*TAU)*.13*sin(PI*t);
	}else{
		vec3 way=normalize(cross(up,vec3(.31,.2,.93)));
		float turn=h(i+4.)*TAU+t*2.2;
		p=base+up*(tall+1.25*t)+(way*cos(turn)+cross(up,way)*sin(turn))*girth*(.42-.2*t);
		size*=.8;
		gone*=.75;
	}
	a=gone*power*(people>0?1.:0.);
	q=UV*2.-1.;
	vec4 view=VIEW_MATRIX*vec4(p,1.);
	view.xy+=q*size*3.;
	POSITION=PROJECTION_MATRIX*view;
}
void fragment(){
	float r=dot(q,q);
	ALBEDO=mix(paint.rgb,vec3(1.),exp2(-26.*r)*.7)*2.2;
	ALPHA=(exp2(-34.*r)+exp2(-5.*r)*.24)*a*(1.-smoothstep(.7,1.,r));
}
