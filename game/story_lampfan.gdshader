shader_type spatial;
render_mode blend_add,depth_draw_never,depth_test_disabled,cull_disabled,unshaded,shadows_disabled;
// Under a lookout's lamp. UV.y 0..1: the pool on the ground, outwards.
// UV.y 1..2: the shaft of light in the air, from the lamp to the ground.
instance uniform float power=1.;
uniform sampler2D depth_map:hint_depth_texture,filter_nearest,repeat_disable;
void fragment(){
	float side=smoothstep(0.,.3,UV.x)*smoothstep(1.,.7,UV.x);
	float pool=smoothstep(0.,.1,UV.y)*smoothstep(1.,.62,UV.y)*.34;
	float s=UV.y-1.;
	float shaft=smoothstep(0.,.05,s)*pow(max(0.,1.-s),1.4)*.30;
	// The sheet is coarser than the ground: a ridge that comes through it does
	// not cut the light, only what stands clearly in front of it.
	float raw=textureLod(depth_map,SCREEN_UV,0.).x;
	vec4 wall=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,raw,1.);
	side*=smoothstep(-1.1,-.15,-wall.z/max(.000001,wall.w)+VERTEX.z);
	ALBEDO=vec3(1.,.66,.30)*side*(UV.y<=1.0001?pool:shaft)*power;
}
