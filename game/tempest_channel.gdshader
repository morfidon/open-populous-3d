shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add, skip_vertex_transform;

uniform sampler2D depth_map:hint_depth_texture,filter_nearest,repeat_disable;
instance uniform vec2 flight;
varying vec3 line_uv;
varying vec4 power;

void vertex(){
	vec3 axis=MODELVIEW_MATRIX[2].xyz;
	vec3 centre=MODELVIEW_MATRIX[3].xyz;
	vec3 along=normalize(axis);
	vec3 across=cross(along,normalize(centre+vec3(1e-7)));
	float oblique=length(across);
	vec3 right=across/max(.00001,oblique);
	float width=length(MODELVIEW_MATRIX[0].xyz);
	float half_length=.5*length(axis);
	float radius=width*3.48;
	float y=VERTEX.y*2.*(half_length+radius*.67);
	float x=VERTEX.x*2.;
	VERTEX=centre+along*y+right*x*radius;
	line_uv=vec3(x,y/radius,half_length/radius);
	float altitude=INSTANCE_CUSTOM.x;
	float branch=INSTANCE_CUSTOM.y;
	float storm=INSTANCE_CUSTOM.z;
	float t=flight.x;
	// Follow the conducting channel back to the cloud. The dim return
	// stroke follows the same bends instead of spawning a second bolt.
	float first=smoothstep(-.023,.031,t-.018*altitude-.049*branch);
	float lead=first*(1.-smoothstep(.082,.42,t+.124*branch));
	float echo=t-.364-.106*altitude;
	float second=.51*exp2(-138.*echo*echo)*(1.-branch);
	float trail=.157*first*(1.-smoothstep(.296,.986,t))*(1.-.51*branch);
	float gain=flight.y*(.833+.091*storm)*(1.-.47*branch)*smoothstep(.002,.17,oblique);
	// The top of a stroke out of the open sky has no cut end: it fades in over its last
	// sections (30 of them, forklight.gd). A storm's own strokes begin inside its cloud.
	if(storm<.5 && branch<.001)gain*=1.-smoothstep(.85,.995,altitude+(line_uv.y/max(.001,line_uv.z)-1.)/60.);
	power=vec4((lead+second+trail)*gain,branch,storm,lead+second);
}

void fragment(){
	float depth=textureLod(depth_map,SCREEN_UV,.0).x;
	vec4 floor_pos=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float meet=smoothstep(.0,.059,VERTEX.z-floor_pos.z/max(.000001,floor_pos.w));
	float tip=max(.0,abs(line_uv.y)-line_uv.z);
	float d2=line_uv.x*line_uv.x+tip*tip;
	float core=exp2(-136.*d2);
	float vein=exp2(-29.*d2);
	float halo=exp2(-5.95*d2);
	vec3 azure=mix(vec3(.051,.33,1.19),vec3(.269,.114,1.04),power.z);
	vec3 ice=mix(vec3(.381,1.16,1.84),vec3(.615,.635,1.81),power.z);
	vec3 white=mix(vec3(.921,1.146,1.61),vec3(1.87,2.11,2.24),power.w);
	ALBEDO=white*(core*1.18)+ice*vein+azure*halo*(.431-.114*power.y);
	ALPHA=power.x*meet*(1.-smoothstep(.394,.98,d2))*smoothstep(.094,.55,-VERTEX.z);
}
