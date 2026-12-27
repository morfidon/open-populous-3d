shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
// A wall of fog round a boat: nothing in any direction. Clear overhead.
uniform vec3 tint:source_color=vec3(.2,.17,.18);
uniform vec3 warm:source_color=vec3(.42,.2,.13);
uniform vec2 side=vec2(1.,0.);
uniform float thick=1.;
varying vec3 at;
float hash(vec2 p){vec3 z=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));z+=dot(z,z.yzx+33.33);return fract((z.x+z.y)*z.z);}
float noise(vec2 q){vec2 i=floor(q);vec2 f=fract(q);f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);}
void vertex(){at=VERTEX;}
void fragment(){
	vec2 n=normalize(at.xz);
	float around=n.x*side.x+n.y*side.y;
	float cloud=noise(vec2(n.x*4.+TIME*.05,at.y*.7+n.y*4.))*.62+noise(vec2(n.y*9.-TIME*.07,at.y*1.5+n.x*9.))*.38;
	// The middle of the wall stands 3.5 over the sea.
	float up=at.y+3.5+(cloud-.5)*3.2;
	float a=1.-smoothstep(.9,5.2,up);
	ALBEDO=mix(tint,warm,smoothstep(.45,1.,around)*(1.-smoothstep(.0,2.6,up)))*(.62+.72*cloud);
	ALPHA=a*thick;
}
