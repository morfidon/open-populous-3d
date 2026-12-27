shader_type spatial;
// A person made of pale light: bright rim, clear middle, slow bands that
// climb the body. Drawn over the lure itself and on the copies that leave it.
render_mode unshaded,blend_mix,depth_draw_never,cull_back,shadows_disabled,fog_disabled;
uniform vec3 tint=vec3(1.,.80,.42);
uniform float now=0.;
uniform float night=0.;
uniform float gain=1.;
uniform float fill=1.;   // 0..1, how far the light has climbed from the feet
uniform float body=.30;
varying float tall;
void vertex(){tall=VERTEX.y;}
void fragment(){
	float side=1.-clamp(abs(dot(normalize(NORMAL),VIEW)),0.,1.);
	float rim=pow(side,1.35);
	vec3 up=normalize((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz);
	float h=length((INV_VIEW_MATRIX*vec4(VERTEX,1.)).xyz)-length(NODE_POSITION_WORLD);
	float bands=.5+.5*sin(h*44.-now*4.2);
	float reach=1.-smoothstep(fill*.62-.12,fill*.62+.02,h);
	float lip=exp2(-pow((h-fill*.62)/.07,2.))*(1.-smoothstep(.96,1.,fill));
	ALBEDO=tint*(.80+1.7*rim+.35*bands)*mix(1.,.72,night)+vec3(1.,.95,.8)*lip;
	ALPHA=clamp(gain*(body+.85*rim+.12*bands*body)*reach+lip*gain,0.,1.);
}
