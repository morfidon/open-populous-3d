shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled;
uniform float tall=7.;
uniform float wide=.9;
uniform float dens=.8;
uniform float seed=0.;
uniform vec3 tint=vec3(.62,.63,.68);
uniform vec3 warm=vec3(1.,.42,.12);
uniform float ember=1.;
float hash(vec2 p){vec3 z=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));z+=dot(z,z.yzx+33.33);return fract((z.x+z.y)*z.z);}
float noise(vec2 q){vec2 i=floor(q);vec2 f=fract(q);f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);}
void vertex(){
	float y=1.-UV.y;
	vec3 up=normalize(MODEL_MATRIX[1].xyz);
	vec3 at=MODEL_MATRIX[3].xyz;
	vec3 look=normalize(CAMERA_POSITION_WORLD-at);
	vec3 side=normalize(cross(up,look));
	// It wanders from side to side and drifts off, no two threads alike.
	float lean=y*y*tall*(.34+.22*fract(seed*.37));
	float sway=(sin(y*8.3-TIME*.62+seed)*.15+sin(y*17.-TIME*1.05+seed*2.3)*.07)*smoothstep(.0,.35,y)*tall*.17;
	vec3 east=normalize(MODEL_MATRIX[0].xyz);
	vec3 p=at+up*y*tall+east*lean+side*(sway+(UV.x-.5)*wide*(.11+1.75*y));
	VERTEX=(inverse(MODEL_MATRIX)*vec4(p,1.)).xyz;
}
void fragment(){
	float y=1.-UV.y;
	float x=UV.x*2.-1.;
	float n=noise(vec2(x*1.4+seed,y*6.5-TIME*.55))*.6+noise(vec2(x*3.1-seed,y*15.-TIME*.9))*.4;
	// A soft thread that wanders and tears, with no edge of its own.
	float wander=x+(noise(vec2(seed+3.7,y*4.2-TIME*.42))-.5)*1.1*smoothstep(.04,.5,y);
	float body=exp(-5.2*wander*wander)*(1.-smoothstep(.45,1.,abs(x)));
	// Long gaps climb with it: the thread tears into wisps and is gone by half way.
	float gap=noise(vec2(x*.7+seed*1.9,y*11.-TIME*.50));
	body*=smoothstep(mix(.16,.50,smoothstep(.0,.5,y)),mix(.56,.88,smoothstep(.0,.5,y)),.55*n+.45*gap+.20*(1.-smoothstep(.0,.25,y)));
	float fade=smoothstep(0.,.03,y)*exp(-3.1*y)*(1.-smoothstep(.30,.72,y))*.78;
	ALBEDO=mix(tint*(.75+.5*n),warm,ember*exp(-y*16.)*.8);
	ALPHA=clamp(body*fade*dens,0.,1.);
}
