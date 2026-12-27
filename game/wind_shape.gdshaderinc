// Different rates across the radius give the outer wisps a little lag.
// The same centerline and rotation drive the dust sheets and lifted grit.
float wind_turns(float t,float layer){
	return t*(.874-.104*layer)+.027*sin(3.71*t+variant);
}
float wind_growth(float t){
	return smoothstep(.034,.952,t);
}
vec2 wind_center(float h,float t){
	vec2 tilt=vec2(.81*sin(2.07*t+3.89*h+variant),.53*cos(4.28*h+1.52*t-variant));
	vec2 wiggle=vec2(cos(t*4.1-7.*h+variant),sin(t*3.19-9.*h-variant));
	vec2 pull=vec2(.197*sin(4.15*t-variant),.143*cos(4.67*t+variant));
	return h*(tilt+.179*wiggle)-forward_axis*(h*h*1.17)+pull*sin(PI*h);
}
vec2 wind_radial(float turn,float h,float t){
	float a=turn*TAU;
	float curl=.089*sin(a*3.+h*7.13-4.9*t)+.057*sin(a*5.-3.81*t-h*4.6);
	return vec2(cos(a),sin(a))*(1.+curl);
}
float wind_width(float h,float layer,float t){
	float bend=.106*sin(10.3*h-5.01*t+variant+.74*layer)+.067*cos(17.*h-4.39*t+1.65*layer);
	float throat=.115+.153*layer;
	float cap=pow(h,1.58)*(1.12+.923*layer);
	float foot=1.-smoothstep(.0,.317,h);
	return (throat+cap+bend)*(.61+.39*wind_growth(t))+.437*foot*foot;
}
float wind_height(float h,float layer,float t){
	return (5.33+.46*layer)*(.32+.68*wind_growth(t))*h;
}
vec3 wind_spot(vec2 delta,float h,float height){
	// The foot hugs the hillside. Rising dust crosses horizontal terrain
	// discontinuities without sticking to mountains as it circles.
	vec2 q=anchor+delta;
	vec3 axis=normal_at(anchor);
	vec3 east=vec3(cos(anchor.x/tide_radius),.0,-sin(anchor.x/tide_radius));
	vec3 south=cross(east,axis);
	vec3 root=axis*(tide_radius+max(.0,altitude(anchor)))+east*delta.x+south*delta.y;
	vec3 foot=normal_at(q)*(tide_radius+max(.0,altitude(q)));
	return mix(foot,root,smoothstep(.02,.23,h))+axis*height;
}
