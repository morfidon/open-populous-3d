shader_type spatial;
// A thin shell of cloud seen only from outside the air. Lit by the same
// sun as the ground; on the night side it goes dark and hides a little light.
render_mode unshaded,blend_mix,depth_draw_never,depth_test_disabled,shadows_disabled,cull_back;
uniform sampler2D currents : repeat_enable,filter_linear_mipmap;
uniform vec3 star;
uniform float gain;
uniform float hours;
uniform float wet;
uniform sampler2D clearing : repeat_enable,filter_linear,hint_default_black;
varying vec3 n;
void vertex(){n=normalize(VERTEX);}
void fragment(){
	vec3 u=normalize(n);
	vec2 m=vec2(atan(u.x,u.z+.00001),asin(clamp(u.y,-1.,1.)));
	vec2 uv=m*.47746483+vec2(-.00186,-.00094)*hours+vec2(.286,.148);
	// Derivatives break at the date line: pick the level by hand.
	float px=length(fwidth(u))*.47746483*512.;
	float lod=clamp(log2(max(px,.001)),.0,5.);
	// Weather systems: three bends of the same field, broad to fine. All
	// longitude factors are thirds, so the date line stays closed.
	vec4 broad=textureLod(currents,uv*.33333333+vec2(.0,.13),max(2.5,lod-1.5));
	// Little bend and even scales: puffs in loose fields, not combed smears.
	vec2 q=uv+.06*(broad.rg-.5);
	vec4 n1=textureLod(currents,q*vec2(1.33333333,1.66666667),max(1.6,lod-.5));
	q+=.02*(n1.rg-.5);
	vec4 n2=textureLod(currents,q*vec2(3.66666667,4.),max(1.,lod+.3));
	vec4 n3=textureLod(currents,q*vec2(9.33333333,9.66666667),max(1.,lod+1.));
	float body=.46*n1.b+.34*n2.b+.20*n3.b+.30*(broad.b-.5)+.10*wet;
	float a=smoothstep(.50,.72,body)*.50;
	// Homes stay readable: the air is clear over every settlement.
	a*=1.-.88*texture(clearing,vec2(m.x*.15915494,-m.y*.31830989)+.5).r;
	// Poles pinch the chart: thin the shell out there.
	a*=1.-smoothstep(.86,.97,abs(u.y));
	float key=dot(u,star);
	float day=smoothstep(-.10,.24,key);
	float band=smoothstep(-.12,.03,key)*(1.-smoothstep(.03,.24,key));
	vec3 light=mix(vec3(.010,.017,.040),vec3(.98,.97,.95),day)+vec3(.62,.20,.04)*band;
	light*=.80+.30*smoothstep(.5,.8,body);
	float face=clamp(dot(NORMAL,VIEW),.0,1.);
	ALBEDO=light;
	ALPHA=a*gain*smoothstep(.0,.30,face)*mix(.45,.95,day);
}
