shader_type spatial;
// The light of a beacon in the evening haze. UV.x: 0 at the lamp, 1 far out. UV.y across.
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
uniform float gain=1.;
varying float near;
void vertex(){
	// It never washes over the lens itself.
	near=smoothstep(7.,15.,length((MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz));
}
uniform vec3 tint=vec3(1.,.70,.34);
uniform sampler2D currents:filter_linear_mipmap,repeat_enable;
void fragment(){
	float y=abs(UV.y*2.-1.);
	float haze=.7+.5*texture(currents,vec2(UV.x*1.3-TIME*.03,UV.y*.4+TIME*.02)).r;
	float body=pow(1.-y,2.2)*smoothstep(0.,.03,UV.x)*pow(1.-UV.x,1.5);
	ALBEDO=tint*body*haze*gain*near;
}
