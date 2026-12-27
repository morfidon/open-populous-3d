shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled, fog_disabled;
// The answer. A column that opens from the stone, runs up into the sky and
// thins to a thread. Drawn as an upright card that turns to face the lens.
instance uniform vec4 paint=vec4(1.,.8,.4,0.);
instance uniform vec4 beam=vec4(0.,.6,12.,0.); // age share, width, height, seed
varying vec2 q;
float hash(vec2 p){return fract(sin(dot(p,vec2(41.3,289.1)))*45758.5453);}
float noise(vec2 x){vec2 i=floor(x);vec2 f=fract(x);f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void vertex(){
	q=vec2(UV.x*2.-1.,1.-UV.y);
	vec3 base=MODEL_MATRIX[3].xyz;
	vec3 up=normalize(base);
	vec3 view=normalize(INV_VIEW_MATRIX[3].xyz-base);
	vec3 side=normalize(cross(up,view));
	float w=beam.y*(1.+1.2*pow(1.-q.y,6.));
	vec3 p=base+side*q.x*w*2.2+up*q.y*beam.z;
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(p,1.);
}
void fragment(){
	float t=beam.x;
	float rise=smoothstep(0.,.13,t);
	float head=1.-smoothstep(rise-.08,rise+.001,q.y*.96);
	float n=noise(vec2(q.x*2.6+beam.w,q.y*9.-TIME*2.9))*.6+noise(vec2(q.x*6.,q.y*21.-TIME*5.3+beam.w))*.4;
	float thin=mix(5.,34.,smoothstep(.25,.9,t));
	float core=exp2(-thin*11.*q.x*q.x);
	float body=exp2(-thin*2.6*q.x*q.x)*(.24+.8*n);
	float strands=pow(1.-abs(sin(q.x*7.+q.y*19.-TIME*3.4+n*2.)),7.)*exp2(-thin*1.5*q.x*q.x)*.42;
	float foot=exp2(-22.*q.y);
	float sky=1.-smoothstep(.34,.94,q.y);
	float life=smoothstep(0.,.05,t)*(1.-smoothstep(.55,1.,t));
	float edge=1.-smoothstep(.72,1.,abs(q.x));
	ALBEDO=mix(paint.rgb,vec3(1.,.98,.94),core*.34+foot*.08)*1.15;
	// The card meets the ground in a straight cut. Narrow it to a point there.
	float seat=mix(exp2(-90.*q.x*q.x),1.,smoothstep(0.,.075,q.y))*smoothstep(0.,.004,q.y);
	ALPHA=clamp((core*.35+body*.34+strands*.6+foot*exp2(-3.*q.x*q.x)*.4)*head*sky*life*edge*seat*paint.a,0.,.96);
}
