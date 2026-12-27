shader_type spatial;
// Four or five torn tongues per fire. Each card has its own height, phase
// and lean, tears off at the tip and bends with the same wind as the smoke.
// Premultiplied, so a flame has body in daylight and still glows at night.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_premul_alpha, fog_disabled, skip_vertex_transform;
uniform sampler2D currents:repeat_enable,filter_linear_mipmap;
uniform sampler2D scene_depth:hint_depth_texture,repeat_disable,filter_nearest;
uniform float time;
uniform float power=1.;
varying vec2 at;
varying float seed;
varying float beat;
varying float thick;
float h(float p){return fract(sin(p*127.1+.7)*43758.55);}
void vertex(){
	vec3 foot=MODEL_MATRIX[3].xyz;
	float size=length(MODEL_MATRIX[1].xyz);
	vec3 up=MODEL_MATRIX[1].xyz/max(.0001,size);
	// Knee to hip high beside a person, as wide as the logs that feed it.
	size*=.52;
	vec3 side=normalize(MODEL_MATRIX[0].xyz);
	vec3 back=normalize(MODEL_MATRIX[2].xyz);
	float id=float(INSTANCE_ID);
	seed=h(id*3.1+floor(dot(foot,vec3(7.3,3.7,5.9))*4.)*.173);
	float b=h(seed*31.+id);
	float v=1.-UV.y;
	float u=UV.x*2.-1.;
	bool main_tongue=INSTANCE_ID==0;
	float t=time*(1.25+.5*b)+seed*17.;
	// Slow surge and quick flicker, never in step with the neighbour.
	beat=.80+.20*sin(t*3.9)*sin(t*1.7+b*5.)+.07*sin(t*11.3);
	float tall=(main_tongue?.90:.44+.34*b)*beat;
	float wide=(main_tongue?.44:.28+.11*seed);
	float angle=id*2.39996+seed*2.;
	float ring=main_tongue?.0:.105+.05*b;
	vec3 wind=normalize(side-back*.33);
	vec3 spot=side*cos(angle)*ring+back*sin(angle)*ring;
	vec3 to_eye=normalize(CAMERA_POSITION_WORLD-foot);
	vec3 right=normalize(cross(up,to_eye)+side*.0001);
	// From above the cards lean toward the screen top, so they never go flat.
	vec3 screen_up=normalize(cross(to_eye,right));
	vec3 rise=normalize(mix(up,screen_up,.42*abs(dot(up,to_eye))));
	float bend=v*v*(.13+.10*sin(t*1.31+b*3.));
	float sway=v*.055*sin(t*5.1-v*4.2+seed*6.);
	vec3 world=foot+size*(spot+rise*(v*tall-.03)+right*(u*wide*.5+sway)+wind*bend+to_eye*.03*id);
	VERTEX=(VIEW_MATRIX*vec4(world,1.)).xyz;
	NORMAL=vec3(.0,.0,1.);
	at=vec2(u,v);
	thick=size;
}
void fragment(){
	float y=at.y;
	float t=time;
	vec2 q=vec2(at.x*.055+seed*3.7,y*.115-t*.185+seed*5.3);
	vec4 slow=texture(currents,q);
	vec4 quick=texture(currents,q*2.3+vec2(.017*slow.g,-t*.13));
	float x=at.x+(slow.b-.5)*1.25*y+(quick.g-.5)*.55*y;
	// Teardrop: narrow foot, belly in the lowest third, open tip.
	float belly=.24+.70*smoothstep(-.06,.26,y)*pow(max(.0,1.-y),.80);
	float body=1.-abs(x)/belly;
	float tear=(.62*slow.a+.50*quick.r+.24*quick.b-.36)*(.30+1.28*y);
	float field=body-tear;
	float cover=smoothstep(.0,.20,field)*smoothstep(.0,.18,y)*(1.-smoothstep(.86,1.,y));
	float heat=clamp(field*1.25,.0,1.)*(1.-.62*y);
	vec3 fire=mix(vec3(1.15,.085,.012),vec3(2.55,.62,.055),smoothstep(.03,.34,heat));
	fire=mix(fire,vec3(3.2,1.72,.42),smoothstep(.30,.62,heat));
	fire=mix(fire,vec3(2.8,1.55,.50),smoothstep(.62,.95,heat)*(1.-smoothstep(.16,.36,y)));
	float depth=textureLod(scene_depth,SCREEN_UV,.0).x;
	vec4 wall=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float soft=smoothstep(.0,.07*thick,VERTEX.z-wall.z/wall.w);
	float a=cover*soft;
	// Thin gas at the edge adds light, the body covers what is behind it.
	ALBEDO=fire*a*(.72+.34*power);
	ALPHA=a*mix(.38,.88,smoothstep(.05,.45,heat));
}
