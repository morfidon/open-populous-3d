shader_type spatial;
render_mode diffuse_burley,specular_disabled,cull_disabled,depth_draw_never;
// Burnt ground round a ruin: black near the wall, singed straw colour further
// out, a few specks that still glow.
uniform float glow=1.;
float hash(vec2 p){vec3 z=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));z+=dot(z,z.yzx+33.33);return fract((z.x+z.y)*z.z);}
float noise(vec2 q){vec2 i=floor(q);vec2 f=fract(q);f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);}
void fragment(){
	vec2 p=(UV-.5)*2.;
	float n=noise(UV*9.)*.5+noise(UV*23.)*.3+noise(UV*61.)*.2;
	float r=length(p)+(n-.5)*.62;
	float a=1.-smoothstep(.62,.93,r);
	vec3 soot=mix(vec3(.018,.015,.014),vec3(.055,.045,.040),noise(UV*70.));
	vec3 singed=vec3(.135,.075,.030);
	ALBEDO=mix(soot,singed,smoothstep(.52,.82,r));
	ROUGHNESS=1.;
	vec2 cell=floor(UV*58.);
	float pick=step(.975,hash(cell));
	float dot0=1.-smoothstep(.10,.34,length(fract(UV*58.)-.5));
	EMISSION=vec3(1.,.22,.03)*pick*dot0*glow*(1.-smoothstep(.55,.8,r))*(1.1+.8*sin(TIME*1.9+hash(cell+3.)*40.));
	ALPHA=a*.96;
}
