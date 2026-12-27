shader_type spatial;
// Ward: plates of pale horn that close from the ground up, then almost vanish.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform float age=0.;
uniform float left=9.;
uniform float veil=1.;
uniform vec3 tint=vec3(1.,.90,.68);
uniform vec3 sun_dir=vec3(0.,1.,0.);
uniform vec3 sun_col=vec3(1.);
uniform vec4 hits[8];   // direction, second of the hit
varying vec3 dome;
varying vec3 world_n;
varying vec3 world_p;
float sq(float v){return v*v;}
void vertex(){
	dome=normalize(VERTEX);
	world_n=normalize((MODEL_MATRIX*vec4(NORMAL,0.)).xyz);
	world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
vec4 hexes(vec2 p){
	const vec2 s=vec2(1.,1.7320508);
	vec4 c=floor(vec4(p,p-vec2(.5,1.))/s.xyxy)+.5;
	vec4 h=vec4(p-c.xy*s,p-(c.zw+.5)*s);
	return dot(h.xy,h.xy)<dot(h.zw,h.zw)?vec4(h.xy,c.xy):vec4(h.zw,c.zw+9.43);
}
float rnd(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.55);}
void fragment(){
	// Equal-area map of the dome keeps every plate the same size.
	vec2 flat0=dome.xz/sqrt(max(.02,1.+dome.y))*5.2;
	vec4 hex=hexes(flat0);
	vec2 a=abs(hex.xy);
	float rim=max(dot(a,vec2(.5,.8660254)),a.x);
	float id=rnd(hex.zw);
	float height=dome.y;
	float order=height*.78+id*.16;
	float t=age/1.15;
	float lock=smoothstep(order,order+.13,t);
	float fresh=exp(-sq((t-order-.12)*7.));
	float open=1.-smoothstep(.0,1.,(1.1-left)/1.1-(1.-height)*.45+id*.25);
	vec3 v=normalize(CAMERA_POSITION_WORLD-world_p);
	float facing=clamp(abs(dot(normalize(world_n),v)),0.,1.);
	float fres=pow(1.-facing,3.2);
	float seam=smoothstep(.435,.485,rim);
	float bevel=smoothstep(.30,.47,rim)*(1.-seam);
	float wear=texture(grain,flat0*.21).r;
	float glint=pow(max(0.,dot(reflect(-v,normalize(world_n+(id-.5)*.35)),sun_dir)),26.);
	float struck=0.;
	for(int i=0;i<8;i++){
		float s=age-hits[i].w;
		if(s<0. || s>1.1)continue;
		float d=acos(clamp(dot(dome,hits[i].xyz),-1.,1.));
		struck+=exp(-sq((d-s*.95)*9.))*(1.-s/1.1)*.8+exp(-d*d*34.)*exp(-s*5.)*1.1;
	}
	float z=texture(depth_map,SCREEN_UV).r;
	vec4 back=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	float gap=VERTEX.z-back.z/back.w;
	float touch=(1.-smoothstep(0.,.32,abs(gap)))*(1.-smoothstep(.0,.42,height));
	float body=.018+.25*fres*(.55+.6*wear)+.08*bevel*(.4+fres*2.)+.12*seam*(.35+fres*2.);
	float alpha=body*veil+.30*fresh*(.16+bevel+.8*seam)+.22*glint+struck*(.22+.8*seam+.5*bevel)+.05*touch*(.3+wear);
	alpha*=lock*max(0.,open)*smoothstep(.0,.42,gap);
	// Plates show at the outline. In front of the people they thin out, except where struck.
	if(!FRONT_FACING)alpha*=.42;
	else alpha*=mix(1.,.40,smoothstep(.42,.72,facing)*(1.-clamp(struck*2.,0.,1.)));
	vec3 c=tint*(.40+.40*sun_col)*(.8+.35*wear);
	c+=tint*(fresh*.55+struck*.95+glint*.6);
	ALBEDO=c;
	ALPHA=clamp(alpha,0.,.86);
}
