shader_type spatial;
// Small flames on their way home. Each one is a head and a thinning trail.
render_mode unshaded,blend_add,depth_draw_never,cull_disabled,shadows_disabled,skip_vertex_transform,fog_disabled;
uniform float now;
varying flat vec4 tone;
varying vec2 at;
vec3 way(vec3 a,vec3 b,float k,float arc){
	float e=k*k*(3.-2.*k);
	vec3 n=normalize(mix(normalize(a),normalize(b),e)+vec3(1e-5));
	return n*(mix(length(a),length(b),e)+arc*4.*e*(1.-e)+smoothstep(0.,.12,k)*(1.-smoothstep(.9,1.,k))*.8);
}
void vertex(){
	vec3 a=MODEL_MATRIX[0].xyz;
	vec3 b=MODEL_MATRIX[1].xyz;
	vec3 s=MODEL_MATRIX[2].xyz;
	vec3 o=MODEL_MATRIX[3].xyz;
	float lag=INSTANCE_CUSTOM.x;
	float raw=(now-o.x-lag*.30)/o.y;
	float k=clamp(raw,0.,1.);
	float head=1.-step(.001,lag);
	float wait=smoothstep(-.55,-.1,(now-o.x)/o.y);
	float rest=1.-smoothstep(o.z-3.,o.z,now-o.x-o.y);
	float live=head>.5?wait*rest:step(.001,k)*step(k,.999)*(1.-lag);
	vec3 p=(VIEW_MATRIX*vec4(way(a,b,k,s.z)+normalize(b)*.0,1.)).xyz;
	at=VERTEX.xy*2.;
	float w=s.x*(1.-.75*lag)*(head>.5?1.5+.12*sin(now*13.+s.y*40.):1.);
	w=max(w,-p.z*.0013);
	p.xy+=at*w*2.2;
	VERTEX=p;
	tone=vec4(mix(vec3(1.,.70,.28),vec3(1.,.38,.08),lag)*mix(2.3,1.1,lag),live);
}
void fragment(){
	float r=dot(at,at);
	float core=exp2(-26.*r);
	float halo=exp2(-6.5*r)*(1.-smoothstep(.55,1.,r));
	ALBEDO=tone.rgb*(core*.95+halo*.10)+vec3(1.,.8,.45)*core*.12;
	ALPHA=tone.a*(core+halo*.6);
}
