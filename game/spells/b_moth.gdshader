shader_type spatial;
// Violet moths that circle one head.
render_mode unshaded,blend_add,depth_draw_never,cull_disabled,shadows_disabled,skip_vertex_transform,fog_disabled;
uniform float now;
uniform vec3 centre;
uniform vec3 up;
uniform float gain=1.;
varying vec2 at;
varying flat vec4 tone;
void vertex(){
	float i=float(INSTANCE_ID);
	float moth=floor(i/7.);
	float lag=mod(i,7.);
	float t=now-lag*.035;
	float a=t*(2.6+.5*moth)+moth*2.1;
	vec3 e=normalize(cross(up,vec3(.13,.97,.21)));
	vec3 f=cross(up,e);
	float rad=.42+.05*sin(t*1.7+moth);
	vec3 p=centre+e*cos(a)*rad+f*sin(a)*rad+up*(.10*sin(t*3.1+moth*2.)+.06*moth);
	vec3 v=(VIEW_MATRIX*vec4(p,1.)).xyz;
	at=VERTEX.xy*2.;
	float w=max(.075*(1.-lag*.11),-v.z*.0019*(1.-lag*.1));
	float beat=.55+.45*abs(sin(now*17.+moth));
	v.xy+=at*w*vec2(lag<.5?1.+.5*beat:1.,1.)*1.5;
	VERTEX=v;
	tone=vec4(mix(vec3(1.25,.62,2.5),vec3(.48,.18,1.6),lag/6.),gain*(1.-lag/7.));
}
void fragment(){
	float r=dot(at,at);
	float core=exp2(-18.*r);
	ALBEDO=tone.rgb*(core*.9+.5*exp2(-5.*r));
	ALPHA=tone.a*(core+.35*exp2(-5.*r))*(1.-smoothstep(.6,1.,r));
}
