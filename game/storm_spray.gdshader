shader_type spatial;
// Water thrown into the air. INSTANCE_CUSTOM: aside, upward, size, own delay.
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled,skip_vertex_transform;
uniform float age=0.;
uniform float power=1.;
uniform float wide=1.;
uniform vec3 blow=vec3(0.);
uniform float bright=.5;
varying float life;
varying float seed;
varying float mist;
varying float fade;
void vertex(){
	vec4 d=INSTANCE_CUSTOM;
	float t=max(0.,age-d.w*.18);
	life=t/(.75+.75*d.z);
	seed=d.x*7.+d.w;
	float a=d.x*6.283;
	vec3 v=vec3(cos(a)*wide*(.4+1.4*d.w),power*(1.4+3.2*d.y),sin(a)*wide*(.4+1.4*fract(d.w*7.)));
	vec3 at=(MODEL_MATRIX*vec4(v*t-vec3(0.,3.6*t*t,0.),1.)).xyz+blow*t*t*.9;
	mist=step(.55,fract(d.w*13.7));
	float s=mix(.012+.020*d.z,.20+.30*d.z,mist)*(.7+1.3*life)*sqrt(power);
	vec3 p=at+(INV_VIEW_MATRIX[0].xyz*VERTEX.x+INV_VIEW_MATRIX[1].xyz*VERTEX.y)*2.*s*step(life,1.)*step(.0001,t);
	// A drop on the lens itself would be a white disc.
	fade=smoothstep(3.2,6.5,length(p-CAMERA_POSITION_WORLD));
	POSITION=PROJECTION_MATRIX*(VIEW_MATRIX*vec4(p,1.));
}
float grain(vec2 p){
	vec2 i=floor(p);
	vec2 f=smoothstep(0.,1.,fract(p));
	vec4 h=fract(sin(vec4(dot(i,vec2(127.1,311.7)),dot(i+vec2(1.,0.),vec2(127.1,311.7)),dot(i+vec2(0.,1.),vec2(127.1,311.7)),dot(i+1.,vec2(127.1,311.7))))*43758.5);
	return mix(mix(h.x,h.y,f.x),mix(h.z,h.w,f.x),f.y);
}
void fragment(){
	vec2 q=UV*2.-1.;
	float torn=grain(q*2.3+seed*3.1)*.62+grain(q*5.7+seed*7.3)*.38;
	float r=length(q)+mist*(torn-.42)*1.05;
	ALBEDO=vec3(.86,.94,1.)*bright;
	ALPHA=mix((1.-smoothstep(.35,1.,r))*.85,exp(-r*r*3.2)*(1.-smoothstep(.7,1.,r))*.34*smoothstep(.0,.16,life),mist)*(1.-life)*fade;
}
