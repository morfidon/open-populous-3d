shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled,shadows_disabled,skip_vertex_transform;
global uniform float tide_radius;
uniform sampler2D field:filter_linear,repeat_enable;
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
uniform sampler2D depth_map:hint_depth_texture,filter_nearest,repeat_disable;
uniform vec2 anchor;
uniform int kind;
uniform float time;
uniform float power=1.;
uniform float delay=0.;
uniform float strikes=0.;
varying vec4 light;
varying vec3 profile;
varying vec2 drift;
float h(float p){return fract(sin(p*213.31)*12391.247);}
float terrain_height(vec2 q){
	return max(.0,textureLod(field,q/vec2(256.,128.)+.5+.5/vec2(512.,256.),.0).r);
}
vec3 world_point(vec2 q,float alt){
	vec2 ll=q/tide_radius;
	return vec3(sin(ll.x)*cos(ll.y),-sin(ll.y),cos(ll.x)*cos(ll.y))*(tide_radius+alt);
}
void vertex(){
	float i=float(INSTANCE_ID);
	float a=h(i+20.1);
	float b=h(i+10.2);
	float c=h(i+.9);
	vec2 st=VERTEX.xy*2.;
	vec2 q=anchor;
	float theta=i*2.39996323;
	drift=vec2(.121*i+.046*time,.031*i-.069*time);
	if(kind==11){
		// Tear loose on one of three real pressure pulses. Slow the
		// vertical motion through apogee, then cool into the landing.
		float clock=time-delay-1.65-.253*b;
		float launch=clamp(min(strikes-1.,floor(clock/1.34)),.0,2.);
		float k=clamp((clock-1.34*launch)/(.799+.533*c),.0,1.);
		float live=step(.5,strikes)*smoothstep(.0,.09,k)*(1.-smoothstep(.72,.993,k));
		float burst=theta+launch*2.106;
		vec2 dir=vec2(cos(burst),sin(burst));
		float d=(.49+4.57*b)*(.649+.17*launch);
		vec2 origin=anchor+dir*(.121+.647*a);
		vec2 goal=anchor+dir*d;
		q=mix(origin,goal,k);
		float y0=terrain_height(origin)+.052;
		float y1=terrain_height(goal);
		float lift=3.+3.89*c;
		float alt=mix(y0,y1,k)+lift*4.*k*(1.-k);
		vec3 point=world_point(q,alt);
		vec3 previous=world_point(q-(goal-origin)*.004,alt-(y1-y0+4.*lift*(1.-2.*k))*.004);
		vec3 eye=(VIEW_MATRIX*vec4(point,1.)).xyz;
		vec2 tangent=(VIEW_MATRIX*vec4(point-previous,.0)).xy;
		vec2 axis=normalize(tangent+vec2(.0000001,.0));
		// A handful of leading fragments carry the intense cores. The
		// smaller embers leave space for the ground and the silhouettes.
		float chunk=smoothstep(.82,.99,a)*smoothstep(.28,.99,c);
		float width=(.059+.087*a)*(1.-.49*k)*(.712+.446*chunk);
		float length0=min(.179,length(tangent)*3.1)*(.74+.34*chunk);
		live*=.531+.469*chunk;
		vec2 size=vec2(width,width+.38*length0);
		vec2 shape=st*size;
		shape.y+=length0*min(.0,st.y);
		eye.xy+=mat2(vec2(axis.y,-axis.x),axis)*shape;
		light=vec4(mix(vec3(2.82,.122,.009),vec3(3.67,1.31,.178),1.-k),live*power);
		profile=vec3(st,2.);
		VERTEX=eye;
	}else{
		// Poison clings low. Pale sheltering mist rolls across the fringe
		// of the field and the smaller stars ride up the lifting edge.
		bool poison=kind==8;
		float k=fract(time*(poison?.31+.12*b:.21+.12*a)+c);
		float angle=theta+k*.617+time*(poison?.109:-.13);
		float r=(.21+sqrt(b)*(poison?3.29:3.98))*(.91+.123*k);
		q+=r*vec2(cos(angle),sin(angle));
		float y=terrain_height(q)+.058+k*(poison?.739:1.04);
		vec3 eye=(VIEW_MATRIX*vec4(world_point(q,y),1.)).xyz;
		float strength=sin(k*PI);
		if(i<72.){
			float bend=.27*sin(k*3.49+theta*1.93);
			vec2 orient=vec2(cos(bend),sin(bend));
			vec2 size=vec2(.716,.341)*(.48+.48*strength)*(.61+.62*a);
			eye.xy+=mat2(orient,vec2(-orient.y,orient.x))*(st*size);
			vec3 ink=poison?vec3(.183,.531,.036):vec3(.336,.563,.881);
			light=vec4(ink,(poison?.22:.15)*power*strength);
			profile=vec3(st,.0);
		}else{
			eye.xy+=st*vec2(.044,.075)*(.74+.89*a);
			vec3 ink=poison?vec3(.619,.837,.039):vec3(.317,.782,1.);
			light=vec4(ink,(.29+.37*c)*power*strength);
			profile=vec3(st,1.);
		}
		VERTEX=eye;
	}
}
void fragment(){
	float depth=textureLod(depth_map,SCREEN_UV,0.).x;
	vec4 proj=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float meet=smoothstep(.0,profile.z<.5?.24:.066,VERTEX.z-proj.z/max(.000001,proj.w));
	float d=dot(profile.xy,profile.xy);
	vec3 rgb=light.rgb;
	float cover=1.-smoothstep(.52,.998,d);
	if(profile.z<.5){
		float billow=texture(grain,profile.xy*vec2(.136,.117)+drift).r;
		float feather=1.-smoothstep(.0,.954,d+.41*(billow-.5));
		cover*=feather*(.23+1.61*billow);
	}else{
		float hot=exp2(-14.*d);
		rgb*=.57*exp2(-4.3*d)+1.62*hot;
		vec3 flame=kind==11?vec3(.733,.454,.037):(kind==8?vec3(.59,.805,.081):vec3(.252,.523,.926));
		rgb+=flame*hot;
	}
	ALBEDO=rgb;
	ALPHA=light.a*meet*cover*smoothstep(.42,1.92,length(VERTEX));
}
