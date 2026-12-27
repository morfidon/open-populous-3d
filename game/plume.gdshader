shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled,shadows_disabled;
// Continuous flow streamlines. Overlap the three densities through the
// plume's depth while keeping their bases on the same fire.
uniform sampler2D currents : repeat_enable,filter_linear_mipmap;
uniform sampler2D scene_depth : hint_depth_texture,repeat_disable,filter_nearest;
uniform float time;
uniform float power=1.;
uniform float strength=1.;
instance uniform float density=1.;
instance uniform float steam=0.;
varying vec3 plume;
varying vec2 drift;
varying float column;
varying float hot;
varying float unit_size;
void vertex(){
	vec3 foot=MODEL_MATRIX[3].xyz;
	unit_size=max(.001,length(MODEL_MATRIX[1].xyz));
	hot=smoothstep(1.42,2.38,unit_size);
	vec3 up=normalize(MODEL_MATRIX[1].xyz);
	vec3 side=normalize(MODEL_MATRIX[0].xyz);
	vec3 back=normalize(MODEL_MATRIX[2].xyz);
	vec3 eye=normalize(CAMERA_POSITION_WORLD-foot);
	vec3 facing=normalize(eye+back*.024);
	vec3 tangent=cross(up,facing);
	vec3 right=normalize(mix(side,normalize(tangent+side*.001),smoothstep(.0,.11,length(tangent)))+.005*back);
	vec3 wind=normalize(side-back*.33);
	float j=float(INSTANCE_ID)-1.;
	float v=1.-UV.y;
	float u=UV.x*2.-1.;
	float seed=dot(foot,vec3(3.43,7.53,5.24));
	float t=time*mix(1.,.52,hot);
	float a=2.37*v-1.10*t+seed;
	float b=8.1*v-1.76*t+seed*.49;
	float twist=sin(a)*.12+sin(b)*.09;
	// Thin where it leaves the flame. Only a burning house starts broad.
	float span=mix(.034+.17*v+.40*v*v,.113+.305*v+.318*v*v,hot);
	float height=.15+2.86*v+steam*.27;
	vec3 center=up*height+wind*v*(.1+.63*v+twist)+back*v*(.096*sin(b)+.14*sin(a));
	center+=right*span*.224*sin(j*3.1+b*.96)+facing*span*j*.36;
	center+=right*(.054*j*v+.12*sin(2.1*b)*v);
	// Avoid flattening to a line in steep overhead views.
	vec3 world=foot+unit_size*(center+right*span*u+normalize(cross(facing,right))*.055*j*v);
	VERTEX=transpose(mat3(side,up,back))*(world-foot)/unit_size;
	plume=vec3(u,v,j);
	drift=vec2(seed*.13+.034*j-.008*t,seed*.044-.037*t-.12*j);
	column=t;
}
void fragment(){
	float y=plume.y;
	float x=plume.x;
	float j=plume.z;
	vec2 coord=drift+vec2(x*(.021+.025*y),y*.155);
	vec4 curl=texture(currents,coord);
	vec2 folded=coord*2.7+.033*(curl.ba-.49)+vec2(.014,-.028)*column;
	vec4 wisps=texture(currents,folded);
	vec2 slow=vec2(-.024,.012)*column;
	vec4 grit=texture(currents,folded*3.1+slow);
	float push=1.36*(curl.b-.49)+.44*(wisps.g-.5);
	float axis=x-push*smoothstep(-.05,.34,y);
	float core=exp(-mix(5.5,2.8,y)*axis*axis);
	float rot=.44*curl.a+.28*wisps.b+.16*wisps.a+.12*grit.b;
	float flow=smoothstep(.22,.74,rot+.15*core-.047*abs(j));
	float cloud=core*flow*(.42+.85*flow);
	float envelope=smoothstep(.0,mix(.20,.106,hot),y)*(1.-smoothstep(mix(.12,.22,hot),mix(.80,1.,hot),y))*(1.-smoothstep(mix(.08,.74,hot),1.,abs(x)));
	envelope*=mix(.80,1.,hot);
	float glow=exp(-y*8.4)*(1.-steam);
	float light=.61+.37*rot+.18*(wisps.r-.5);
	vec3 tint=mix(vec3(.33,.31,.29),vec3(.183,.216,.285),power);
	tint=mix(tint,vec3(.083,.071,.079),hot*.78);
	tint=mix(tint,vec3(.53,.69,.76),steam);
	tint+=vec3(.94,.307,.083)*glow;
	float depth=textureLod(scene_depth,SCREEN_UV,0.).x;
	vec4 surface=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float gap=-surface.z/surface.w+VERTEX.z;
	float air=smoothstep(.0,unit_size*.166,gap);
	float close=smoothstep(.8,2.52,-VERTEX.z);
	ALBEDO=light*tint;
	ALPHA=air*close*envelope*cloud*density*(.28+.11*hot+.18*steam)*strength;
}
