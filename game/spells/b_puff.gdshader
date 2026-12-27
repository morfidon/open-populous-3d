shader_type spatial;
// Smoke, ash, mist and spray. Six-way lit cards on a stateless path: the
// instance holds birth, speed and size, so only the clock moves per frame.
render_mode blend_mix,depth_draw_never,cull_disabled,shadows_disabled,skip_vertex_transform,specular_disabled;
global uniform float tide_radius;
uniform sampler2D six_a:filter_linear_mipmap,repeat_disable;
uniform sampler2D six_b:filter_linear_mipmap,repeat_disable;
uniform sampler2D depth_map:hint_depth_texture,filter_nearest,repeat_disable;
uniform float now;
uniform float gain=1.;
uniform float sunlit=1.;
uniform float soft=0.;   // 1 = fog bank, 0 = billow
uniform vec2 wind=vec2(0.);
uniform vec2 pivot=vec2(0.);
uniform vec2 drift=vec2(0.);
uniform float whirl=0.;
uniform float night=0.;
uniform vec4 lamp_a=vec4(0.,0.,0.,1.);
uniform vec3 ink_a=vec3(0.);
uniform vec4 lamp_b=vec4(0.,0.,0.,1.);
uniform vec3 ink_b=vec3(0.);
varying flat vec4 tone;
varying vec4 cells;
varying flat vec4 state;
varying flat vec2 turn;
varying flat vec3 to_a;
varying flat vec3 to_b;
varying flat vec2 fall;
varying vec3 six_pos;
varying vec3 six_neg;
vec3 ball(vec2 p){
	vec2 ll=p/tide_radius;
	return vec3(sin(ll.x)*cos(ll.y),-sin(ll.y),cos(ll.x)*cos(ll.y));
}
vec2 cell(vec2 c,float variant,float f){
	float col=mod(f,8.);
	float row=variant*2.+floor(f/8.);
	return (vec2(col,row)+vec2(.5)+c*.47)/8.;
}
void vertex(){
	vec3 p=MODEL_MATRIX[0].xyz;
	vec3 v=MODEL_MATRIX[1].xyz;
	vec3 s=MODEL_MATRIX[2].xyz;
	vec3 o=MODEL_MATRIX[3].xyz;
	float age=now-o.x;
	float u=age/max(o.y,.001);
	vec4 k=INSTANCE_CUSTOM;
	if(u<=0. || u>=1. || gain<.002){
		VERTEX=vec3(0.,0.,1.);
		tone=vec4(0.);
	}else{
		float slow=o.z>.001?(1.-exp(-o.z*age))/o.z:age;
		vec2 q=p.xz+v.xz*slow+wind*age*smoothstep(0.,2.5,age);
		vec2 rel=q-pivot;
		float a=whirl*now;
		if(whirl!=0.)q=pivot+vec2(rel.x*cos(a)-rel.y*sin(a),rel.x*sin(a)+rel.y*cos(a));
		q+=drift*now;
		float h=p.y+v.y*slow+k.w*age;
		vec3 world=ball(q)*(tide_radius+h);
		vec3 eye=(VIEW_MATRIX*vec4(world,1.)).xyz;
		float size=mix(s.x,s.y,1.-exp(-2.6*u))*1.5;
		float spin=k.x*41.+s.z*age;
		turn=vec2(cos(spin),sin(spin));
		vec2 c=VERTEX.xy*2.;
		eye.xy+=(turn*c.x+vec2(-turn.y,turn.x)*c.y)*size*.5;
		// Bring the card a little to the eye so a hillside does not slice it.
		eye*=1.-min(.12,size*.18/max(1.,length(eye)));
		float variant=floor(fract(k.x*7.31)*4.);
		float f=clamp(u*14.9,0.,14.9);
		cells=vec4(cell(vec2(c.x,-c.y),variant,floor(f)),cell(vec2(c.x,-c.y),variant,floor(f)+1.));
		float rise=smoothstep(0.,min(.35,.5/max(.5,o.y)),u);
		tone=vec4(COLOR.rgb,COLOR.a*gain*rise*(1.-smoothstep(.55,1.,u)));
		tone.a*=smoothstep(1.2,4.,length(eye));
		state=vec4(u,k.y,k.z*exp(-5.5*u),size);
		fall.x=fract(f);
		mat3 view=mat3(VIEW_MATRIX);
		vec3 la=view*(lamp_a.xyz-world);
		vec3 lb=view*(lamp_b.xyz-world);
		float da=length(la);float db=length(lb);
		la/=max(.01,da);lb/=max(.01,db);
		vec2 side=vec2(-turn.y,turn.x);
		to_a=vec3(dot(la.xy,turn),dot(la.xy,side),la.z)/(1.+pow(da/max(.1,lamp_a.w),2.));
		to_b=vec3(dot(lb.xy,turn),dot(lb.xy,side),lb.z)/(1.+pow(db/max(.1,lamp_b.w),2.));
		VERTEX=eye;
	}
	NORMAL=vec3(0.,0.,1.);
}
float six(vec3 l,vec3 a,vec3 b){
	float d=max(.0001,length(l));
	vec3 n=l/d;
	vec3 hi=max(n,vec3(0.));
	vec3 lo=max(-n,vec3(0.));
	return (dot(a,hi*hi)+dot(b,lo*lo))*d;
}
void fragment(){
	vec4 a=mix(texture(six_a,cells.xy),texture(six_a,cells.zw),fall.x);
	vec4 b=mix(texture(six_b,cells.xy),texture(six_b,cells.zw),fall.x);
	float lo=state.y*(.25+.75*state.x);
	float body=smoothstep(lo,min(1.,lo+.55),a.a);
	vec2 mid=(fract(cells.xy*8.)-.5)/.47;
	body=mix(body,sqrt(a.a)*(1.-smoothstep(.10,.98,length(mid))),soft);
	float d=textureLod(depth_map,SCREEN_UV,0.).x;
	vec4 behind=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,d,1.);
	float gap=VERTEX.z-behind.z/max(.000001,behind.w);
	ALPHA=tone.a*body*smoothstep(0.,.22+.24*state.w,gap);
	if(ALPHA<.004)discard;
	six_pos=a.rgb;
	six_neg=b.rgb;
	// Moonlight is strongly blue here; smoke keeps to grey instead of violet.
	vec3 dyed=tone.rgb*mix(vec3(1.),vec3(.62,.60,.40),night);
	ALBEDO=dyed;
	AO=.42+.58*a.g;
	ROUGHNESS=1.;
	NORMAL=normalize(vec3(0.,.35,1.));
	float heat=state.z;
	vec3 fire=mix(vec3(1.6,.12,.01),vec3(3.4,1.05,.12),clamp(heat*b.g*1.6,0.,1.));
	EMISSION=fire*heat*(.25+1.2*b.g*b.g+.5*(1.-b.a));
	vec3 pale=mix(tone.rgb,vec3(dot(tone.rgb,vec3(.33))),.3)*2.4;
	EMISSION+=pale*(ink_a*six(to_a,six_pos,six_neg)+ink_b*six(to_b,six_pos,six_neg));
}
void light(){
	vec2 side=vec2(-turn.y,turn.x);
	vec3 l=vec3(dot(LIGHT.xy,turn),dot(LIGHT.xy,side),LIGHT.z);
	vec3 hi=max(l,vec3(0.));
	vec3 lo=max(-l,vec3(0.));
	float lit=dot(six_pos,hi*hi)+dot(six_neg,lo*lo);
	DIFFUSE_LIGHT+=lit*ATTENUATION*LIGHT_COLOR*(LIGHT_IS_DIRECTIONAL?sunlit:1.)/PI;
}
