shader_type spatial;
// A single tapered stroke. VERTEX is the axis point, NORMAL the axis, UV.x side, UV.y width.
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
uniform float gain=1.;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
instance uniform vec4 beat=vec4(0.,1.,1.,0.); // reach of the leader 0..1, core power, shell power, seed
varying vec2 q;
varying float along;
varying float rank;
float sq(float v){return v*v;}
void vertex(){
	vec3 eye=(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 d=normalize((MODELVIEW_MATRIX*vec4(NORMAL,0.)).xyz);
	vec3 across=normalize(cross(d,normalize(eye)));
	float w=max(UV.y*8.,-eye.z*.010);
	VERTEX=eye+across*UV.x*w;
	q=vec2(UV.x,w/max(.001,max(UV.y,-eye.z*.00085)));
	along=UV2.x;
	rank=UV2.y;
	NORMAL=vec3(0.,0.,1.);
	POSITION=PROJECTION_MATRIX*vec4(VERTEX,1.);
}
void fragment(){
	float x=abs(q.x)*q.y;
	float n=texture(grain,vec2(along*2.3+beat.w,.4)).r;
	float core=1.-smoothstep(.55,1.25,x);
	float shell=exp(-x*.78)*(1.-smoothstep(.55,1.,abs(q.x)));
	float show=1.-smoothstep(beat.x-.03,beat.x+.005,along);
	// No leader yet, no light at its end. The channel has no cut end either: its top
	// grows out of the cloud. Forks and side strokes begin lower and keep their light.
	float tip=exp(-sq((along-beat.x)*22.))*step(beat.x,.999)*smoothstep(0.,.05,beat.x);
	float root=sq(smoothstep(0.,.17,along));
	float branch=mix(1.,.55,rank);
	ALBEDO=root*(gain*(vec3(3.4,4.3,6.8)*core*beat.y*(.7+.6*n)*branch+vec3(.34,.56,1.75)*shell*beat.z*branch)*show+vec3(1.3,1.9,4.)*tip*(core+shell)*.6);
}
