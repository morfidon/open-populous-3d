shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, depth_test_disabled, shadows_disabled;
// Not over a wolf (its shaders write 1): a blue person inside an animal reads as a fault.
stencil_mode read, compare_not_equal, 1;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec3 color : source_color;
uniform bool tactical=true;
uniform bool thin=false;
// How far behind something people still show: fully up to x metres, gone at y.
// A mountain is wide, a tree is not. Beyond y lies the far side of the globe.
uniform vec2 reach=vec2(7.,13.);
uniform float inner=.2;
instance uniform float fall_visibility=1.;
void fragment() {
	if (!tactical) { discard; }
	float depth=textureLod(depth_tex,SCREEN_UV,0.).x;
	vec4 v=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float front=v.z/v.w-VERTEX.z;
	float weight=smoothstep(.22,.6,front)*(1.-smoothstep(reach.x,reach.y,front));
	ALBEDO=color;
	float edge=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	// At eye level the nearest fighter must stay readable. Increase the
	// obstruction aid smoothly as the camera moves out to command range.
	float aid=mix(.12,1.,smoothstep(2.2,8.35,-VERTEX.z));
	float line=thin?inner+.62*edge*edge:.34+.19*edge;
	ALPHA=line*weight*fall_visibility*aid;
}
