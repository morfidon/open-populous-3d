shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add, skip_vertex_transform;

uniform sampler2D depth_map:hint_depth_texture,filter_nearest,repeat_disable;
instance uniform float clock;
varying vec4 streak;
varying vec3 tint;

void vertex(){
	// Each segment has a short overlapping cap. The axis remains in 3D,
	// while the narrow discharge faces the eye even as the lens rotates.
	vec3 axis=MODELVIEW_MATRIX[2].xyz;
	vec3 center=MODELVIEW_MATRIX[3].xyz;
	float width=length(MODELVIEW_MATRIX[0].xyz);
	vec3 fore=normalize(axis);
	vec3 edge=normalize(cross(fore,normalize(center))+vec3(1e-8));
	float x=VERTEX.x*2.;
	float half_span=.5*length(axis);
	float radius=width*3.66;
	float y=VERTEX.y*2.*(half_span+radius);
	VERTEX=center+fore*y+edge*x*radius;
	float life=clock/INSTANCE_CUSTOM.a;
	float flash=.64+.36*exp2(-94.*pow(abs(life-.43),2.));
	flash*=1.-smoothstep(.42,.99,life);
	streak=vec4(x,y/max(radius,.00001),half_span/max(radius,.00001),flash);
	tint=INSTANCE_CUSTOM.rgb;
}

void fragment(){
	float depth=textureLod(depth_map,SCREEN_UV,.0).x;
	vec4 projected=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float soft=smoothstep(.0,.055,VERTEX.z-projected.z/max(.000001,projected.w));
	float tip=max(.0,abs(streak.y)-streak.z);
	float r2=streak.x*streak.x+tip*tip;
	float pulse=exp2(-123.*r2);
	float glow=exp2(-6.22*r2);
	float exit_fade=1.-smoothstep(.39,1.,r2);
	ALBEDO=tint*(.367*glow+3.01*pulse)+vec3(1.39*pulse);
	ALPHA=streak.w*soft*exit_fade;
}
