// The three grounds of the land, readable per vertex, so grass grows out of its own colour.
// Needs grass_color.gdshaderinc. Returns shares: x green, y straw, z bare soil.
vec3 turf_mix(vec4 meadow,vec4 tufts,vec4 wide,float hi_b,float loam,float slope_v,float trail_v,float growth_v,out vec3 green,out vec3 straw){
	float sunlit=field_sun(meadow,tufts);
	float md=.57*tufts.g+.43*tufts.b;
	float dry=smoothstep(.30,.69,.52*loam+.25*meadow.b+.16*meadow.g+.07*tufts.a);
	float clump=.52*wide.b+.30*hi_b+.09;
	float relief=smoothstep(.26,.72,clump);
	float parch=dry*.62+.30*(wide.a-.45)+.16*(1.-md)-.13*growth_v;
	float open_v=1.-smoothstep(.31,.77,slope_v);
	float worn=clamp(max(trail_v,smoothstep(.40,.74,slope_v+.24*(wide.a-.5)))
		+.50*smoothstep(.61,.86,.52*loam+.30*wide.a+.18*tufts.r)*open_v,0.,1.);
	vec3 share=vec3(1.02-worn*.94-.62*smoothstep(.34,.66,parch),(1.-worn*.88)*smoothstep(.26,.70,parch),worn*1.06);
	vec3 top=vec3(relief,.30+.85*wide.a*hi_b,.45)*.62+clamp(share,0.,1.2);
	float crest=max(top.x,max(top.y,top.z))-.17;
	vec3 w=max(top-crest,vec3(0.));
	w/=max(.0001,w.x+w.y+w.z);
	green=mix(vec3(.036,.074,.019),vec3(.094,.136,.031),.55*sunlit+.45*wide.b);
	green=mix(green,vec3(.052,.112,.030),.50*growth_v+.18*meadow.r);
	straw=mix(vec3(.108,.094,.030),vec3(.238,.192,.075),.60*wide.b+.40*wide.a);
	return w;
}
