shader_type spatial;
// The sun on the edge of the sea, behind whatever stands in front of the lens.
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled,skip_vertex_transform;
uniform vec3 toward;
uniform vec3 tint=vec3(1.,.56,.24);
uniform float gain=1.;
void vertex(){
	vec3 at=CAMERA_POSITION_WORLD+toward*90.;
	vec3 p=at+(INV_VIEW_MATRIX[0].xyz*VERTEX.x+INV_VIEW_MATRIX[1].xyz*VERTEX.y)*72.;
	POSITION=PROJECTION_MATRIX*(VIEW_MATRIX*vec4(p,1.));
}
void fragment(){
	float r=length(UV*2.-1.);
	float disc=1.-smoothstep(.092,.104,r);
	float halo=exp(-r*7.)*.62+exp(-r*2.6)*.16;
	ALBEDO=(vec3(1.,.86,.60)*disc*1.7+tint*halo*(1.-smoothstep(.75,1.,r)))*gain;
}
