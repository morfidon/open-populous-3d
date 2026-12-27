shader_type spatial;
// An ordinary bolt or a heal in flight: one thin warm thread and a short
// tail. Quieter than fire, far quieter than a spell. Same mesh, clock and
// path as filament.gdshader, which stays for the build 44 look.
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
instance uniform vec4 hue:source_color=vec4(.17,.61,1.,1.);
instance uniform vec4 travel;
instance uniform vec3 arch;
varying float across;
varying float tail;
varying float cutoff;
varying float side_thread;
void vertex(){
	float t=travel.y;
	float strand=COLOR.x;
	tail=UV.y;
	float s=t-tail*min(.92,1.2/max(.251,travel.x));
	float k=clamp(s,.0,1.);
	side_thread=step(.24,strand);
	float bow=sin(k*3.141593);
	float turn=5.1*strand+travel.z*9.+s*travel.x*3.4;
	vec2 curl=vec2(sin(turn),cos(turn))*(.012+.052*side_thread*(1.-tail))*bow;
	vec3 at=vec3(.0,.0,k*travel.x)+arch*(k*(1.-k)*4.);
	float lens=length((MODELVIEW_MATRIX*vec4(at,1.)).xyz);
	// Never thinner than a few pixels: it must read at command range.
	// The head is a small drop, so the eye finds the front of the flight.
	float drop=(1.+1.05*exp2(-20.*tail)*(1.-side_thread))*sqrt(clamp(tail/.055,.02,1.));
	float width=max(mix(.076,.028,side_thread)*(1.-.8*tail),lens*.00079*mix(2.5,1.4,side_thread))*drop;
	VERTEX=at+vec3(VERTEX.xy*width+curl,.0);
	across=UV.x;
	cutoff=smoothstep(-.032,.012,s)*(1.-smoothstep(.988,1.037,s));
}
void fragment(){
	float a=across*across;
	float core=exp2(-9.*a);
	float sheath=exp2(-2.6*a)*(1.-smoothstep(.7,1.,abs(across)));
	float head=exp2(-26.*tail);
	float fade=pow(max(.0,1.-tail),1.7)*smoothstep(.0,.03,tail)*cutoff;
	bool aid=travel.w<.5;
	// Green heals, the caster's own colour attacks.
	vec3 heart=aid?vec3(.50,1.,.40):mix(vec3(1.,.93,.84),hue.rgb,.22);
	vec3 cloth=aid?vec3(.10,.90,.24):mix(hue.rgb,vec3(1.,.62,.3),.05);
	vec3 light=mix(cloth*1.15,heart*(.95+1.6*head),core);
	ALBEDO=light;
	ALPHA=clamp((core*.85+sheath*.52)*fade*mix(1.,.38,side_thread),0.,1.);
}
