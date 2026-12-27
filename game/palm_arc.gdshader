shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add, skip_vertex_transform;
uniform sampler2D depth_map : hint_depth_texture,filter_nearest,repeat_disable;
instance uniform vec4 flame;
instance uniform vec4 end_lift;
instance uniform vec4 flight;
varying vec4 flux;
varying vec3 shape;

float hash(float n){return fract(sin(n*43.626+.937)*18743.82);}
float tangent_height(float f){
	float u=4.*f*(1.-f);
	return 4.*(1.-2.*f)*(1.48-.96*u)*end_lift.w;
}
vec3 arc(vec3 start,float f){
	vec3 p=mix(start,end_lift.xyz,f);
	float u=4.*f*(1.-f);
	return p+normalize(p)*(u*(1.48-.48*u)*end_lift.w);
}

void vertex(){
	vec3 start=MODEL_MATRIX[3].xyz;
	float t=flight.x;
	float after=flight.y;
	vec3 head=arc(start,t);
	vec3 dir=end_lift.xyz-start;
	vec3 axis=normalize(dir+normalize(head)*tangent_height(t)+vec3(.00001));
	vec3 up=normalize(head);
	vec3 side=normalize(cross(dir,up)+vec3(.00001,.00001,.0));
	vec2 facing=(VIEW_MATRIX*vec4(axis,.0)).xy;
	float seen=length(facing);
	facing=seen>.0001?facing/seen:vec2(1.,.0);
	vec2 across=vec2(-facing.y,facing.x);

	// Each cast reuses a single 206-triangle surface. Two tapered paths
	// are followed by 15 camera-facing quads, all in this same draw.
	float j=VERTEX.z;
	vec2 xy=VERTEX.xy;
	float age=t*flight.w+min(after,.052);
	float growth=smoothstep(.0,.087,t);
	float length0=min(t,flame.w)*(1.-smoothstep(.0,.119,after));
	float fall=smoothstep(.0,.09,after);
	float energy=.0;
	vec3 ink=flame.rgb;
	vec3 p=head;
	vec2 offset=vec2(.0);
	if(j<1.5){
		float x=xy.x;
		float y=xy.y;
		float f=t-x*length0;
		p=arc(start,f);
		float turn=j*PI+x*6.3+age*22.;
		float winding=sin(x*PI)*(.084+.041*x)*growth;
		p+=winding*(side*cos(turn)+up*sin(turn));
		float width=(.097-.028*j)*(1.-.86*x*x);
		vec3 tangent=dir+normalize(p)*tangent_height(f);
		vec2 trail=(VIEW_MATRIX*vec4(tangent,.0)).xy;
		vec2 n=length(trail)>.0001?normalize(vec2(-trail.y,trail.x)):across;
		offset=n*(y*width);
		energy=(.94-.36*j)*(1.-smoothstep(.02,1.,x))*(1.-fall);
		ink=mix(ink,vec3(1.,.96,.79),.19*(1.-x));
		shape=vec3(y,x,.0);
	}else if(j<2.5){
		// Elongated tip, with its point at the solved position. Even
		// on short casts the streak cannot grow beyond the caster.
		float r=min(.32,t*length(dir)*.42);
		float along=(xy.x-.82)*r*(.46+.54*seen);
		offset=facing*along+across*(xy.y*.116);
		energy=1.2*(1.-smoothstep(.0,.057,after));
		shape=vec3(xy,1.);
	}else if(j<3.5){
		float radius=.429+.22*fall;
		offset=xy*radius;
		p+=up*.047*fall;
		energy=.56+.25*smoothstep(.84,1.,t)-.24*fall;
		shape=vec3(xy,1.);
	}else{
		float a=hash(j);
		float b=hash(j*1.27+.41);
		float k=.035+.965*a;
		float turn=j*2.39996323+14.28*age;
		float radius=(.034+.179*k)*growth;
		p=arc(start,t-length0*k);
		vec3 spark=side*cos(turn)+up*sin(turn);
		p+=spark*radius;
		// The last sparks drift outward at the foot of the spell.
		// Their light blends with the target's own impact.
		float d=min(after,.197);
		vec3 along=normalize(cross(up,side));
		p+=d*((side*cos(turn)+along*sin(turn))*(1.15+1.57*b)+up*(1.2+b-7.5*d));
		offset=xy*(.036+.035*b);
		energy=(.48+.38*b)*(1.-.67*k+.32*fall);
		shape=vec3(xy,2.);
	}
	vec3 where=(VIEW_MATRIX*vec4(p,1.)).xyz;
	where.xy+=offset;
	VERTEX=where;
	flux=vec4(ink,flight.z*growth*energy);
}
void fragment(){
	float depth=textureLod(depth_map,SCREEN_UV,.0).x;
	vec4 proj=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float meet=smoothstep(.0,.041,VERTEX.z-proj.z/max(.000001,proj.w));
	float d=shape.z<.5?shape.x*shape.x:dot(shape.xy,shape.xy);
	float edge=1.-smoothstep(.57,.999,d);
	float core=exp2(-d*(shape.z<.5?42.:(shape.z<1.5?28.:13.)));
	float halo=exp2(-4.23*d);
	ALBEDO=flux.rgb*(1.84*core+.94*halo)+vec3(.79,.76,.61)*core;
	ALPHA=flux.a*edge*meet;
}
