shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_back,unshaded,shadows_disabled;
// Low cloud around a summit, on a sphere just above the land.
uniform vec2 home;
uniform vec2 crown;
uniform vec2 edge=vec2(60.,33.);
uniform vec3 thirds=vec3(0.);
uniform float now=0.;
uniform float globe=20.;
uniform float night=0.;
uniform sampler2D depth : hint_depth_texture,filter_nearest;
varying vec3 place;
// Whole numbers only: a hash of floats differs in the last bit from one noise
// cell to the next and shows every cell as a hard edged shard.
float hash(ivec2 c){
	uint n=(uint(c.x)*1597334677u)^(uint(c.y)*3812015801u);
	n=(n^(n>>15u))*2246822519u;
	n=n^(n>>13u);
	return float(n&65535u)/65535.;
}
float noise(vec2 p){
	ivec2 i=ivec2(floor(p));vec2 f=fract(p);f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+ivec2(1,0)),f.x),mix(hash(i+ivec2(0,1)),hash(i+ivec2(1,1)),f.x),f.y);
}
float billow(vec2 p){
	float s=0.;float a=.5;
	for(int i=0;i<4;i++){s+=a*noise(p);p=mat2(vec2(1.6,1.2),vec2(-1.2,1.6))*p+3.1;a*=.5;}
	return s;
}
void vertex(){place=VERTEX;}
void fragment(){
	// Same chart as globe.gd coords(): longitude and latitude in world steps.
	vec3 n=normalize(place);
	vec2 chart=vec2(atan(n.x,n.z),-asin(clamp(n.y,-1.,1.)))*globe;
	vec2 drift=vec2(now*.055,now*.021);
	// Looked at from the side, the tops lean towards the eye.
	vec3 east=vec3(n.z,0.,-n.x)/max(.05,length(n.xz));
	vec3 down=cross(east,n);
	vec3 eye=(INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz;
	vec2 lean=vec2(dot(eye,east),dot(eye,down))/max(.3,dot(eye,n));
	float first=billow(chart*.16+drift);
	chart+=lean*(first-.5)*1.5;
	float a=billow(chart*.16+drift);
	float b=billow(chart*.16+drift+vec2(.35,-.45));
	float body=smoothstep(.2,.46,a+.1*noise(chart*.9-drift*2.));
	float free_home=smoothstep(12.5,19.,distance(chart,home)+2.5*(a-.5));
	float free_top=smoothstep(5.2,9.5,distance(chart,crown)+3.*(a-.5));
	vec2 d=chart-crown;
	float turn=atan(d.y,d.x)/6.2831853+.5+.05*(a-.5);
	// West, then south and east, then the north side where the road runs.
	float west=1.-smoothstep(.12,.18,min(turn,1.-turn));
	float south=smoothstep(.5,.54,turn)*(1.-west);
	float north=(1.-west)*(1.-smoothstep(.5,.54,turn));
	float shut=1.-clamp(west*thirds.x+south*thirds.y+north*thirds.z,0.,1.);
	float rim=smoothstep(0.,9.,edge.x-abs(chart.x))*smoothstep(0.,6.,edge.y-abs(chart.y));
	float relief=clamp(.5+(a-b)*2.6,0.,1.);
	vec3 low=mix(vec3(.31,.34,.45),vec3(.055,.07,.12),night);
	vec3 high=mix(vec3(.93,.77,.66),vec3(.24,.29,.42),night);
	ALBEDO=mix(low,high,relief*.75+.25*body);
	// No cut line where hills and towers stand in it.
	vec4 behind=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,texture(depth,SCREEN_UV).r,1.);
	float soft=smoothstep(0.,1.3,VERTEX.z-behind.z/behind.w);
	// Thins out towards the limb of the globe, so no glass dome shows there.
	float limb=smoothstep(.04,.28,dot(eye,n));
	ALPHA=limb*soft*clamp(body*free_home*free_top*rim*smoothstep(0.,1.,shut)*.93,0.,1.);
}
