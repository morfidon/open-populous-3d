shader_type spatial;
// Bands of light: two that wind up a body, or two that run over the ground.
//   MODEL_MATRIX[0] coil: radius, height, turns   streak: way to go (world m)
//   MODEL_MATRIX[1] life, width, arch             [2].x 0 coil, 1 streak   [3] start
//   INSTANCE_CUSTOM birth, seed, opacity, share of the way that is lit at once
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
uniform float clock;
varying vec3 lit;     // across, along the lit part, strength
varying flat vec3 ink;
vec3 path(float s,float strand,vec3 at,vec3 way,vec3 law,float streak,float seed){
	vec3 up=normalize(at);
	if(streak>.5){
		vec3 side=normalize(cross(up,way));
		float o=strand*2.-1.;
		return at+way*s*(1.-.22*strand)+side*o*(.05+.10*s)+up*(.05+law.z*sin(3.14159*s));
	}
	vec3 east=normalize(cross(vec3(0.,1.,.001),up));
	vec3 south=cross(up,east);
	float a=seed*6.2832+strand*3.14159+s*way.z*6.2832;
	return at+(east*cos(a)+south*sin(a))*way.x*(1.-.35*s)+up*(.04+way.y*s);
}
void vertex(){
	float age=clock-INSTANCE_CUSTOM.x;
	vec3 way=MODEL_MATRIX[0].xyz;
	vec3 law=MODEL_MATRIX[1].xyz;
	float streak=MODEL_MATRIX[2].x;
	vec3 at=MODEL_MATRIX[3].xyz;
	float t=age/max(.01,law.x);
	float across=VERTEX.x;   // -1, 1
	float along=VERTEX.y;    // 0 tail .. 1 head
	float strand=VERTEX.z;
	float span=INSTANCE_CUSTOM.w;
	lit=vec3(0.);
	ink=COLOR.rgb;
	VERTEX=vec3(0.,0.,10.);
	if(age>=0. && t<1.){
		// The head runs ahead and settles, the tail follows.
		float run=1.-(1.-t)*(1.-t);
		float head=run*(1.+span);
		float s=clamp(head-span*(1.-along),0.,1.);
		vec3 p=path(s,strand,at,way,law,streak,INSTANCE_CUSTOM.y);
		vec3 q=path(s+.02,strand,at,way,law,streak,INSTANCE_CUSTOM.y);
		vec3 eye=(VIEW_MATRIX*vec4(p,1.)).xyz;
		vec3 dir=(VIEW_MATRIX*vec4(q-p,0.)).xyz;
		vec3 side=normalize(cross(dir,normalize(eye))+vec3(.00001,0.,0.));
		float w=law.y*sin(3.14159*clamp(.04+.92*pow(along,1.6),0.,1.));
		w=max(w,-eye.z*.0011);
		VERTEX=eye+side*w*across;
		VERTEX*=1.-min(.02,.10/max(1.,-eye.z));
		lit=vec3(across,along,INSTANCE_CUSTOM.z*smoothstep(0.,.05,t)*(1.-smoothstep(.62,1.,t)));
	}
	POSITION=PROJECTION_MATRIX*vec4(VERTEX,1.);
}
void fragment(){
	float edge=max(0.,1.-lit.x*lit.x);
	float along=smoothstep(0.,.35,lit.y)*(1.-smoothstep(.93,1.,lit.y));
	// A soft band with a bright thread in it, not a flat sticker.
	float a=pow(edge,1.7)*along*lit.z;
	float core=pow(edge,5.)*lit.y;
	ALBEDO=ink*a*(.45+.85*core);
	ALPHA=clamp(a*.40,0.,1.);
}
