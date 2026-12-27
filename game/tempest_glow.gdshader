shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;

uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
uniform sampler2D depth_map:hint_depth_texture,filter_nearest,repeat_disable;
// The moving storm owns the clock, strength, build-up and last true hit.
instance uniform vec4 rhythm;
varying vec4 energy;
varying vec3 profile;
varying vec2 drift;

float pick(float x){return fract(sin(53.17*x+1.67)*14371.72);}
vec2 polar(float a){return vec2(cos(a),sin(a));}
vec2 turn(vec2 d){return vec2(-d.y,d.x);}

void vertex(){
	float i=VERTEX.z;
	float a=pick(i+.27);
	float b=pick(i+13.81);
	float c=pick(i+38.43);
	float age=rhythm.x;
	float charge=rhythm.z;
	float strike=rhythm.w;
	float active0=clamp(charge+.93*strike,.0,1.);
	float theta=i*2.39996323+.53*age;
	vec3 tint;
	float glow;
	if(i<8.5){
		// During the warning, cold threads crawl from the outer cloud
		// into a common terminal. On discharge they split outward again.
		float f=VERTEX.x;
		float side=VERTEX.y;
		float wave=f*11.+theta+age*1.82;
		vec2 radial=polar(theta+.238*sin(4.*f+a*TAU));
		float jit=sin(f*53.+theta*2.7+age*4.)+.64*cos(f*91.-a*5.+age*4.);
		float wide=(.11+.073*b)*(1.-.56*f);
		float kink=(.131*sin(wave)+.038*jit)*sin(PI*f);
		vec2 q=radial*f*(1.17+1.19*c)+turn(radial)*(kink+side*wide);
		float y=2.78+f*(.078+.26*a)-.331*sin(PI*f)+.046*jit*f;
		VERTEX=(MODELVIEW_MATRIX*vec4(q.x,y,q.y,1.)).xyz;
		float front=charge*.84+f*.79-.74-.118*b;
		float flow=.211+.71*exp2(-67.*front*front);
		float arc=strike*(.54+.34*sin(wave*1.78));
		glow=(charge*flow+arc)*(.43+.31*c)*smoothstep(.0,.13,f)*(1.-smoothstep(.64,.99,f));
		tint=mix(vec3(.156,.242,1.58),vec3(.513,.93,2.14),.84*strike);
		profile=vec3(side,.0,.0);
		drift=vec2(.13*i+.49*f+.31*age,.29*i+.051*side-.086*age);
	}else{
		vec2 st=VERTEX.xy;
		float phase=fract(age*(.31+.161*b)+a);
		float fade=sin(PI*phase);
		vec2 axis=polar(theta+.25*phase);
		vec2 q=axis*(.08+1.87*c)*(.94-.32*charge);
		float y=2.73+.417*b+.134*fade;
		vec3 pos=(MODELVIEW_MATRIX*vec4(q.x,y,q.y,1.)).xyz;
		float scale=(.57+.56*a)*(.87+.25*fade);
		pos.xy+=st*scale*vec2(1.,.687);
		VERTEX=pos;
		float volume=active0*(.134+.104*charge)+strike*.282;
		glow=volume*(.43+.64*b)*(.38+.71*fade);
		tint=mix(vec3(.146,.115,.88),vec3(.48,.743,1.56),strike*(.92-.46*c));
		profile=vec3(st,1.);
		drift=vec2(.121*i+.062*age,.227*i-.07*age)+st*.136;
	}
	energy=vec4(tint,glow*rhythm.y);
}

void fragment(){
	float depth=textureLod(depth_map,SCREEN_UV,.0).x;
	vec4 floor_pos=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float soft=smoothstep(.0,.17,VERTEX.z-floor_pos.z/max(.000001,floor_pos.w));
	float cloud=texture(grain,drift).r;
	float d2=dot(profile.xy,profile.xy);
	if(profile.z<.5){
		float x=profile.x+.18*(cloud-.5);
		float core=exp2(-71.*x*x);
		float rim=exp2(-5.41*x*x);
		ALBEDO=energy.rgb*(.46*rim+1.72*core)+vec3(.357*core);
		ALPHA=energy.a*(.46+1.13*cloud);
	}else{
		float volume=exp2(-3.43*d2)*smoothstep(.04,.77,cloud);
		ALBEDO=energy.rgb;
		ALPHA=energy.a*volume;
	}
	ALPHA*=soft*(1.-smoothstep(.46,.989,d2))*smoothstep(.14,.66,-VERTEX.z);
}
