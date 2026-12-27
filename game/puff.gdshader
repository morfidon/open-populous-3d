shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
varying vec4 stain;
varying vec4 mote;
float hash2(vec2 p){
	vec3 z=fract(p.xyx*vec3(.1031,.1030,.0973));
	z+=dot(z,z.yzx+33.33);
	return fract((z.x+z.y)*z.z);
}
float fog(vec2 q){
	vec2 i=floor(q);vec2 f=fract(q);f=f*f*(3.-2.*f);
	return mix(mix(hash2(i),hash2(i+vec2(1.,0.)),f.x),mix(hash2(i+vec2(0.,1.)),hash2(i+1.),f.x),f.y);
}
void vertex(){
	stain=COLOR;
	mote=INSTANCE_CUSTOM;
	vec3 center=(VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz,1.)).xyz;
	float a=mote.b+(mote.r-.5)*.8;
	vec2 s=VERTEX.xy*vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz));
	vec2 r=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*s;
	MODELVIEW_MATRIX=mat4(1.);
	VERTEX=vec3(center.xy+r,center.z);
}
void fragment(){
	vec2 p=UV-.5;
	float t=mote.x;
	vec2 uv=p*3.1+vec2(mote.b*17.,.46*t);
	float w=fog(uv)*.51+.31*fog(uv*2.15+1.6*t)+.18*fog(uv*4.29-1.42*t);
	// The brightest drifting wisps still end softly inside the quad.
	float radius=length(p);
	float m=(1.-smoothstep(.096,.456,radius+.37*(.51-w)))*(1.-smoothstep(.407,.496,radius));
	float z=texture(depth_tex,SCREEN_UV).r;
	vec4 world=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	float gap=-world.z/world.w+VERTEX.z;
	float opacity=smoothstep(.0,.13,t)*(1.-smoothstep(.24,1.,t))*smoothstep(.0,.24,gap);
	ALBEDO=stain.rgb*(.54+.63*w+(.45-UV.y)*.37);
	ALPHA=m*opacity*mote.y;
}
