shader_type spatial;
// One ribbon per falling stone: a burning head and the smoke it leaves standing in the air.
//   MODEL_MATRIX[0] velocity  [1] head width, tail seconds, smoke width  [3] start
//   INSTANCE_CUSTOM birth, flight seconds, seed, smoke seconds
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform float clock;
uniform vec3 wind;
uniform vec3 sun_col=vec3(1.);
uniform vec3 sky_col=vec3(.4,.5,.6);
varying vec4 q0;   // across, metres along, age of this section, seed
varying vec3 q1;   // opacity, heat, width in heads
void vertex(){
	float age=clock-INSTANCE_CUSTOM.x;
	float fly=INSTANCE_CUSTOM.y;
	float stay=INSTANCE_CUSTOM.w;
	vec3 vel=MODEL_MATRIX[0].xyz;
	vec3 law=MODEL_MATRIX[1].xyz;
	float s=VERTEX.y;           // 0 head .. 1 tail
	float side=VERTEX.x;
	q0=vec4(0.);q1=vec3(0.);
	if(age<0. || age>fly+stay){
		VERTEX=vec3(0.,0.,10.);
	}else{
		float head=min(age,fly);
		// Sections bunch near the head where the flame is.
		float when=head*(1.-s*s*.999);
		float old=age-when;
		vec3 at=MODEL_MATRIX[3].xyz+vel*when;
		vec3 up=normalize(at);
		vec3 dir=normalize(vel);
		float seed=INSTANCE_CUSTOM.z;
		vec3 sway=normalize(cross(dir,up+vec3(.1,.2,.3)));
		at+=(wind*.8+up*.35)*max(0.,old-.12);
		at+=sway*sin(when*9.+seed*20.+old*1.1)*.24*smoothstep(.1,1.5,old);
		vec3 eye=(VIEW_MATRIX*vec4(at,1.)).xyz;
		vec3 d=(VIEW_MATRIX*vec4(dir,0.)).xyz;
		vec3 across=normalize(cross(d,normalize(eye)));
		float w=law.x*(.62+.5*smoothstep(0.,.07,old))+law.z*(1.-exp(-old*1.25));
		// The head is a rounded nose, not a cut ribbon.
		w*=sqrt(clamp(old*length(vel)/(law.x*1.3),0.,1.));
		VERTEX=eye+across*side*w;
		if(s<.001)VERTEX+=d*law.x*.9;
		float gone=clamp(old/stay,0.,1.);
		q0=vec4(side,when*length(vel),old,seed);
		q1=vec3((1.-smoothstep(.35,1.,gone))*(1.-smoothstep(.93,1.,s)),exp(-old*6.4),w/law.x);
	}
	NORMAL=vec3(0.,0.,1.);
	POSITION=PROJECTION_MATRIX*vec4(VERTEX,1.);
}
void fragment(){
	float z=texture(depth_map,SCREEN_UV).r;
	vec4 back=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	float soft=clamp((VERTEX.z-back.z/back.w)*3.,0.,1.);
	float n=texture(grain,vec2(q0.x*.13+q0.w*3.,q0.y*.075-q0.z*.05)).r;
	float m=texture(grain,vec2(q0.x*.27+q0.w*7.,q0.y*.19+q0.z*.12)).r;
	float edge=1.-q0.x*q0.x;
	float d=edge*(.45+1.15*n)+.35*(m-.5);
	float a=smoothstep(.30,1.02,d)*q1.x*soft*.72;
	float heat=q1.y;
	vec3 smoke=vec3(.105,.092,.088)*(sun_col*(.42+.5*(q0.x*.5+.5)*edge+.3*m)+sky_col*.8);
	float h=heat*(.55+.9*m)*smoothstep(.05,.8,edge+.25*heat);
	// The flame narrows to a torn tongue behind the stone; around it is only smoke.
	float slim=mix(.34,1.,exp(-q0.z*4.5));
	h*=1.-smoothstep(.50*slim,1.12*slim,abs(q0.x)*q1.z+(m-.5)*.55);
	vec3 fire=mix(vec3(1.3,.13,.01),vec3(3.6,1.15,.15),smoothstep(.12,.55,h));
	fire=mix(fire,vec3(4.6,3.2,1.5),smoothstep(.62,1.15,h));
	float f=smoothstep(.05,.42,h)*soft;
	ALBEDO=smoke*a*(1.-f)+fire*f;
	ALPHA=clamp(max(a,f*.75),0.,1.);
}
