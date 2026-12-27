shader_type spatial;
render_mode blend_mix,cull_disabled,depth_draw_never,shadows_disabled,diffuse_lambert,specular_disabled,skip_vertex_transform;
// Where a hull has struck the sea: churned water that spreads, opens in the middle
// and dissolves. It lies on the water and stays there when the boat has gone on.
#include "res://boat_foam.gdshaderinc"
uniform float age=0.;
uniform float size=1.5;      // metres it reaches in the end
uniform vec4 rim=vec4(0.);   // end of the ramp on the chart, and the way that leads off it
varying vec2 at;
varying vec2 m;
varying vec3 lit;            // straight up, whichever way the sheet is wound
varying float bed;
void vertex(){
	at=UV*size*1.25;
	vec3 u=normalize((MODEL_MATRIX*vec4(VERTEX.xz*size*1.25,0.,1.).xzyw).xyz);
	m=chart(u);
	bed=ground(m);
	VERTEX=(VIEW_MATRIX*vec4(on_water(u,bed,CAMERA_POSITION_WORLD),1.)).xyz;
	lit=(VIEW_MATRIX*vec4(u,0.)).xyz;
	NORMAL=lit;
}
void fragment(){
	vec2 cloth=weave(m);
	float r=length(at)+.42*(cloth.x-.5)*min(1.,.3+age);
	float grown=size*(.24+.76*(1.-exp(-age*1.25)));
	float body=1.-smoothstep(grown*.45,grown,r);
	float t=(r-grown*.82)/(.12+.13*grown);
	float dense=max(body*.82*exp(-age*.62),exp(-t*t)*.72*exp(-age*.50));
	dense*=smoothstep(-.02,.34,age)*(1.-smoothstep(1.7,3.4,age));
	// The planks of the ramp shed their water at once; beside and behind them it stays.
	vec2 off=m-rim.xy;
	float planks=(1.-smoothstep(-.10,.45,dot(off,rim.zw)))*(1.-smoothstep(.55,1.,abs(dot(off,vec2(-rim.w,rim.z)))))*dot(rim.zw,rim.zw);
	dense*=1.-planks*smoothstep(.12,.60,age);
	float cover=foam_soft(cloth,dense,.07)*(1.-smoothstep(-.10,.0,bed))*(1.-smoothstep(size*1.05,size*1.22,length(at)));
	ALBEDO=foam_paint(cloth,cover);
	EMISSION=ALBEDO*bounce.rgb*.12;
	ROUGHNESS=1.;
	NORMAL=normalize(lit);
	ALPHA=cover*.80;
}
