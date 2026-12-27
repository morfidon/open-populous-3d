shader_type spatial;
// A banner of light: cloth that burns from the staff outward.
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled,shadows_disabled;
uniform sampler2D foam_map:filter_linear_mipmap,repeat_enable;
uniform float now;
uniform float gain=1.;
uniform bool red=false;
varying vec2 at;
varying float fold;
void vertex(){
	at=VERTEX.xy;
	float x=VERTEX.x;
	float wave=sin(x*6.5-now*7.5+VERTEX.y*1.4)*.20*x+sin(x*13.-now*11.)*.05*x;
	fold=cos(x*6.5-now*7.5+VERTEX.y*1.4)*x;
	float up=smoothstep(0.,.42,now);
	VERTEX=vec3(x*1.75*smoothstep(.12,.55,now),(1.9+VERTEX.y*1.15-.18*x*x)*up,wave);
}
void fragment(){
	float n=texture(foam_map,vec2(at.x*.5-now*.35,at.y*.4)).b;
	float hem=smoothstep(0.,.10,at.y)*(1.-smoothstep(.90,1.,at.y));
	float tail=1.-smoothstep(.72,1.02,at.x+.22*(n-.4)+.25*(1.-abs(at.y*2.-1.)));
	vec3 dye=red?vec3(1.5,.22,.06):vec3(1.55,.86,.20);
	vec3 c=dye*(.62+.42*fold+.35*n);
	c+=vec3(1.5,1.05,.45)*(1.-smoothstep(.0,.07,min(at.y,1.-at.y)))*.7;
	float mark=smoothstep(.20,.17,abs(length((at-vec2(.36,.5))*vec2(1.5,1.))-.22)*2.4);
	c=mix(c,vec3(2.1,1.8,1.1),mark*.8);
	ALBEDO=c;
	ALPHA=gain*hem*tail*.93*smoothstep(-.02,.03,at.x);
}
