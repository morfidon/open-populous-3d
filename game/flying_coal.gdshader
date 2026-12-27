shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add;

varying vec4 spark;
void vertex() {
	spark=INSTANCE_CUSTOM;
	vec4 centre=VIEW_MATRIX*MODEL_MATRIX[3];
	vec2 drift=(VIEW_MATRIX*vec4(MODEL_MATRIX[1].xyz,0.)).xy;
	vec2 axis=normalize(drift+vec2(.00003,.00016));
	vec2 cross_axis=vec2(-axis.y,axis.x);
	float radius=length(MODEL_MATRIX[0].xyz);
	float length0=min(.105,length(drift));
	centre.xy+=cross_axis*VERTEX.x*radius+axis*VERTEX.y*(radius+length0);
	POSITION=PROJECTION_MATRIX*centre;
}
void fragment() {
	vec2 p=UV-.5;
	float r=dot(p,p);
	float core=exp2(-139.*r);
	float glow=exp2(-25.*r)*(1.-smoothstep(.116,.238,r));
	float wave=sin(spark.b*19.+spark.r*13.);
	float alive=smoothstep(.0,.11,spark.r)*(1.-smoothstep(.39,1.,spark.r));
	ALBEDO=mix(vec3(3.18,.318,.017),vec3(5.3,2.38,.42),core);
	ALPHA=min(.99,(core+.238*glow)*alive*spark.g*(.854+.146*wave));
}
