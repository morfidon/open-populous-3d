shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back, shadows_disabled, fog_disabled;

global uniform float tide_radius;
uniform sampler2D currents : repeat_enable, filter_linear_mipmap;
uniform sampler2D shore_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 air; // elapsed, humidity, rain, lift
uniform vec3 tint;
uniform vec3 sunward;
varying vec3 entry;
varying flat vec3 eye;
varying flat vec3 extents;
varying flat vec4 stream;
varying flat vec4 mist_light;

void vertex() {
	// Inverse of the orthogonal (independently scaled) instance transform.
	// Keep the full ray in unit-sphere coordinates until sampling the air.
	mat3 axes=mat3(MODEL_MATRIX);
	vec3 centre=MODEL_MATRIX[3].xyz;
	vec3 delta=CAMERA_POSITION_WORLD-centre;
	extents=vec3(length(axes[0]),length(axes[1]),length(axes[2]));
	eye=transpose(axes)*delta/(extents*extents);
	entry=VERTEX;
	float distance_to_eye=max(.001,length(delta));
	vec3 viewward=delta/distance_to_eye;
	vec3 shore_up=axes[1]/extents.y;
	// Never fill the lens, nor render the back of the planet through the sea.
	float fade=smoothstep(7.7,12.,distance_to_eye)*(1.-smoothstep(38.,52.,distance_to_eye));
	fade*=smoothstep(-.075,.125,dot(viewward,shore_up));
	float phase=INSTANCE_CUSTOM.x*TAU;
	float tide=sin(air.x*(.044+.011*INSTANCE_CUSTOM.y)+phase);
	fade*=air.y*(.15+.85*smoothstep(-.89,.69,tide));
	vec2 seed=INSTANCE_CUSTOM.xz;
	vec2 advection=vec2(-.0038-.0015*seed.y,.0012);
	stream=vec4(seed+advection*air.x,.5+.18*sin(air.x*.169+phase),INSTANCE_CUSTOM.y);
	float rim=max(.0,dot(-viewward,sunward));
	vec3 pearl=tint*(.94+.23*rim*rim*(1.-air.z));
	mist_light=vec4(pearl,fade);
	if(fade<.001)VERTEX=vec3(0.);
}

void fragment() {
	// Analytic ray/ellipsoid segment, clipped against actual opaque geometry.
	// The lowered kernel radius keeps all density inside the proxy facets.
	vec3 dir=(entry-eye)/max(.001,length(VERTEX));
	float inv_rr=1./max(0.000001,dot(dir,dir));
	float mid=-dot(eye,dir)*inv_rr;
	vec3 foot=eye+dir*mid;
	float half_len=sqrt(max(.0,(.84-dot(foot,foot))*inv_rr));
	float z=textureLod(shore_depth,SCREEN_UV,0.).x;
	vec4 solid=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	float wall=length(solid.xyz)/max(0.000001,solid.w);
	float start=max(2.9,mid-half_len);
	float path=max(.0,min(wall,mid+half_len)-start);
	// Four smooth strata share the sky's tile. A radial height surface follows
	// the sea across the whole bank, while vertical shear unravels the wisps.
	float mass=.0;
	for(int i=0;i<4;i++) {
		vec3 local=eye+dir*(start+path*(float(i)+.5)*.25);
		vec3 m=local*extents;
		float h=length(vec3(m.x,tide_radius+air.w+m.y,m.z))-tide_radius;
		vec2 uv=stream.xy+m.xz*vec2(.020,.041)+vec2(.006,.024)*h;
		vec4 cell=textureLod(currents,uv,1.);
		float billow=cell.b*.49+cell.r*.33+cell.a*.18;
		float ceiling=.52+.44*cell.g+.45*billow+.26*(stream.z-.5);
		float plume=smoothstep(.22,.72,billow+.055*(stream.w-.5));
		float veil=smoothstep(-.08,.22,h)*(1.-smoothstep(.26,ceiling,h));
		mass+=(1.-smoothstep(.08,.84,dot(local,local)))*veil*plume;
	}
	ALBEDO=mist_light.rgb;
	ALPHA=.24*mist_light.a*(1.-exp(-.19*path*mass));
}
