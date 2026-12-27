shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add, skip_vertex_transform;

uniform sampler2D depth_map:hint_depth_texture,filter_nearest,repeat_disable;
instance uniform vec4 dye;
instance uniform float flight;
varying vec4 profile;
varying vec3 radiance;

void vertex(){
	// Each spark follows its old ballistic path. Projected velocity turns
	// the brightest tip forward and stretches only the tail behind it.
	float t=clamp(flight/max(INSTANCE_CUSTOM.w,.01),.0,1.);
	float width=max(length(MODELVIEW_MATRIX[0].xyz),.0001);
	mat3 frame=mat3(MODELVIEW_MATRIX)*(1./width);
	vec3 velocity=frame*(INSTANCE_CUSTOM.xyz-vec3(.0,1.72*dye.w*t,.0));
	vec3 offset=frame*(INSTANCE_CUSTOM.xyz*t-vec3(.0,.86*dye.w*t*t,.0));
	vec3 center=MODELVIEW_MATRIX[3].xyz+offset;
	float speed=length(velocity.xy);
	vec2 forward=speed>.0001?velocity.xy/speed:vec2(.0,1.);
	vec2 right=vec2(-forward.y,forward.x);
	vec2 uv=VERTEX.xy*2.;
	float size=(.26+.74*sqrt(max(.0,1.-t*t)))*width;
	float stretch=clamp(speed*.071,.34*size,2.52*size)*smoothstep(.0,.12,t);
	float waft=mix(.93,.65,smoothstep(.18,1.9,dye.w));
	center.xy+=right*(size*waft*uv.x)+forward*(size*uv.y+stretch*min(.0,uv.y));
	float power=smoothstep(.0,.042,t)*(1.-smoothstep(.24,.998,t));
	profile=vec4(uv.x,uv.y+stretch*min(.0,uv.y)/max(.00001,size),power,1.+stretch/max(.00001,size));
	radiance=dye.rgb;
	VERTEX=center;
}

void fragment(){
	float depth=textureLod(depth_map,SCREEN_UV,.0).x;
	vec4 world=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float soft=smoothstep(.0,.054,VERTEX.z-world.z/max(.000001,world.w));
	vec2 uv=vec2(profile.x,profile.y<.0?profile.y/profile.w:profile.y);
	uv.x/=mix(.73,1.,smoothstep(-.84,.01,uv.y));
	float r2=dot(uv,uv);
	float edge=1.-smoothstep(.52,.989,r2);
	float halo=exp2(-4.8*r2);
	float core=exp2(-13.*r2);
	ALBEDO=radiance*(1.87*core+.66*halo)+vec3(.563*core);
	ALPHA=profile.z*edge*soft;
}
