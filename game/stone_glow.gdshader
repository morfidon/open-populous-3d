shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
// The glow on the water where a burning stone will come down. k runs 0..1.
uniform float k=0.;
void fragment(){
	float r=length(UV-.5)*2.;
	float edge=mix(1.,.34,k);
	float ring=exp(-pow((r-edge)*9.,2.))*.85;
	float body=smoothstep(edge,0.,r)*k*.55;
	float a=(ring*(.35+.65*k)+body)*smoothstep(0.,.12,k)*(1.-smoothstep(.96,1.,r));
	ALBEDO=mix(vec3(1.5,.3,.05),vec3(2.4,1.05,.3),k)*a;
	ALPHA=clamp(a,0.,1.);
}
