shader_type spatial;
render_mode blend_mix,cull_disabled,depth_draw_never,shadows_disabled,diffuse_lambert,specular_disabled,skip_vertex_transform;
// The thin seam of foam where the planks meet the sea. Only its place goes with the
// hull. beam: half her width at the water line at twelve places from stern to bow,
// measured as she lies just now; nothing where she is clear of the water.
#include "res://boat_foam.gdshaderinc"
uniform float beam[12];
uniform float power=1.;
uniform float bow=0.;
uniform float rush=0.;       // more of it while she runs into the sea, 0..1
varying vec2 at;
varying vec2 m;
varying vec3 lit;            // straight up, whichever way the sheet is wound
varying float bed;
void vertex(){
	at=UV;
	vec3 u=normalize((MODEL_MATRIX*vec4(VERTEX,1.)).xyz);
	m=chart(u);
	bed=ground(m);
	VERTEX=(VIEW_MATRIX*vec4(on_water(u,bed,CAMERA_POSITION_WORLD),1.)).xyz;
	lit=(VIEW_MATRIX*vec4(u,0.)).xyz;
	NORMAL=lit;
}
void fragment(){
	vec2 cloth=weave(m);
	float s=clamp((at.x+1.65)/.31,0.,10.999);
	int i=int(s);
	float wide=mix(beam[i],beam[i+1],s-float(i));
	float wet=smoothstep(.0,.14,wide);
	float edge=abs(at.y)-wide+.05*(cloth.x-.5);
	float front=smoothstep(.1,1.5,at.x);
	float reach=.055+.06*cloth.x+(.05+.11*front)*bow+.17*rush*cloth.x*1.6;
	float dense=power*wet*exp(-max(edge,0.)/reach)*mix(smoothstep(-.20,-.03,edge),1.,min(1.,rush*2.5))*(.70+.30*front*bow+.13*rush);
	float cover=foam(cloth,dense)*(1.-smoothstep(.60,.78,abs(at.y)))*(1.-smoothstep(-.10,.0,bed));
	ALBEDO=foam_paint(cloth,cover);
	EMISSION=ALBEDO*bounce.rgb*.12;
	ROUGHNESS=1.;
	NORMAL=normalize(lit);
	ALPHA=cover*.80;
}
