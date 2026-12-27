shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add, skip_vertex_transform;
uniform int shape=0;
uniform float time=0.;
uniform float fade=1.;
uniform vec3 tint:source_color=vec3(1.);
uniform sampler2D depth_map:hint_depth_texture,filter_nearest,repeat_disable;
varying vec4 light;
varying vec3 along;
float pick(float x){return fract(sin(x*103.81)*8399.47);}
void vertex(){
	float id=float(INSTANCE_ID);
	float t=time;
	bool charm=shape==1;
	float length0=charm?24.:16.;
	float strands=charm?2.:4.;
	vec2 st=VERTEX.xy*2.;
	vec3 origin=vec3(0.);
	vec3 col=tint;
	float energy;
	float size=.0;
	if(id<strands*length0){
		// Adjacent segments share both vertices along their join. The
		// curves orbit the target in its own frame, never in screen space.
		float lane=floor(id/length0);
		float u=(mod(id,length0)+VERTEX.y+.5)/length0;
		float rate=charm?1.77:2.86;
		float a=t*rate+lane*TAU/strands+u*(charm?5.39:3.87);
		float plume=smoothstep(.15,.83,cos(t*5.-u*10.+lane));
		float bulge=sin(PI*u);
		float r=charm?.29-.149*u+.038*sin(u*8.21+t*3.):.868-.66*bulge;
		float width=charm?.057:.156;
		float h=charm?.09+.96*u:.07+2.42*u;
		r+=st.x*width;
		origin=vec3(r*cos(a),h+.52*st.x*width,r*sin(a));
		energy=bulge*(charm?.29:.393)*(.71+.79*plume);
		along=vec3(st.x,.0,.0);
		col=mix(tint,charm?vec3(.69,.049,1.):vec3(.039,.73,1.),u);
	}else{
		float p=pick(id+.5);
		float k=fract(p+t*(charm?.74:1.04)+pick(id+2.)*.19);
		float r=charm?.152+.129*(1.-k):.091+.92*pick(id+12.4)*abs(2.*k-1.);
		float a=id*2.39996323+t*(charm?2.36:3.27);
		origin=vec3(cos(a)*r,(charm?.93:2.38)*k+.09,sin(a)*r);
		size=(charm?.052:.074)*(.66+.76*pick(id+6.78));
		energy=sin(PI*k)*(.51+.27*p);
		along=vec3(st,1.);
	}
	vec3 where=(MODELVIEW_MATRIX*vec4(origin,1.)).xyz;
	where.xy+=st*size*vec2(.78,1.12);
	VERTEX=where;
	light=vec4(col,energy*fade);
}
void fragment(){
	float depth=textureLod(depth_map,SCREEN_UV,0.).x;
	vec4 proj=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float meet=smoothstep(.0,.041,VERTEX.z-proj.z/max(.000001,proj.w));
	float d=dot(along.xy,along.xy);
	float hot=exp2(-mix(52.,15.,along.z)*d);
	float halo=exp2(-4.68*d);
	ALBEDO=light.rgb*(1.93*hot+.74*halo)+vec3(.86*hot);
	ALPHA=light.a*meet*(1.-smoothstep(.62,1.,d));
}
