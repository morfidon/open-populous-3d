shader_type spatial;
// One soft oval where a person meets the ground. The mesh follows the live
// height map, so it lies on a slope, stays on the grass while a body flies
// above it and fades with the height of the feet. Works from MODEL_MATRIX
// alone: a child of each actor here, one MultiMesh in an instanced crowd.
render_mode unshaded, cull_disabled, depth_draw_never, blend_mul, shadows_disabled, fog_disabled, skip_vertex_transform;
global uniform float tide_radius;
uniform sampler2D field:filter_linear,repeat_enable;
uniform float dark=.60;
varying vec2 spot;
varying float weight;
float ground(vec3 u){
	vec2 p=vec2(atan(u.x,u.z),-asin(clamp(u.y,-1.,1.)))*tide_radius;
	return textureLod(field,p/vec2(256.,128.)+.5+.5/vec2(512.,256.),.0).r;
}
void vertex(){
	vec3 foot=MODEL_MATRIX[3].xyz;
	float level=length(foot);
	vec3 u=foot/level;
	float size=length(MODEL_MATRIX[0].xyz);
	vec3 a=MODEL_MATRIX[0].xyz/size;
	vec3 b=normalize(cross(a,u));
	vec3 at=normalize(foot+(a*VERTEX.x+b*VERTEX.z)*size);
	float h=ground(at);
	float gap=level-tide_radius-max(ground(u),.0);
	weight=(1.-smoothstep(.05,1.15,gap))*smoothstep(-.03,.05,h);
	spot=VERTEX.xz/(1.+.55*clamp(gap,.0,1.));
	vec4 eye=VIEW_MATRIX*vec4(at*(tide_radius+max(h,.0)+.014),1.);
	// A few centimetres toward the lens clear the triangles of the hill.
	eye.xyz*=1.-.055/max(1.,length(eye.xyz));
	VERTEX=eye.xyz;
	NORMAL=vec3(.0,.0,1.);
}
void fragment(){
	float d=dot(spot,spot);
	float core=exp2(-7.5*d);
	float skirt=exp2(-2.6*d)*(1.-smoothstep(.55,1.,d));
	float shade=dark*weight*(.62*core+.38*skirt)*(1.-smoothstep(.8,1.,d));
	// Shade on grass is cool, never black.
	ALBEDO=mix(vec3(1.),vec3(.10,.13,.20),shade);
}
