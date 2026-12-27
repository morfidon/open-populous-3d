shader_type spatial;
render_mode blend_mix,cull_disabled,depth_draw_never,shadows_disabled,diffuse_lambert,specular_disabled,skip_vertex_transform;
// What a boat leaves on the sea: a ribbon laid through the places its stern has
// been. It widens and breaks up with its age; nothing in it knows the hull.
#include "res://boat_foam.gdshaderinc"
uniform vec4 path[36];       // place on the chart, second it was laid, strength; the stern first
uniform float first=0.;      // metres from the stern to the place laid last
uniform float gap=.28;
uniform float size=1.;       // length of the boat, 1 for a skiff of the fleet
uniform float slow=1.;       // under 1: a slow boat, her water calms later
varying vec2 m;
varying vec3 lit;            // straight up, whichever way the sheet is wound
varying vec4 own;            // metres off the middle, age, strength, water under it
vec2 aim(int i){
	vec2 d=path[max(i-1,0)].xy-path[min(i==0?2:i+1,35)].xy;
	return d/max(length(d),1e-4);
}
void vertex(){
	// UV.x counts the places, UV.y runs across from -1 to 1.
	int i=min(int(UV.x),34);
	float f=UV.x-float(i);
	vec4 a=path[i];
	vec4 b=path[i+1];
	vec2 ta=aim(i);
	vec2 tb=aim(i+1);
	float span=distance(a.xy,b.xy);
	float f2=f*f;
	float f3=f2*f;
	vec2 q=(2.*f3-3.*f2+1.)*a.xy+(3.*f2-2.*f3)*b.xy-(f3-2.*f2+f)*span*ta-(f3-f2)*span*tb;
	vec2 way=mix(ta,tb,f);
	float narrow=max(.2,cos(q.y/tide_radius));
	vec2 side=vec2(-way.y,way.x*narrow);
	side/=max(length(side),1e-4);
	float age=max(0.,now-mix(a.z,b.z,f))*slow;
	float half_wide=.45+.86*(1.-exp(-age*.5));
	float off=UV.y*half_wide;
	q+=vec2(side.x/narrow,side.y)*off*size;
	float gone=i==0?first*f:first+(UV.x-1.)*gap;
	m=q;
	vec3 u=upward(q);
	float bed=ground(q);
	// Nothing at the very first place: beyond it lie the empty ones, all on one spot.
	float laid=b.z<-90.?0.:mix(a.w,b.w,f);
	own=vec4(off,age,laid*(1.-smoothstep(6.4,9.2,gone)),bed);
	VERTEX=(VIEW_MATRIX*vec4(on_water(u,bed,CAMERA_POSITION_WORLD),1.)).xyz;
	lit=(VIEW_MATRIX*vec4(u,0.)).xyz;
	NORMAL=lit;
}
void fragment(){
	float age=own.y;
	vec2 cloth=weave(m);
	float off=abs(own.x)+.16*(cloth.x-.5)*(1.+.5*age);
	float open=1.-exp(-age*.5);
	float middle=.15+.52*open;
	float arm=.17+.82*open;
	float churn=.90*(1.-smoothstep(middle*.35,middle,off))*exp(-age*.38);
	float t=(off-arm)/(.075+.055*age);
	float line=exp(-t*t)*exp(-age*.50)*.80;
	float dense=own.z*max(churn,line)*(1.-smoothstep(2.4,5.,age));
	float cover=foam(cloth,dense);
	cover*=(1.-smoothstep(-.10,.0,own.w))*(1.-smoothstep(.85,1.,abs(own.x)/(.45+.86*open)));
	ALBEDO=foam_paint(cloth,cover);
	EMISSION=ALBEDO*bounce.rgb*.12;
	ROUGHNESS=1.;
	NORMAL=normalize(lit);
	ALPHA=cover*.74;
}
