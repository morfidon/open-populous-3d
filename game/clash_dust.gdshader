shader_type spatial;
// Dust at the feet of a clash. Low cards that lie behind the ankles, never
// over a body: every card steps back from the eye and stays under knee height.
// The whole life of a card is solved here from its birth record.
//   MODEL_MATRIX = ground frame at the birth point, INSTANCE_CUSTOM = birth, seed, life, strength
render_mode cull_disabled, depth_draw_never, shadows_disabled, specular_disabled, diffuse_lambert_wrap, skip_vertex_transform;
global uniform vec4 forest_weather;
uniform sampler2D currents:repeat_enable,filter_linear_mipmap;
uniform sampler2D scene_depth:hint_depth_texture,repeat_disable,filter_nearest;
uniform float clock;
uniform vec3 tone:source_color=vec3(.60,.50,.37);
varying vec2 at;
varying flat float seed;
varying flat float level;
varying flat float ripe;
void vertex(){
	float age=clock-INSTANCE_CUSTOM.x;
	float t=age/max(.01,INSTANCE_CUSTOM.z);
	VERTEX=vec3(.0,.0,10.);
	level=.0;
	if(t>=.0 && t<1.){
		seed=INSTANCE_CUSTOM.y;
		vec3 foot=MODEL_MATRIX[3].xyz;
		vec3 up=normalize(foot);
		float a=seed*39.7;
		vec3 out_dir=MODEL_MATRIX[0].xyz*cos(a)+MODEL_MATRIX[2].xyz*sin(a);
		float run=1.-exp2(-3.*t);
		vec3 wind=MODEL_MATRIX[0].xyz*forest_weather.z+MODEL_MATRIX[2].xyz*forest_weather.w;
		float wide=mix(.26,.78+.34*fract(seed*17.3),run);
		vec3 spot=foot+out_dir*run*.34+wind*t*.16+up*(wide*.10+.05*t);
		vec3 to_eye=normalize(CAMERA_POSITION_WORLD-spot);
		spot-=(to_eye-up*dot(to_eye,up))*.40;
		vec3 right=normalize(cross(up,to_eye));
		vec3 rise=normalize(cross(to_eye,right));
		vec2 q=UV*2.-1.;
		VERTEX=(VIEW_MATRIX*vec4(spot+right*q.x*wide-rise*q.y*wide*.20,1.)).xyz;
		NORMAL=normalize(mat3(VIEW_MATRIX)*up);
		at=q;
		ripe=t;
		level=INSTANCE_CUSTOM.w*smoothstep(.0,.12,t)*pow(1.-t,1.5);
	}
}
void fragment(){
	vec2 p=at;
	vec4 grain=texture(currents,p*vec2(.16,.11)+vec2(seed*7.1,seed*3.3-ripe*.10));
	vec4 fine=texture(currents,p*vec2(.37,.26)+vec2(seed*2.9+ripe*.06,seed*9.7));
	float d=length(p+(grain.rg-.5)*.55);
	float body=1.-smoothstep(.18,.98,d+(fine.b-.5)*.42);
	float depth=textureLod(scene_depth,SCREEN_UV,.0).x;
	vec4 wall=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float soft=smoothstep(.0,.16,VERTEX.z-wall.z/wall.w);
	ALBEDO=tone*(.86+.28*grain.a);
	ROUGHNESS=1.;
	ALPHA=min(.35,body*soft*level*.9);
}
