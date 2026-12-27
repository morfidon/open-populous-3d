shader_type spatial;
// Grey curtains of distant rain hanging from a cloud base.
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled,shadows_disabled,skip_vertex_transform;
global uniform float tide_radius;
global uniform vec4 bounce;
uniform sampler2D field:filter_linear,repeat_enable;
uniform sampler2D foam_map:filter_linear_mipmap,repeat_enable;
uniform sampler2D depth_map:hint_depth_texture,filter_nearest,repeat_disable;
uniform vec2 anchor;
uniform float now;
uniform float reach=5.;
uniform float top=6.;
uniform float gain=0.;
uniform float flash=0.;
uniform float night=0.;
varying vec2 at;
varying float rim;
vec3 ball(vec2 p){
	vec2 ll=p/tide_radius;
	return vec3(sin(ll.x)*cos(ll.y),-sin(ll.y),cos(ll.x)*cos(ll.y));
}
float altitude(vec2 p){return max(0.,textureLod(field,p/vec2(256.,128.)+.5+.5/vec2(512.,256.),0.).r);}
void vertex(){
	float ang=VERTEX.x*TAU;
	float y=VERTEX.y;
	float r=reach*(.62+.38*VERTEX.z)*mix(.86,1.,y);
	vec2 q=anchor+r*vec2(cos(ang),sin(ang));
	float g=altitude(q);
	vec3 up=ball(q);
	vec3 p=up*(tide_radius+mix(g,altitude(anchor)+top,y));
	at=vec2(VERTEX.x*6.+VERTEX.z*.37,y);
	vec3 out0=normalize(p-ball(anchor)*dot(p,ball(anchor)));
	vec3 eye=normalize(CAMERA_POSITION_WORLD-p);
	rim=abs(dot(out0,eye));
	VERTEX=(VIEW_MATRIX*vec4(p,1.)).xyz;
}
void fragment(){
	float s=texture(foam_map,vec2(at.x*.5,at.y*.06+now*.35)).b;
	float s2=texture(foam_map,vec2(at.x*1.3+.4,at.y*.10+now*.62)).b;
	float d=textureLod(depth_map,SCREEN_UV,0.).x;
	vec4 b=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,d,1.);
	float gap=VERTEX.z-b.z/max(.000001,b.w);
	float body=smoothstep(.35,.8,s*.6+s2*.5);
	ALBEDO=vec3(.20,.24,.28)*(.10+.90*bounce.g)*(1.-.62*night)+vec3(.30,.36,.50)*flash*.6;
	ALPHA=gain*(.07+.30*body)*smoothstep(.10,.85,rim)*smoothstep(0.,.45,at.y)*smoothstep(0.,1.6,gap)*(1.-smoothstep(.62,.95,at.y));
	if(ALPHA<.004)discard;
}
