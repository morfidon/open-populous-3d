shader_type spatial;
// Driving rain in a box that travels with the lens. INSTANCE_CUSTOM: place in the box, own pace.
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled,skip_vertex_transform;
uniform mat3 sky_frame;       // east, up, south at the lens
uniform vec3 box=vec3(15.,10.,15.);
uniform vec3 fall=vec3(4.5,-12.,1.);
uniform float clock=0.;
uniform float amount=1.;
uniform float flash=0.;
varying float show;
void vertex(){
	vec4 d=INSTANCE_CUSTOM;
	vec3 v=fall*(.82+.36*d.w);
	vec3 eye=transpose(sky_frame)*CAMERA_POSITION_WORLD;
	vec3 rel=mod(d.xyz*box+v*clock-eye,box)-box*.5;
	vec3 at=CAMERA_POSITION_WORLD+sky_frame*rel;
	vec3 dir=normalize(sky_frame*v);
	vec3 sight=at-CAMERA_POSITION_WORLD;
	float far=length(sight);
	vec3 across=normalize(cross(dir,sight/max(far,.01)));
	float w=max(.0045,far*.00095);
	vec3 p=at+across*VERTEX.x*2.*w+dir*VERTEX.y*(.42+.30*d.w);
	show=smoothstep(1.4,3.2,far)*(1.-smoothstep(5.2,7.4,far))*step(d.w*.93+.02,amount);
	POSITION=PROJECTION_MATRIX*(VIEW_MATRIX*vec4(p,1.));
}
void fragment(){
	float x=1.-abs(UV.x*2.-1.);
	float y=smoothstep(0.,.35,UV.y)*(1.-smoothstep(.7,1.,UV.y));
	ALBEDO=vec3(.46,.56,.66)+vec3(.9,1.,1.1)*flash*.7;
	ALPHA=x*y*show*(.30+.35*min(flash,1.));
}
