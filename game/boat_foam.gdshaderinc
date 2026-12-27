// White water of the boats: where the sea lies, and how its foam breaks up. The
// pattern belongs to the water, never to a hull: every sheet reads it at its place on
// the chart, so foam stays behind while a boat slides past it.
global uniform float tide_radius;
global uniform vec4 bounce;
#include "res://tidefield.gdshaderinc"
uniform sampler2D field:filter_linear,repeat_enable;
uniform sampler2D map_ocean:filter_linear_mipmap,repeat_enable;
uniform sampler2D currents:filter_linear_mipmap,repeat_enable;
uniform float now=0.;
float ground(vec2 q){return textureLod(field,q/vec2(256.,128.)+.5+.5/vec2(512.,256.),0.).r;}
vec3 upward(vec2 q){float c=cos(q.y/tide_radius);return vec3(sin(q.x/tide_radius)*c,-sin(q.y/tide_radius),cos(q.x/tide_radius)*c);}
vec2 chart(vec3 u){return vec2(atan(u.x,u.z),-asin(clamp(u.y,-1.,1.)))*tide_radius;}
// A point of the surface, a hand's breadth of light above it for a far eye.
vec3 on_water(vec3 u,float bed,vec3 eye){
	float far=distance(eye,u*tide_radius);
	return u*(tide_radius+swell(u,bed)+.012+min(.05,far*.0011));
}
// x: soft clouds of foam, y: the net of its bubbles.
vec2 weave(vec2 m){
	vec4 soft=texture(currents,m*.137+vec2(.0023,-.0031)*now);
	vec2 bend=.075*(soft.rb-.5);
	float net=texture(map_ocean,m*.31+bend).a*.62+texture(map_ocean,m.yx*vec2(.53,-.53)+bend+.37).a*.38;
	vec4 small=texture(currents,m*.61+bend*2.);
	return vec2(.56*soft.g+.44*small.b,net);
}
// Dense foam closes, thin foam is a net, the last of it single threads.
float foam_soft(vec2 cloth,float dense,float soft){
	float body=smoothstep(1.02-soft-dense*.86,1.38+soft-dense*.86,cloth.x*.95+cloth.y*.42);
	return body*smoothstep(.02,.34,dense);
}
float foam(vec2 cloth,float dense){return foam_soft(cloth,dense,0.);}
vec3 foam_paint(vec2 cloth,float cover){return mix(vec3(.68,.89,.93),vec3(.85,.93,.96),clamp(.25+.75*cover*(.55+.6*cloth.x),0.,1.));}
