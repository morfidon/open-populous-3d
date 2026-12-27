shader_type spatial;
// Embers, droplets and motes. Ballistic, stretched along the path on screen.
render_mode unshaded,blend_add,depth_draw_never,cull_disabled,shadows_disabled,skip_vertex_transform,fog_disabled;
global uniform float tide_radius;
uniform float now;
uniform float gain=1.;
uniform vec2 drift=vec2(0.);
varying flat vec4 tone;
varying vec2 at;
vec3 ball(vec2 p){
	vec2 ll=p/tide_radius;
	return vec3(sin(ll.x)*cos(ll.y),-sin(ll.y),cos(ll.x)*cos(ll.y));
}
vec3 path(vec3 p,vec3 v,float drag,float g,float t,float seed){
	float slow=drag>.001?(1.-exp(-drag*t))/drag:t;
	vec2 waft=.16*vec2(sin(t*3.1+seed*40.),cos(t*2.7+seed*71.))*smoothstep(.2,1.4,t)*step(g,3.);
	vec2 q=p.xz+v.xz*slow+waft+drift*now;
	return ball(q)*(tide_radius+p.y+v.y*slow-.5*g*t*t);
}
void vertex(){
	vec3 p=MODEL_MATRIX[0].xyz;
	vec3 v=MODEL_MATRIX[1].xyz;
	vec3 s=MODEL_MATRIX[2].xyz;
	vec3 o=MODEL_MATRIX[3].xyz;
	float age=now-o.x;
	float u=age/max(o.y,.001);
	if(u<=0. || u>=1. || gain<.002){
		VERTEX=vec3(0.,0.,1.);
		tone=vec4(0.);
	}else{
		vec3 a=(VIEW_MATRIX*vec4(path(p,v,o.z,s.z,age,INSTANCE_CUSTOM.x),1.)).xyz;
		vec3 b=(VIEW_MATRIX*vec4(path(p,v,o.z,s.z,age-.02,INSTANCE_CUSTOM.x),1.)).xyz;
		vec2 move=a.xy-b.xy;
		float speed=length(move);
		vec2 fwd=speed>.00005?move/speed:vec2(0.,1.);
		at=VERTEX.xy*2.;
		// Never thinner than a pixel and a half at the globe distance.
		float w=max(s.x*(1.-.55*u),-a.z*.0011);
		float tail=min(speed*50.*s.y,w*6.);
		a.xy+=vec2(-fwd.y,fwd.x)*at.x*w+fwd*(at.y*w+tail*min(0.,at.y));
		float flick=.72+.28*sin(age*23.+INSTANCE_CUSTOM.x*90.);
		vec3 cool=mix(COLOR.rgb,COLOR.rgb*vec3(.8,.3,.12),INSTANCE_CUSTOM.y*u);
		tone=vec4(cool*INSTANCE_CUSTOM.z*flick,COLOR.a*gain*smoothstep(0.,.06,u)*(1.-smoothstep(.45,1.,u)));
		tone.a*=clamp(s.x/w,.25,1.);
		VERTEX=a;
	}
}
void fragment(){
	float r=dot(at*vec2(1.,1.),at*vec2(1.,at.y<0.?1.:1.));
	float glow=exp2(-6.*at.x*at.x-(at.y>0.?6.:2.)*at.y*at.y)*(1.-smoothstep(.6,1.,max(abs(at.x),abs(at.y))));
	ALBEDO=tone.rgb*(.7+1.5*glow*glow);
	ALPHA=tone.a*glow;
}
