shader_type spatial;
// Smoke with a body. Billows keep their size while they rise, are lit from
// the sun side, start dark over the fire and end in the colour of the sky.
// column 0: brazier or cooking hearth. column 1: a burning house, tall
// enough to be seen from across the island. Same mesh as plume.gdshader.
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled,shadows_disabled;
uniform sampler2D currents:repeat_enable,filter_linear_mipmap;
uniform sampler2D scene_depth:hint_depth_texture,repeat_disable,filter_nearest;
uniform float time;
uniform float power=1.;
uniform float strength=1.;
global uniform vec4 bounce;
global uniform vec4 amber_edge;
global uniform vec4 sun_color;
instance uniform float density=1.;
instance uniform float steam=0.;
instance uniform float column=0.;
instance uniform float hearth=0.;
varying vec3 plume;
varying vec2 metre;
varying float unit_size;
varying float hot;
void vertex(){
	vec3 foot=MODEL_MATRIX[3].xyz;
	unit_size=max(.001,length(MODEL_MATRIX[1].xyz));
	hot=smoothstep(1.42,2.38,unit_size)*(1.-hearth);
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
	float a=2.1*v-.62*time+seed;
	float b=5.3*v-1.05*time+seed*.49;
	float reach=2.86+4.9*column;
	float span=(.12+.36*v+.30*v*v)*(1.+1.05*column)*(1.-.30*hearth);
	float height=.10+reach*v+steam*.27;
	float lean=v*(.10+.72*v)*(1.+2.1*column+.7*hearth);
	vec3 center=up*height+wind*(lean+v*(.12*sin(a)+.07*sin(b)))+back*v*(.11*sin(b)+.10*sin(a*.8));
	center+=facing*span*j*.34+right*(.07*j*v);
	vec3 world=foot+unit_size*(center+right*span*u+normalize(cross(facing,right))*.055*j*v);
	VERTEX=transpose(mat3(side,up,back))*(world-foot)/unit_size;
	plume=vec3(u,v,j);
	metre=vec2(u*span+.61*j+seed,height)*unit_size;
}
void fragment(){
	float y=plume.y;
	float t=time*mix(1.,.62,hot);
	vec2 q=metre*vec2(.105,.088)/mix(1.,1.9,max(hot,column))-vec2(.0,.034*t);
	vec4 big=texture(currents,q);
	vec4 mid=texture(currents,q*2.35+vec2(.03*big.g,-.021*t));
	vec4 fine=texture(currents,q*5.6+vec2(-.011*t,-.046*t));
	float x=plume.x+(1.15*(big.b-.5)+.5*(mid.g-.5))*smoothstep(-.03,.3,y);
	float core=1.-x*x*mix(1.75,1.18,y);
	float billow=.50*big.a+.34*mid.b+.16*fine.r;
	// A threshold, not a haze: the edge of each billow can be seen.
	float field=core*.98+billow*1.32-1.12-.40*y;
	float cloud=smoothstep(.0,.30,field);
	float envelope=smoothstep(.0,.07,y)*(1.-smoothstep(.34,1.,y))*(1.-smoothstep(.80,1.,abs(plume.x)));
	// Sun side from the round body plus the slope of the billows.
	vec3 key=amber_edge.xyz;
	float sun=length(key);
	vec2 lamp=sun>.01?key.xy/sun:vec2(.3,.8);
	float toward=.50*texture(currents,q+lamp*vec2(.011,.011)).a+.34*texture(currents,q*2.35+vec2(.03*big.g,-.021*t)+lamp*.016).b;
	float relief=clamp((.50*big.a+.34*mid.b-toward)*4.6,-1.,1.);
	float lit=clamp(.50+.36*x*lamp.x+.42*relief+.16*field,.0,1.);
	vec3 soot=mix(vec3(.105,.092,.088),vec3(.026,.022,.023),max(column,hot*.7));
	soot=mix(soot,vec3(.30,.315,.34),hearth);
	vec3 air=bounce.rgb*mix(vec3(.30,.33,.37),vec3(.17,.175,.19),max(column,hot*.6));
	// At night the bounce is moon blue. Smoke keeps its brightness and most
	// of its grey, or it hangs over the roofs as a violet veil.
	float dark=1.-smoothstep(.22,.80,dot(bounce.rgb,vec3(.3,.5,.2)));
	air=mix(air,vec3(dot(air,vec3(.30,.50,.20))),.70*dark);
	vec3 tint=mix(soot,air,smoothstep(.03,mix(.62,.95,column),y));
	tint=mix(tint,vec3(.53,.69,.76)*bounce.rgb,steam);
	vec3 light=tint*(.42+1.05*lit)+tint*sun_color.rgb*sun*lit*lit*1.15;
	// Fire lights the underside. In daylight that is a hint, at night a torch.
	light+=vec3(1.25,.36,.06)*mix(.30,1.,dark)*exp(-y*mix(mix(13.,6.,dark),26.,column))*(1.-steam)*(1.-hearth)*(.55+.45*big.r);
	float depth=textureLod(scene_depth,SCREEN_UV,0.).x;
	vec4 surface=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float gap=-surface.z/surface.w+VERTEX.z;
	float soft=smoothstep(.0,unit_size*.166,gap)*smoothstep(.8,2.52,-VERTEX.z);
	ALBEDO=light;
	ALPHA=clamp(soft*envelope*cloud*density*mix(.34,.56,max(column,hot*.5))*(1.-.25*hearth)*strength,.0,.94);
}
