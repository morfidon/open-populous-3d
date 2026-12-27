shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, skip_vertex_transform, diffuse_burley, specular_disabled, shadows_disabled;
// Bare trodden soil round a stone or a pen. It lies on the live ground, so it
// follows every bank, and breaks up into the grass at its edge.
global uniform float tide_radius;
global uniform vec4 bounce;
uniform sampler2D field : filter_linear,repeat_enable;
uniform sampler2D currents : repeat_enable,filter_linear_mipmap_anisotropic;
// Kept by climate.gd: x night, z snow, w rain.
uniform vec4 climate;
// x bare out to here, y width of the ragged edge, z how strong, w where the wall stands
instance uniform vec4 ground=vec4(1.,.6,1.,.6);
varying vec2 delta;
varying vec2 chart;
float high(vec2 q){return max(0.,textureLod(field,q/vec2(256.,128.)+.5+.5/vec2(512.,256.),0.).r);}
void vertex(){
	vec3 centre=normalize(MODEL_MATRIX[3].xyz);
	vec2 p=vec2(atan(centre.x,centre.z),-asin(clamp(centre.y,-1.,1.)))*tide_radius;
	vec2 q=floor(p*2.)*.5+VERTEX.xz;
	float h=high(q);
	vec2 u=q/tide_radius;
	vec3 up=vec3(sin(u.x)*cos(u.y),-sin(u.y),cos(u.x)*cos(u.y));
	vec3 east=vec3(cos(u.x),0.,-sin(u.x));
	vec3 south=cross(east,up);
	delta=q-p;
	delta.x*=max(.44,cos(u.y));
	chart=q;
	// The patch has the very triangles of the ground (foot_soil.gd), so a hair's
	// breadth is enough, and the feet of what stands on it stay in the open.
	VERTEX=(VIEW_MATRIX*vec4(up*(tide_radius+h+.012),1.)).xyz;
	NORMAL=mat3(VIEW_MATRIX)*normalize(up-east*(high(q+vec2(.5,0.))-high(q-vec2(.5,0.)))-south*(high(q+vec2(0.,.5))-high(q-vec2(0.,.5))));
}
void fragment(){
	float r=length(delta);
	vec4 big=texture(currents,chart*.21);
	vec4 fine=texture(currents,chart*.83+.3*big.rg);
	float rag=.55*big.r+.45*fine.g;
	// Feet and rain leave tongues of soil, never a circle.
	float bare=1.-smoothstep(-.5,.5,(r-ground.x)/ground.y+2.6*(rag-.5));
	bare*=1.-smoothstep(ground.x+ground.y*1.1,ground.x+ground.y*1.7,r);
	float tuft=smoothstep(.56,.70,.5*fine.b+.5*fine.r)*smoothstep(.35,1.,r/ground.x);
	float a=bare*(1.-.75*tuft)*ground.z*(1.-.8*climate.z);
	vec3 soil=mix(vec3(.082,.050,.026),vec3(.190,.128,.066),clamp(.55*fine.g+.45*big.b+.35*(fine.r-.5),0.,1.));
	// The shade where wood or stone goes into the ground.
	float contact=exp2(-pow((r-ground.w)/.17,2.));
	soil*=1.-.5*contact;
	soil*=1.-.35*climate.w;
	ALBEDO=soil;
	EMISSION=(.006+soil*.10)*bounce.rgb;
	ROUGHNESS=.95;
	ALPHA=clamp(max(a,contact*.55*ground.z*(1.-climate.z)),0.,.94);
}
