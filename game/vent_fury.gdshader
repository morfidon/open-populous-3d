shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;

uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
uniform sampler2D depth_map:hint_depth_texture,filter_nearest,repeat_disable;
// Age has the waiting period for unfinished terrain changes subtracted.
// Only confirmed eruptions contribute hot material and rolling ash.
instance uniform vec4 rhythm;
instance uniform float blows;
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
	float warn=rhythm.z;
	float flash=rhythm.w;
	float theta=i*2.39996323;
	float hot=.0;
	float mass=.0;
	float loft=.0;
	if(i<8.5){
		// Incandescent gas rises from the fissure and folds back into the
		// ash. Before the first eruption there is just a glint at ground.
		float f=VERTEX.x;
		float side=VERTEX.y;
		float wave=age*(3.74+.84*b)+i*2.7;
		float amplitude=smoothstep(.0,.54,flash);
		float power0=.21*warn+.78*flash;
		float phase=wave-f*6.92;
		float scale=(.09+.18*amplitude+.041*b)*(1.-.39*f);
		vec2 radial=polar(theta+.53*f+.228*sin(phase));
		float spread=(.075+f*(.413+.346*c))*(.71+.28*amplitude);
		vec2 q=radial*spread+turn(radial)*(side*scale+.073*sin(phase));
		float height=(.22+amplitude*(1.72+1.59*c));
		float y=.058+f*height*(.936+.087*cos(phase));
		VERTEX=(MODELVIEW_MATRIX*vec4(q.x,y,q.y,1.)).xyz;
		mass=power0*smoothstep(.0,.11,f)*(1.-smoothstep(.41,.999,f));
		mass*=.54+.35*sin(phase)*sin(phase);
		hot=1.-.91*f;
		loft=f*.56;
		profile=vec3(side,.0,.0);
		drift=vec2(.132*i+.117*side,.267*i+.214*f-.32*age);
	}else{
		// Each puff takes time to reach the cap. A second pressure pulse
		// therefore blooms under an older, cooling plume.
		float start=age-1.65-(.023+.319*b);
		float group0=mod(i,2.);
		float slot=floor((start-1.34*group0)/2.68);
		float latest=floor((blows-1.-group0)*.5);
		float launch=group0+2.*clamp(min(latest,slot),.0,1.);
		float k=clamp((start-1.34*launch)/(1.31+.46*c),.0,1.);
		float fold=sin(PI*k);
		float turn0=theta+launch*1.77+.66*k;
		vec2 radial=polar(turn0);
		float radius=.061+(.139+.467*c)*k+(.16+.51*a)*k*k;
		float y=.151+(3.17+2.67*a)*(1.-pow(1.-k,1.79));
		vec2 q=radial*radius-vec2(.42,.23)*k*k;
		vec3 pos=(MODELVIEW_MATRIX*vec4(q.x,y,q.y,1.)).xyz;
		vec2 st=VERTEX.xy;
		float puff=(.451+.393*b)*(.719+.963*fold+.36*k);
		pos.xy+=st*puff*vec2(1.09,.92);
		VERTEX=pos;
		mass=step(group0+.5,blows)*smoothstep(.0,.17,k)*(1.-smoothstep(.49,.977,k));
		mass*=.269+.133*a;
		hot=(1.-smoothstep(.031,.523,k))*(.69+.38*b);
		loft=k;
		profile=vec3(st,1.);
		vec2 uv=turn(radial)*st.x+radial*st.y;
		drift=vec2(.092*i+.077*age,.142*i-.139*k)+uv*(.143+.037*a);
	}
	energy=vec4(hot,loft,flash,mass*rhythm.y);
}

void fragment(){
	float depth=textureLod(depth_map,SCREEN_UV,.0).x;
	vec4 floor_pos=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float soft=smoothstep(.0,.099+.317*profile.z,VERTEX.z-floor_pos.z/max(.000001,floor_pos.w));
	float n=texture(grain,drift).r;
	float d2=dot(profile.xy,profile.xy);
	float edge=1.-smoothstep(.54,.999,d2);
	float opacity;
	if(profile.z<.5){
		float x=profile.x+.33*(n-.5);
		float fire=clamp(.19+.922*n+.513*energy.x-.701*abs(x),.0,1.);
		ALBEDO=mix(vec3(1.13,.052,.003),vec3(3.64,1.27,.132),fire*fire);
		opacity=exp2(-3.59*x*x)*smoothstep(.078,.79,n);
	}else{
		// Dark folded edges, a cool high rim and light reflected from
		// below. A second sample faces the opposite side of the billow.
		float ridge=texture(grain,drift+vec2(-.021,.038)).r;
		float churn=texture(grain,drift*2.14+.29).r;
		float smoke=clamp(.72*n+.28*churn,.0,1.);
		float facing=clamp(.437+.42*profile.y+1.19*(n-ridge),.0,1.);
		vec3 ash=mix(vec3(.048,.026,.031),vec3(.357,.294,.311),facing*facing);
		float fire=energy.x*(.357+.631*smoke-.226*profile.y);
		float reflect0=(1.-energy.y)*(.079+.137*energy.z);
		ALBEDO=ash+vec3(2.42,.631,.117)*(fire*fire+reflect0);
		opacity=1.-smoothstep(.084,.872,d2+.437*(.48-smoke));
		opacity*=.381+.854*smoke;
	}
	ALPHA=energy.a*opacity*edge*soft*smoothstep(.12,.61,-VERTEX.z);
}
