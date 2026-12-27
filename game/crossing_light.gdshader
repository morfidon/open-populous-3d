shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;

global uniform float tide_radius;
global uniform vec4 bounce;
global uniform vec4 sun_color;
uniform sampler2D field:filter_linear,repeat_enable;
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
uniform sampler2D depth_map:hint_depth_texture,filter_nearest,repeat_disable;
uniform vec2 anchor;
uniform vec2 axis;
uniform float age;
uniform float opacity;
varying vec4 energy;
varying vec3 profile;
varying vec2 drift;

float terrain(vec2 q){
	return textureLod(field,q/vec2(256.,128.)+.5+.5/vec2(512.,256.),.0).r;
}
vec3 world(vec2 q,float alt){
	vec2 a=q/tide_radius;
	return vec3(sin(a.x)*cos(a.y),-sin(a.y),cos(a.x)*cos(a.y))*(tide_radius+alt);
}
vec2 turn(vec2 d){return vec2(-d.y,d.x);}
float pick(float x){return fract(sin(53.17*x+1.67)*14371.72);}
// Same bent centre line and same delays as the terrain edit. This makes
// the two rolling sheets break away from the newly exposed causeway.
vec2 map_point(float along,float across){
	vec2 right=vec2(axis.y,-axis.x);
	return anchor+axis*along+right*(across-.137*sin(along*1.48));
}
float start_at(float along){return .138*clamp(along+5.,.0,10.);}
void vertex(){
	float i=VERTEX.z;
	float r=pick(i+.36);
	float s=pick(i+14.28);
	float u=pick(i+23.47);
	float day=smoothstep(.04,.94,bounce.x);
	vec3 sun=mix(vec3(.39,.61,.931),vec3(.967,1.,1.),day);
	sun=mix(sun,sun_color.rgb,.261*sun_color.w);
	vec3 light_water=mix(vec3(.012,.077,.183),vec3(.019,.264,.337),day);
	float side=mod(i,2.)<.5?-1.:1.;
	float amount=.0;
	vec3 tint=vec3(.0);

	if(i<15.5){
		float f=VERTEX.x;
		float x=VERTEX.y;
		float along=f*11.36-5.68;
		float local=age-start_at(along);
		float rolling=smoothstep(.012,.746,local);
		float chop=sin(along*5.27-age*3.86+side*2.7)+.487*cos(along*12.7-age*6.13+side);
		float across;
		float h;
		float tone;
		if(i<3.5){
			// A folded lip at each shoreline, followed by its thin wake.
			float second=step(1.5,i);
			float k=local-.19*second;
			float cap=smoothstep(.024,.457,k)*(1.-smoothstep(.467,.977,k));
			float outward=smoothstep(.014,.874,k);
			float edge=.106+.932*outward+.41*cap;
			across=side*(edge+.057*chop+x*(.264+.102*cap));
			h=.039+cap*(.098+.043*chop+.083*x+.025*second);
			amount=.83*cap*(1.-.52*second);
			tone=.286+.247*x;
			tint=mix(light_water,sun*.714,tone);
		}else if(i<7.5){
			// Thin runoff clings to the newly made edges. A warm glint
			// runs through it as the soil emerges from the water.
			float tail=step(5.5,i);
			float k=local-.083*tail;
			float lip=smoothstep(.113,.557,k)*(1.-smoothstep(.59,1.293,k));
			across=side*(.486+.539*rolling+.143*tail+.066*chop+.118*x);
			h=.072+.059*lip;
			amount=.518*lip*(.81+.19*cos(along*5.17+side));
			tone=.48+.31*chop;
			tint=mix(vec3(.149,.687,.877),vec3(1.871,.981,.198),.436+.357*tail);
		}else if(i<11.5){
			// Two advancing crests. Each has a dark water face rising
			// to a shared aerated lip and a thinner falling back. Both
			// halves sample exactly the same join, even on uneven banks.
			float row=floor(.5*(i-8.));
			float fold=mod(i,2.)+.5*x-.5;
			float phase=age-.297-.121*row;
			float width=2.*f-1.;
			float cap=1.-width*width;
			float wave=sin(10.*f+2.17*row+age*7.)+.435*cos(21.*f+3.*age+.72*row);
			float sail=(.746+.251*wave)*(1.-.281*row);
			along=phase/.138-5.+.183*wave-.478*width*width;
			along+=fold*(.46+.116*row)+.141*(1.-abs(fold));
			across=width*(1.243+row*.367+.185*sin(3.*age+.7*row));
			h=.061+cap*sail*(1.-abs(fold));
			amount=.976*smoothstep(.0,.424,cap);
			tone=.538-.38*fold;
			tint=mix(light_water,vec3(.039,.606,.792),tone*day);
			x=fold;
		}else{
			// Low curling fans on either side of the foremost ridge.
			float shift=step(13.5,i);
			along=(age-.341-.19*shift)/.138-5.-f*(.92+.84*u);
			float crest=4.*f*(1.-f);
			across=side*(.143+1.734*f+.314*x+.124*sin(7.*f+age*4.77));
			h=.047+crest*(.527+.248*x+.16*sin(1.53*i+age*4.));
			amount=.926*crest;
			tone=.321+.241*x;
			tint=mix(light_water,sun*.812,tone);
		}
		vec2 q=map_point(along,across);
		float rock=terrain(q);
		float end_fade=1.-smoothstep(4.41,5.576,abs(along));
		amount*=end_fade*(1.-smoothstep(.39,.776,rock));
		VERTEX=(VIEW_MATRIX*vec4(world(q,max(.0,rock)+max(.017,h)),1.)).xyz;
		float type0=i>=3.5&&i<7.5?1.:.0;
		if(i>7.5&&i<11.5)type0=-1.;
		profile=vec3(x,type0,tone);
		float lane_id=type0<-.5?floor(.5*i)*2.:i;
		drift=vec2(.109*along-.214*age,.153*across+.106*lane_id+.078*x-.231*age);
	}else{
		// Droplets peel away from the advancing crest on both banks.
		// The longer glints follow their projected velocity until landing.
		float along=(r-.5)*10.06;
		float trigger=start_at(along)+.141+.146*s;
		float k=clamp((age-trigger)/(.381+.542*u),.0,1.);
		float peak=.282+1.163*u;
		float lateral=.671+1.386*s;
		float across=side*(.163+k*lateral);
		vec2 q=map_point(along+.439*k,across);
		float rock=terrain(q);
		float h=max(.0,rock)+.048+4.*peak*k*(1.-k);
		vec3 pos=world(q,h);
		vec2 next=map_point(along+.439*(k+.024),across+.024*side*lateral);
		vec3 path=world(next,h+.096*peak*(1.-2.*k))-pos;
		vec3 eye=(VIEW_MATRIX*vec4(pos,1.)).xyz;
		vec2 motion=normalize((VIEW_MATRIX*vec4(path,.0)).xy+vec2(.000001,.0));
		vec2 st=VERTEX.xy;
		float width=.026+.039*s;
		float stretch=1.061+1.32*abs(1.-2.*k);
		bool mist=i>102.5;
		if(mist)width*=3.76;
		eye.xy+=width*(st.x*turn(motion)+st.y*motion*stretch);
		VERTEX=eye;
		drift=st*.13+vec2(.17*i,.39*i-.146*k);
		tint=mix(sun*.841,vec3(1.81,1.32,.453),.079+.338*r);
		amount=smoothstep(.0,.121,k)*(1.-smoothstep(.631,.978,k));
		amount*=(1.-smoothstep(.41,.886,rock))*(mist?.174:.937);
		profile=vec3(st,mist?3.:2.);
	}
	energy=vec4(tint,opacity*amount);
}
void fragment(){
	float depth=textureLod(depth_map,SCREEN_UV,.0).x;
	vec4 floor_pos=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float meet=smoothstep(.0,.107,VERTEX.z-floor_pos.z/max(.000001,floor_pos.w));
	float n=texture(grain,drift).r;
	float shape;
	vec3 rgb=energy.rgb;
	if(profile.z>1.5){
		float d=dot(profile.xy,profile.xy);
		if(profile.z>2.5){
			shape=1.-smoothstep(.066,.961,d+.29*(.5-n));
			rgb*=.57+.719*n;
		}else{
			shape=1.-smoothstep(.097,.856,d);
			rgb+=vec3(.493,.861,1.124)*exp2(-9.72*d);
		}
	}else{
		float x=profile.x+.36*(n-.5);
		float edge=1.-smoothstep(.453,.984,abs(profile.x));
		if(profile.y<-.5){
			// A darker transmission band preserves the moving edge
			// against the sun. Only the broken crest turns to foam.
			float rill=texture(grain,drift*2.96+.319).r;
			float tip=x+.173*(rill-.5);
			float cap=exp2(-45.*tip*tip)*smoothstep(.229,.778,.52*n+.48*rill);
			float shear=exp2(-6.34*x*x);
			shape=edge*(.581+.296*shear+.186*cap)*(.627+.556*n);
			rgb*=.337+.547*rill;
			rgb+=vec3(.753,1.016,1.114)*cap+vec3(.013,.072,.088)*shear;
		}else if(profile.y>.5){
			float toe=exp2(-53.*x*x);
			shape=edge*(.316*exp2(-5.96*x*x)+.732*toe)*(.39+.845*n);
			rgb+=vec3(.461,.46,.17)*toe;
		}else{
			float rill=texture(grain,drift*2.96+.319).r;
			float crest=x-.234+.48*(rill-.5);
			float froth=exp2(-13.1*crest*crest);
			shape=edge*(.57+.394*froth)*(.261+.931*n);
			rgb+=vec3(.418,.617,.743)*froth*(.259+.654*rill);
		}
	}
	ALBEDO=rgb;
	ALPHA=min(.976,energy.a*shape)*meet*smoothstep(.121,.681,-VERTEX.z);
}
