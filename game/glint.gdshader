shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, blend_add, shadows_disabled, fog_disabled;

instance uniform vec4 glaze=vec4(0.);
uniform sampler2D opaque_depth : hint_depth_texture,repeat_disable,filter_nearest;
varying flat vec2 light_plane;

void vertex(){
	vec3 pivot=(VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz,1.)).xyz;
	vec2 size0=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	light_plane=vec2(-pivot.z,max(.025,min(size0.x,size0.y)*.323));
	POSITION=PROJECTION_MATRIX*vec4(pivot+vec3(VERTEX.xy*size0,.0),1.);
}
void fragment(){
	vec2 d=UV*2.-1.;
	float r=dot(d,d);
	// Approximate the fraction of a glowing sphere that is visible
	// along the view ray before it meets the nearest opaque surface.
	float raw=textureLod(opaque_depth,SCREEN_UV,0.).x;
	vec4 point=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,raw,1.);
	float gap=-point.z/max(.000001,point.w)-light_plane.x;
	float half_depth=light_plane.y*(1.-.6*min(r,1.));
	float exposed=smoothstep(-half_depth*.86,half_depth,gap);
	float core=exp2(-58.*r);
	float haze=exp2(-6.3*r);
	float mist=exp2(-3.9*r)*(1.-smoothstep(.38,1.,r));
	float close=smoothstep(.57,2.38,light_plane.x);
	ALBEDO=glaze.rgb*(1.75+core*.73);
	ALPHA=min(.93,glaze.a*(core*.41+haze*.42+mist*.17))*exposed*close*(1.-smoothstep(.72,1.,r));
}
