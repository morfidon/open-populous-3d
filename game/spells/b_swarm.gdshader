shader_type spatial;
// Hornets as one dark body: three knots with tails that split and close.
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled,shadows_disabled,skip_vertex_transform;
global uniform float tide_radius;
global uniform vec4 bounce;
uniform sampler2D field:filter_linear,repeat_enable;
uniform vec2 source;
uniform vec2 anchor;
uniform float reach=3.8;
uniform float now;
uniform float gain=1.;
uniform float leave=0.;
varying vec2 at;
varying flat float gold;
varying flat float dim;
float h1(float p){return fract(sin(p*127.1)*43758.5453);}
vec3 ball(vec2 p){
	vec2 ll=p/tide_radius;
	return vec3(sin(ll.x)*cos(ll.y),-sin(ll.y),cos(ll.x)*cos(ll.y));
}
float altitude(vec2 p){return max(0.,textureLod(field,p/vec2(256.,128.)+.5+.5/vec2(512.,256.),0.).r);}
vec3 bee(float i,float t){
	float a=h1(i+1.);float b=h1(i+9.1);float c=h1(i+4.7);
	float knot=mod(i,3.);
	float lag=b*b*.55;
	float tt=t-lag;
	float fly=smoothstep(0.,.75,tt);
	float open=smoothstep(.5,1.5,tt);
	float w=tt*(1.25+.22*knot)+knot*2.094;
	vec2 core=vec2(cos(w),sin(w*1.31+knot))*reach*(.30+.26*sin(tt*.9+knot*1.7))*open;
	float tight=mix(.34,.62+.28*sin(tt*1.9+knot*2.2),open)*(1.+lag*1.1);
	float s1=tt*(5.+3.*a)+a*50.;
	vec3 jit=vec3(sin(s1),sin(s1*1.37+b*9.),cos(s1*.91+c*7.))*tight*(.35+.65*c);
	vec2 q=mix(source,anchor+core,fly)+jit.xz;
	float h=altitude(q)+.75+.85*sin(PI*fly)*.9+jit.y*.62+.25*sin(tt*2.3+knot)+leave*leave*(4.+5.*a);
	return ball(q)*(tide_radius+max(.12+altitude(q),h));
}
void vertex(){
	float i=float(INSTANCE_ID);
	vec3 p=(VIEW_MATRIX*vec4(bee(i,now),1.)).xyz;
	vec3 o=(VIEW_MATRIX*vec4(bee(i,now-.022),1.)).xyz;
	vec2 d=p.xy-o.xy;
	float len=length(d);
	vec2 f=len>.0001?d/len:vec2(1.,0.);
	at=VERTEX.xy*2.;
	float w=max(.024,-p.z*.00080)*(.8+.5*h1(i+2.));
	p.xy+=f*at.x*(w*1.5+min(len*.8,w*2.2))+vec2(-f.y,f.x)*at.y*w;
	gold=step(.93,h1(i+6.))*(.4+.6*abs(sin(now*21.+i)));
	dim=gain*smoothstep(.0,.12,now-h1(i+9.1)*h1(i+9.1)*.2);
	VERTEX=p;
}
void fragment(){
	float r=dot(at,at);
	float band=step(.15,at.x)*step(at.x,.45);
	vec3 c=mix(vec3(.020,.013,.008),vec3(.62,.36,.05),max(gold*.7,band*.22));
	ALBEDO=c*(.35+.65*bounce.g);
	ALPHA=dim*(1.-smoothstep(.55,1.,r))*.95;
}
