shader_type spatial;
render_mode diffuse_burley,specular_disabled,cull_disabled,depth_draw_never,shadows_disabled;
// Water breaking round a stone. UV.x runs round it, UV.y from the stone (0) out.
float hash(vec2 p){vec3 z=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));z+=dot(z,z.yzx+33.33);return fract((z.x+z.y)*z.z);}
float noise(vec2 q,float wrap){vec2 i=floor(q);vec2 f=fract(q);f=f*f*(3.-2.*f);
	float x0=mod(i.x,wrap);float x1=mod(i.x+1.,wrap);
	return mix(mix(hash(vec2(x0,i.y)),hash(vec2(x1,i.y)),f.x),mix(hash(vec2(x0,i.y+1.)),hash(vec2(x1,i.y+1.)),f.x),f.y);}
void fragment(){
	float swell=.5+.5*sin(TIME*1.15+UV.x*TAU*2.);
	float out0=UV.y;
	float n=noise(vec2(UV.x*26.,out0*3.-TIME*.22),26.)*.6+noise(vec2(UV.x*64.,out0*8.-TIME*.35),64.)*.4;
	// The collar that never leaves the rock, then torn lace drifting off it.
	float collar=1.-smoothstep(.16+.10*swell,.34+.14*swell,out0+.22*(n-.5));
	float lace=smoothstep(.50,.62,n+.10*(1.-out0))*(1.-smoothstep(.45,.98,out0));
	float a=max(collar*.92,lace*.62);
	ALBEDO=mix(vec3(.50,.66,.78),vec3(.88,.94,.97),clamp(collar+.3*lace,0.,1.));
	EMISSION=ALBEDO*.035;
	ROUGHNESS=.8;
	ALPHA=a*smoothstep(0.,.05,out0)*(1.-smoothstep(.85,1.,out0));
}
