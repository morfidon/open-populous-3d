shader_type spatial;
// A short rainbow in the last drops of a cleansing rain.
render_mode unshaded,blend_add,depth_draw_never,cull_disabled,shadows_disabled,fog_disabled;
uniform float gain=0.;
varying vec2 at;
void vertex(){at=VERTEX.xy*2.;}
void fragment(){
	float r=length(at);
	float k=(r-.80)/.16;
	vec3 c=clamp(vec3(1.5-abs(k*4.-3.4),1.4-abs(k*4.-2.),1.5-abs(k*4.-.6)),0.,1.);
	c+=vec3(.25,0.,.35)*(1.-smoothstep(0.,.25,k));
	ALBEDO=c*c;
	ALPHA=gain*smoothstep(0.,.2,k)*(1.-smoothstep(.8,1.,k))*smoothstep(-.02,.35,at.y)*.38;
}
