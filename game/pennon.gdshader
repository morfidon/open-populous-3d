shader_type spatial;
// Team cloth on a pole. A fold starts at the pole, grows on its way to the
// tail and travels with the same trade wind that bends the palms. In still
// air the cloth hangs. Sunlight comes through it, seams stay dark.
render_mode cull_disabled, diffuse_burley, skip_vertex_transform;
global uniform vec4 forest_weather;
global uniform vec4 bounce;
global uniform vec4 amber_edge;
uniform vec4 climate;
#include "res://sun_scatter.gdshaderinc"
instance uniform vec4 livery=vec4(.026,.175,1.02,1.);
// pole length, cloth length, seed, bank against a hidden pole (0 or 1)
instance uniform vec4 rig=vec4(.8,1.,0.,0.);
varying float is_cloth;
varying float curve;
void vertex(){
	vec3 foot=MODEL_MATRIX[3].xyz;
	vec3 up=normalize(MODEL_MATRIX[1].xyz);
	vec3 radial=normalize(foot);
	is_cloth=COLOR.r;
	curve=.0;
	vec3 world;
	vec3 n;
	if(is_cloth<.5){
		vec3 side=normalize(MODEL_MATRIX[0].xyz);
		vec3 back=cross(side,up);
		world=foot+side*VERTEX.x+back*VERTEX.z+up*VERTEX.y*rig.x+up*(VERTEX.y>1.?(VERTEX.y-1.)*(1.-rig.x):.0);
		n=side*NORMAL.x+back*NORMAL.z+up*NORMAL.y;
	}else{
		float u=UV.x;
		float v=UV.y;
		vec3 east=normalize(vec3(radial.z,.0,-radial.x)+vec3(.00001));
		vec3 south=cross(east,radial);
		vec2 blow=length(forest_weather.zw)>.001?normalize(forest_weather.zw):vec2(.8,.6);
		vec3 wind=normalize(east*blow.x+south*blow.y);
		vec3 across=normalize(cross(up,wind));
		float t=forest_weather.x;
		float gust=.62+.24*sin(.81*t+dot(foot,vec3(.418,-.194,.266)))+.14*sin(2.3*t+rig.z*9.);
		gust=clamp(gust+.45*forest_weather.y,.25,1.25);
		float k=6.6;
		float phase=u*k-t*(4.1+2.2*gust)+rig.z*6.28+v*.55;
		float amp=.09*pow(u,.82)*mix(.55,1.,gust);
		float lateral=amp*sin(phase)+.035*u*sin(u*15.-t*11.+rig.z*3.);
		float slope=amp*k*cos(phase)+.09*sin(phase)*.8;
		// The free end sinks when the wind lets go.
		float sag=(1.05-.72*min(gust,1.))*u*u*.34;
		float reach=u*(1.-.16*u*(1.2-min(gust,1.)));
		float len=rig.y;
		float hoist=mix(rig.x*.25,rig.x-.03,livery.a);
		float half_h=.245*len*mix(1.,.80,u);
		world=foot+up*(hoist-.245*len-sag*len+v*half_h)+wind*(reach*len+.02)+across*lateral*len;
		n=normalize(across-wind*slope);
		curve=slope;
	}
	VERTEX=(VIEW_MATRIX*vec4(world,1.)).xyz;
	NORMAL=normalize(mat3(VIEW_MATRIX)*n);
}
void fragment(){
	if(is_cloth<.5){
		ALBEDO=COLOR.g>.5?vec3(.86,.58,.17):vec3(.17,.095,.05);
		METALLIC=.0;
		ROUGHNESS=.6;
	}else{
		vec2 p=vec2(UV.x,UV.y);
		// Swallow tail.
		if(p.x>1.-.24*(1.-abs(p.y)))discard;
		vec3 dye=livery.rgb;
		float edge=min(1.-abs(p.y),(1.-.24*(1.-abs(p.y))-p.x)*2.2);
		float aa=max(.004,fwidth(edge));
		float hem=1.-smoothstep(.13-aa,.13+aa,edge);
		vec2 q=(p-vec2(.33,.0))*vec2(2.05,1.);
		float r=length(q);
		float ra=max(.004,fwidth(r));
		float disc=1.-smoothstep(.24-ra,.24+ra,r);
		float ring=smoothstep(.36-ra,.36+ra,r)*(1.-smoothstep(.47-ra,.47+ra,r));
		float flax=max(hem,max(disc,ring));
		vec3 cream=vec3(.66,.49,.27);
		float weave=.94+.06*sin(p.x*260.)*sin(p.y*120.)*(1.-smoothstep(.001,.006,fwidth(p.x)));
		float seam=1.-.35*(1.-smoothstep(.012,.03,abs(p.x-.09)))-.22*(1.-smoothstep(.01,.03,abs(edge-.13)));
		vec3 cloth=mix(dye*.86,cream,flax)*weave*seam;
		cloth*=1.-.20*clamp(curve*.8,-1.,1.);
		vec3 n=FRONT_FACING?NORMAL:-NORMAL;
		NORMAL=n;
		ALBEDO=cloth*.80;
		BACKLIGHT=cloth*vec3(.40,.35,.30);
		ROUGHNESS=.92;
		SPECULAR=.08;
		EMISSION=cloth*bounce.rgb*.10+dye*(1.-flax)*(.02+.05*climate.x);
		EMISSION+=sun_wrap(n,VIEW,cloth,amber_edge,.9,.7)*.34;
	}
}
