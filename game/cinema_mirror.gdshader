shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, skip_vertex_transform, shadows_disabled, fog_disabled;
// The long broken light each lantern lays on the water. The mirror point is
// solved on the curved sea, so far lights sit correctly on the horizon.
#include "res://cinema_rise.gdshaderinc"
uniform float radius=40.7;
uniform sampler2D field:filter_linear,repeat_enable;
varying vec2 q;
varying vec3 at0;
varying float power;
varying float hue;
varying float seed;
varying float span;
varying float above;
void vertex(){
	float t;
	float lit;
	vec3 L=lantern_at(MODEL_MATRIX,INSTANCE_CUSTOM,lit,t);
	vec3 C=CAMERA_POSITION_WORLD;
	float R=radius+.02;
	vec3 c=normalize(C);
	vec3 l=normalize(L);
	float arc=acos(clamp(dot(c,l),-1.,1.));
	vec3 side=normalize(l-c*dot(c,l)+vec3(1e-6));
	float lo=0.;
	float hi=arc;
	for(int i=0;i<9;i++){
		float m=(lo+hi)*.5;
		vec3 n=c*cos(m)+side*sin(m);
		float a=dot(n,normalize(C-n*R));
		float b=dot(n,normalize(L-n*R));
		if(a>b)lo=m;
		else hi=m;
	}
	float m=(lo+hi)*.5;
	vec3 n=c*cos(m)+side*sin(m);
	vec3 P=n*R;
	vec3 along=side*cos(m)-c*sin(m);
	vec3 wide=normalize(cross(n,along));
	float d=length(C-P);
	float graze=max(.02,dot(n,normalize(C-P)));
	span=clamp(.05*d/graze,.18,.42*d);
	float w=.026*d+.07*INSTANCE_CUSTOM.z;
	vec3 world=P+along*UV.y*span+wide*UV.x*w;
	world=normalize(world)*R;
	// Keep clear of the live swell without moving on screen.
	vec3 v=(VIEW_MATRIX*vec4(world,1.)).xyz;
	v*=1.-min(.4,.3/max(.4,length(v)));
	float up=length(L)-R;
	power=lit*lantern_heat(INSTANCE_CUSTOM,t)*mix(1.,.12,graze)*(1.-smoothstep(9.,26.,up)*.82)*step(.03,dot(n,normalize(L-P)));
	// Looked at from above the crests of all lanterns lined up in rings
	// round the lens, like wood grain: there the light lies calm and faint.
	above=smoothstep(.3,.62,graze);
	power*=mix(1.,.4,above);
	at0=world;
	q=UV;
	hue=INSTANCE_CUSTOM.w;
	seed=INSTANCE_CUSTOM.y;
	VERTEX=v;
}
void fragment(){
	vec3 n=normalize(at0);
	vec2 m=vec2(atan(n.x,n.z),-asin(clamp(n.y,-1.,1.)))*radius;
	float land=textureLod(field,(m+.25)/vec2(256.,128.)+.5,0.).r;
	float sea=1.-smoothstep(-.14,-.02,land);
	float s=seed*50.;
	float k=q.y*span;
	// Each crest throws its own flake of light, tighter in the middle.
	float a=sin(k*13.+TIME*2.3+s+3.*sin(q.x*2.+TIME*.7));
	float b=sin(k*29.-TIME*3.4+s*2.3+2.*sin(q.x*3.1-TIME));
	float flakes=mix(smoothstep(-.35,.9,a*.62+b*.5),.4,above);
	float wander=(.34*sin(k*6.1+TIME*1.6+s)+.17*sin(k*14.7-TIME*2.6))*(1.-above);
	float body=exp2(-5.2*(q.x-wander*.5)*(q.x-wander*.5))*exp2(-3.4*q.y*q.y)*(1.-smoothstep(.75,1.,abs(q.y)))*(1.-smoothstep(.7,1.,abs(q.x)));
	vec3 amber=mix(vec3(1.,.3,.05),vec3(1.,.5,.13),hue);
	ALBEDO=amber*body*(.16+.95*flakes)*power*sea*.52;
}
