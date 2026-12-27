shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;
global uniform float tide_radius;
#include "tidefield.gdshaderinc"
uniform sampler2D field:filter_linear,repeat_enable;
uniform vec2 source;
uniform vec2 axis;
uniform float breadth;
uniform float travel;
uniform float level;
uniform float clock;
uniform bool guide=true;
uniform bool enemy=false;
varying vec2 xy;
varying float distance_up;
void vertex(){
	vec2 p=floor((source+axis*travel*.5)*2.)*.5+(VERTEX.xy-.5)*32.;
	float h=textureLod(field,p/vec2(256.,128.)+.5+.5/vec2(512.,256.),0.).r;
	vec2 ll=p/tide_radius;
	vec3 up=vec3(sin(ll.x)*cos(ll.y),-sin(ll.y),cos(ll.x)*cos(ll.y));
	distance_up=h;
	xy=vec2(dot(p-source,axis),dot(p-source,vec2(-axis.y,axis.x)));
	VERTEX=up*(tide_radius+max(.0,h)+swell(up,h)+.054)-MODEL_MATRIX[3].xyz;
}
float line(float d,float w,float ant){
	float k=max(w,ant*.56);
	return (1.-smoothstep(.0,k+ant*.81,abs(d)))*.69+.33*exp2(-.65*d*d/(4.*k*k));
}
void fragment(){
	float across=abs(xy.y);
	float w=breadth-across;
	float x=xy.x+.48*xy.y*xy.y/(breadth*breadth);
	float src=x;
	float dest=travel-x;
	float t=clock*2.7;
	float ant=max(.011,.62*(fwidth(xy.x)+fwidth(xy.y)));
	float ripple=.33+.67*smoothstep(-.63,.43,cos(x*2.43-t*2.43));
	float fade=smoothstep(-.26,.42,min(src,dest));
	float rounding=smoothstep(.0,.96,min(src,dest)+w*.134);
	float boundary=line(w-.6*(1.-rounding),.035,ant)*ripple*fade*rounding;
	float c=abs(fract((x-t)*.288+.15*across+.5)-.5)*3.47;
	float arrows=line(c,.089,ant)*(1.-smoothstep(.62,1.18,across))*smoothstep(.04,1.74,min(src,dest));
	float taper=smoothstep(.0,1.11,w);
	float ends=(line(src-.41*(1.-taper),.058,ant)*.7+line(dest-.41*(1.-taper),.032,ant)*.4)*taper;
	ends*=1.-smoothstep(-.18,.27,-w);
	float body=.026*fade*smoothstep(-.28,.75,w);
	float tint=1.-smoothstep(2.42,3.54,distance_up);
	float mask=guide?.736:.58;
	ALBEDO=enemy?vec3(1.71,.19,.031):mix(vec3(.021,1.05,1.46),vec3(.39,1.31,1.42),arrows);
	ALPHA=min(.78,body+.61*boundary+.68*arrows+.66*ends)*level*tint*mask;
}
