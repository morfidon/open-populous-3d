shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque, shadows_disabled;
// A lava stream on the ground. UV.x is the way along it in metres, UV.y goes
// from bank to bank. Everything past front is not there yet. Dark plates of
// crust drift on it, the melt shows in the seams and in a narrow channel in
// the middle. Held streams lose their light from the tip backwards.
uniform float front=0.;
uniform float cool=0.;
uniform float now=0.;
uniform float night=0.;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;

vec2 cell(vec2 p){
	vec3 z=fract(p.xyx*vec3(.1031,.1927,.1137));
	z+=dot(z,z.yzx+26.29);
	return fract((z.xx+z.yz)*z.zy);
}

// x: distance to the nearest seam between two plates, y: which plate.
vec2 seam(vec2 q){
	vec2 i=floor(q);
	vec2 f=fract(q);
	float a=4.;
	float b=4.;
	float id=0.;
	for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){
		vec2 o=vec2(float(x),float(y));
		vec2 h=cell(i+o);
		vec2 r=o+.1+.8*h-f;
		float d=dot(r,r);
		if(d<a){b=a;a=d;id=h.x;}else if(d<b)b=d;
	}
	return vec2(sqrt(b)-sqrt(a),id);
}

void fragment(){
	float along=UV.x;
	float side=abs(UV.y*2.-1.);
	float wob=texture(noise,vec2(along*.09,UV.y*.35)).r-.5;
	float lap=front-along-1.4*side*side+1.3*wob;
	float edge=1.-side+wob*.42;
	if(lap<0. || edge<.06)discard;
	float flow=now*.16*(1.-.85*cool);
	// One speed for the whole width: a slower bank would shear without end.
	vec2 q=vec2(along*.72-flow,(UV.y-.5)*3.);
	vec2 warp=texture(noise,vec2(along*.11-flow*.03,UV.y*.4)).rg-.5;
	q+=.55*warp;
	vec2 big=seam(q);
	vec2 chip=seam(q*2.7+11.);
	float aa=clamp(fwidth(big.x)*.7,.008,.12);
	float centre=1.-smoothstep(.12,.72,side+.5*warp.x);
	float tip=exp(-max(lap,0.)*.9);
	float levee=smoothstep(.30,.08,edge);
	// How far the plates stand apart.
	float gap=mix(.022,.13,centre)+.20*tip+.09*max(0.,warp.y)*centre;
	gap*=1.-.75*levee;
	float s=big.x+.05*(chip.x-.3);
	float melt=1.-smoothstep(gap-aa*.5,gap+.05+aa,s);
	float core=1.-smoothstep(0.,gap*.75+aa,s);
	float vein=(1.-smoothstep(.0,.05+aa*2.7,chip.x))*step(.55,chip.y)*.4*centre*(1.-smoothstep(.02,.07,aa));
	float halo=exp(-max(0.,s-gap)*8.5);
	float live=1.-.92*cool*exp(-max(lap,0.)*.05);
	float beat=.92+.08*sin(now*1.9+along*1.3+big.y*6.);
	// Crust: cold grey-brown on top, a pale rim on one side, red from below.
	float grain=texture(noise,q*.55+big.y).g;
	float tilt=smoothstep(.02,.34,s);
	vec3 crust=mix(vec3(.030,.024,.024),vec3(.085,.066,.060),grain*tilt)*mix(1.,.42,night);
	crust*=.75+.5*big.y;
	crust+=vec3(.21,.026,.003)*halo*live*(1.-.8*levee);
	vec3 rim=mix(vec3(.62,.045,.004),vec3(2.05,.48,.045),core);
	rim=mix(rim,vec3(2.7,1.12,.20),core*core*centre*.55);
	float hot=max(melt,vein)*live*beat;
	ALBEDO=mix(crust,rim,clamp(hot,0.,1.));
}
