shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled;
// The mountain opens from the top down. UV.y runs down the slope.
uniform float grown=0.;
uniform float gain=1.;
float hash(vec2 p){vec3 z=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));z+=dot(z,z.yzx+33.33);return fract((z.x+z.y)*z.z);}
float noise(vec2 q){vec2 i=floor(q);vec2 f=fract(q);f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);}
void fragment(){
	float side=abs(UV.x*2.-1.);
	float torn=noise(UV*vec2(5.,34.))*.5+noise(UV*vec2(11.,80.)+7.)*.25;
	float open=1.-smoothstep(grown-.05,grown,UV.y);
	float core=1.-smoothstep(.06,.34,side+torn*.55-.1);
	float glow=exp(-side*side*5.)*.4*(1.-smoothstep(.75,1.,side));
	float run=.75+.25*noise(vec2(UV.x*4.,UV.y*20.-TIME*1.4));
	float edge=smoothstep(grown-.12,grown,UV.y)*open;
	ALBEDO=(mix(vec3(1.,.13,.015),vec3(1.,.62,.2),core)*core*2.6*run+vec3(1.,.16,.02)*glow+vec3(1.,.7,.35)*edge*core*2.)*open*gain;
	ALPHA=1.;
}
