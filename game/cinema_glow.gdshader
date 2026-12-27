shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, skip_vertex_transform, shadows_disabled, fog_disabled, depth_test_disabled;
#include "res://cinema_rise.gdshaderinc"
varying float power;
varying float hue;
varying float far;
varying flat vec2 seat;
uniform sampler2D depth_map:hint_depth_texture,filter_nearest,repeat_disable;
void vertex(){
	float t;
	float lit;
	vec3 at=lantern_at(MODEL_MATRIX,INSTANCE_CUSTOM,lit,t);
	vec3 v=(VIEW_MATRIX*vec4(at,1.)).xyz;
	// A lantern a kilometre away is still a point of light, never a
	// sub-pixel flicker.
	float depth=max(.01,-v.z);
	float size0=INSTANCE_CUSTOM.z*.92;
	float least=depth*4.6/VIEWPORT_SIZE.y;
	far=smoothstep(.32,1.4,least/size0);
	v.xy+=UV*max(size0,least)*step(.001,lit);
	seat=vec2(depth,max(.05,INSTANCE_CUSTOM.z));
	power=lit*lantern_heat(INSTANCE_CUSTOM,t)*smoothstep(.3,1.7,depth);
	hue=INSTANCE_CUSTOM.w;
	VERTEX=v;
}
void fragment(){
	float r=dot(UV,UV);
	float rim=max(0.,1.-r);
	rim*=rim;
	vec3 amber=mix(vec3(1.,.27,.03),vec3(1.,.46,.09),hue);
	vec3 c=amber*(.15*exp2(-4.8*r)+.032)+vec3(1.,.58,.2)*(.1+.95*far)*exp2(-26.*r);
	// Light in the air, not a card: no straight edge where it meets the ground.
	float raw=textureLod(depth_map,SCREEN_UV,0.).x;
	vec4 wall=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,raw,1.);
	float gap=(-wall.z/max(.000001,wall.w)-seat.x)/seat.y;
	rim*=smoothstep(-3.6,-1.,gap);
	ALBEDO=c*rim*power;
}
