shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
global uniform float tide_radius;
#include "tidefield.gdshaderinc"
uniform sampler2D field:filter_linear,repeat_enable;
uniform vec2 anchor;
uniform vec2 forward_axis;
uniform vec3 sun;
uniform float breadth;
uniform float phase_time;
uniform float left;
uniform float density=1.;
uniform bool water=false;
uniform int blocked=0;
varying vec3 projection;
varying float height;
void vertex(){
	// Snap the lattice to the terrain grid. Only its tint moves.
	vec2 q=floor(anchor*2.)*.5+(VERTEX.xy-.5)*16.;
	vec2 ll=q/tide_radius;
	vec3 up=vec3(sin(ll.x)*cos(ll.y),-sin(ll.y),cos(ll.x)*cos(ll.y));
	vec3 az=vec3(cos(ll.x),.0,-sin(ll.x));
	vec3 south=cross(az,up);
	vec2 direction=vec2(dot(az,sun),dot(south,sun));
	float daylight=clamp(.25+.96*dot(up,sun),.0,1.);
	vec2 uv=q/vec2(256.,128.)+.5+.5/vec2(512.,256.);
	height=textureLod(field,uv,.0).r;
	vec2 relative=q-anchor+direction*(water?1.27:.66);
	vec2 across=vec2(-forward_axis.y,forward_axis.x);
	projection=vec3(dot(relative,forward_axis),dot(relative,across),daylight);
	float h=max(.0,height)+swell(up,height)+.031;
	VERTEX=up*(tide_radius+h)-MODEL_MATRIX[3].xyz;
}
void fragment(){
	float x=projection.x;
	float y=projection.y;
	float exposure=projection.z;
	float skirt;
	if(water){
		float side=y/breadth;
		float tilt=side*side+.19*sin(phase_time*2.7+.86*y);
		int lane=clamp(int(round(side*5.))+5,0,10);
		float alive=(blocked&(1<<lane))!=0?.0:1.;
		float toe=1.-smoothstep(.022,3.65,abs(x+tilt+.96));
		skirt=alive*toe*(1.-smoothstep(.31,.97,abs(side)))*(1.-smoothstep(2.48,3.36,height));
	}else{
		float r=length(projection.xy);
		skirt=(1.-smoothstep(.0,breadth*.861,r))*(.91+.09*sin(r*7.9+phase_time*5.1));
	}
	float wet=smoothstep(-.24,.14,height);
	float ramp=smoothstep(.0,.86,phase_time)*smoothstep(.0,1.24,left);
	ALBEDO=mix(vec3(.002,.021,.054),vec3(.016,.039,.043),wet);
	ALPHA=skirt*(.12+.229*exposure)*ramp*density;
}
