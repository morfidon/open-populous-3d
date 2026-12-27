shader_type spatial;
// Lamplight that spills out of a door and lies on the ground. No light node.
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled, fog_disabled, skip_vertex_transform;
global uniform float tide_radius;
uniform sampler2D field:filter_linear,repeat_enable;
instance uniform float level=0.;
varying vec2 spot;
float ground(vec3 u){
	vec2 p=vec2(atan(u.x,u.z),-asin(clamp(u.y,-1.,1.)))*tide_radius;
	return textureLod(field,p/vec2(256.,128.)+.5+.5/vec2(512.,256.),.0).r;
}
void vertex(){
	vec3 foot=MODEL_MATRIX[3].xyz;
	vec3 u=normalize(foot);
	float size=length(MODEL_MATRIX[0].xyz);
	vec3 a=MODEL_MATRIX[0].xyz/size;
	vec3 b=normalize(cross(a,u));
	vec3 at=normalize(foot+(a*VERTEX.x+b*VERTEX.z)*size);
	spot=VERTEX.xz;
	vec4 eye=VIEW_MATRIX*vec4(at*(tide_radius+max(ground(at),.0)+.02),1.);
	// The ground mesh is coarser than the height field: stay clear of its
	// ridges. The inner cut below keeps the light off the house wall.
	eye.xyz*=1.-.15/max(1.,length(eye.xyz));
	VERTEX=eye.xyz;
	NORMAL=vec3(.0,.0,1.);
}
void fragment(){
	float d=dot(spot,spot);
	// The house itself stands in the middle: light starts at its wall.
	float fall=exp2(-2.6*d)*(1.-smoothstep(.35,1.,d))*smoothstep(.13,.27,d);
	ALBEDO=vec3(.44,.175,.042)*level;
	ALPHA=fall;
}
