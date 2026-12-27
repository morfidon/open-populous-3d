shader_type spatial;
// Rain under a storm cloud. Thin lit streaks, stateless.
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled,shadows_disabled,skip_vertex_transform;
global uniform float tide_radius;
global uniform vec4 bounce;
uniform sampler2D field:filter_linear,repeat_enable;
uniform vec2 anchor;
uniform vec2 slant=vec2(.12,.05);
uniform float now;
uniform float reach=5.;
uniform float top=6.;
uniform float gain=0.;
uniform float flash=0.;
uniform float night=0.;
uniform vec3 tint=vec3(.62,.72,.80);
varying vec2 at;
varying flat float dim;
float h1(float p){return fract(sin(p*127.1)*43758.5453);}
vec3 ball(vec2 p){
	vec2 ll=p/tide_radius;
	return vec3(sin(ll.x)*cos(ll.y),-sin(ll.y),cos(ll.x)*cos(ll.y));
}
float altitude(vec2 p){return max(0.,textureLod(field,p/vec2(256.,128.)+.5+.5/vec2(512.,256.),0.).r);}
void vertex(){
	float i=float(INSTANCE_ID);
	float a=h1(i+1.);float b=h1(i+7.7);float c=h1(i+3.3);
	float k=fract(now*(1.55+.5*c)+a);
	float r=reach*sqrt(b);
	float th=i*2.39996;
	vec2 q=anchor+r*vec2(cos(th),sin(th));
	float g=altitude(q);
	float drop=max(1.,altitude(anchor)+top-g);
	vec2 q2=q-slant*drop*(1.-k);
	vec3 p0=ball(q2)*(tide_radius+g+drop*(1.-k));
	vec3 p1=ball(q2-slant*.55)*(tide_radius+g+drop*(1.-k)+.62+.4*c);
	vec3 e0=(VIEW_MATRIX*vec4(p0,1.)).xyz;
	vec3 e1=(VIEW_MATRIX*vec4(p1,1.)).xyz;
	vec2 ax=normalize(e1.xy-e0.xy+vec2(1e-6));
	at=VERTEX.xy*2.;
	vec3 e=mix(e0,e1,at.y*.5+.5);
	float w=max(.007,-e.z*.00055);
	e.xy+=vec2(-ax.y,ax.x)*at.x*w;
	dim=gain*(1.-smoothstep(.75,1.,b))*smoothstep(0.,.1,k);
	VERTEX=e;
}
void fragment(){
	ALBEDO=tint*(.30+.55*bounce.g)*(1.-.55*night)+vec3(.7,.8,1.2)*flash;
	ALPHA=dim*(1.-at.x*at.x)*(1.-smoothstep(.3,1.,abs(at.y)))*mix(.42,.30,night);
}
