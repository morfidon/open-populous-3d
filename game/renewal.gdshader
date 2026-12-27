shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled, skip_vertex_transform;

global uniform float tide_radius;
uniform sampler2D field:filter_linear,repeat_enable;
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
uniform sampler2D depth_map:hint_depth_texture,filter_nearest,repeat_disable;
uniform vec3 tint:source_color;
uniform vec2 anchor;
uniform int effect;
uniform float span;
uniform float age;
uniform float opacity;
varying vec4 power;
varying vec3 profile;
varying vec2 drift;

float surface_at(vec2 q){
	return max(.0,textureLod(field,q/vec2(256.,128.)+.5+.5/vec2(512.,256.),.0).r);
}
vec3 world(vec2 q,float alt){
	vec2 ll=q/tide_radius;
	return vec3(sin(ll.x)*cos(ll.y),-sin(ll.y),cos(ll.x)*cos(ll.y))*(tide_radius+alt);
}
vec2 polar(float a){return vec2(cos(a),sin(a));}
vec2 turn(vec2 d){return vec2(-d.y,d.x);}
float pick(float x){return fract(sin(53.17*x+1.67)*14371.72);}

void vertex(){
	float i=VERTEX.z;
	float a=pick(i+.8);
	float b=pick(i+14.636);
	float c=pick(i+31.75);
	float t=age;
	float crest=sin(PI*t);
	float theta=i*2.39996323;
	bool heal=effect==3;
	bool tide=effect==1;
	vec3 dye;
	float energy;
	if(i<17.5){
		float f=VERTEX.x;
		float x=VERTEX.y;
		float rise=sin(f*PI);
		float angle;
		float d;
		float h;
		float width;
		float vein;
		vec2 across;
		if(heal){
			// Two staggered whorls open from the cast. The tips curve
			// back toward the centre as the leaves break into pollen.
			float inner=step(7.,i);
			float spread=.81-.26*inner+.131*c;
			float bloom=sin(pow(f,.819+.381*a)*PI);
			float direction=1.-2.*inner;
			float toe=.731+.167*a;
			angle=theta+direction*(.083+f*toe+.761*t+.19*bloom)+.117*sin(5.*t+theta);
			d=span*(.061+bloom*spread);
			h=.099+(.19+.451*b+.089*inner)*bloom*crest;
			h+=smoothstep(.341,.922,t)*(.33+.56*inner)*f;
			width=.121+.091*bloom+.048*c;
			vec2 axis=polar(angle);
			across=normalize(turn(axis)*cos(PI*f)-axis*(.64*direction*rise+.001));
			float wave=f-t*1.78+.086+.16*c;
			vein=.167+.663*exp2(-19.*wave*wave);
			energy=(.213+.691*vein)*(.918-.21*inner)*(.751+.247*b)*(.706+.322*rise);
			dye=mix(vec3(.054,1.26,.494),vec3(.923,1.823,.38),.196+.64*a);
			if(i>13.5){
				// Leave part of the footprint open and let the rim climb.
				angle=(i-14.)*.5*PI+f*1.534+.23*t;
				d=span*(.951+.019*sin(angle*5.73+t*2.91));
				h=.076+rise*crest*(.118+.127*c)+.143*t;
				across=polar(angle);
				vein=.37+.31*cos(f*TAU-4.78*t);
				energy=.274+.056*vein;
				dye=mix(tint,vec3(.663,1.138,.667),.478);
			}
		}else if(tide){
			// Bottom currents turn in toward the drain. The upper set
			// trails the collapsing rim so the water remains visible
			// above the steep walls left by the falling ground.
			float rim=step(11.5,i);
			float turn0=1.018+.64*b;
			angle=theta+3.267*t+turn0*f+.111*sin(7.*f+theta);
			d=span*(.048+.939*pow(1.-f,1.131))*(.738+.237*c);
			d=mix(d,span*(1.104-.493*f+.07*sin(8.*f+theta)),rim);
			float lip=smoothstep(.087,.556,t)*(1.-smoothstep(.547,.827,t));
			h=.099+rise*(.231+.284*c)*crest+.074*x;
			h+=rim*rise*lip*(.581+.059*x+.371*b);
			width=.136+.147*a;
			across=normalize(polar(angle)+.544*turn(polar(angle)));
			float scour=sin(11.*f-13.27*t+i);
			vein=.46+.427*scour;
			energy=(.153+.418*vein)*(1.-.49*f)*smoothstep(.069,.968,span);
			energy*=.721+.541*lip+.167*rim;
			dye=mix(vec3(.016,.329,1.183),vec3(.143,1.116,1.421),vein);
		}else{
			// Earthen light climbs in the wake of a rising shelf.
			angle=theta+.869*f+.486*t+.061*sin(7.*f+3.*t+i);
			d=span*(.687+.213*f+.093*cos(i*4.77)+.069*rise);
			h=.109+.178*x*rise+crest*rise*(.131+.55*c);
			width=.103+.148*rise;
			across=polar(angle);
			vein=.347+.426*cos(7.*f-8.*t+theta);
			energy=(.186+.296*vein)*(.576+.441*b);
			dye=mix(vec3(1.13,.37,.017),vec3(1.754,1.441,.264),.613*a+.28*rise);
		}
		vec2 q=anchor+polar(angle)*d+across*x*width;
		float height=surface_at(q);
		energy*=smoothstep(.0,.181,f)*(1.-smoothstep(.612,1.,f));
		if(!tide)energy*=1.-smoothstep(.671,.932,t);
		VERTEX=(VIEW_MATRIX*vec4(world(q,height+max(.021,h)),1.)).xyz;
		profile=vec3(x,.0,max(.0,vein));
		drift=vec2(.132*i+.41*f-.241*t,.179*i+.061*x+.098*t);
	}else{
		// The last flecks inherit the direction of their current, then
		// separate from it. Project the velocity to retain the curve.
		float k=clamp((t-.257*c)/(.546+.327*b),.0,1.);
		float spin=tide?3.13:(heal?.424:.071);
		vec2 axis=polar(theta+spin*k+.153*cos(theta+k*3.71));
		float d=span*(.083+.846*sqrt(a));
		if(heal)d*=.647+.313*sin(PI*k);
		vec2 q=anchor+axis*d;
		float peak=heal?.632+1.486*a:(.213+.679*b+(tide?.436:.0));
		float height=surface_at(q)+.109+peak*(heal?k:4.*k*(1.-k));
		vec3 pos=world(q,height);
		vec3 eye=(VIEW_MATRIX*vec4(pos,1.)).xyz;
		vec2 v=axis*(tide?-.73:.489)+turn(axis)*spin;
		float dy=peak*(heal?.847:1.814*(1.-2.*k));
		vec3 dp=world(q+.037*v,height+.037*dy)-pos;
		vec2 up=normalize((VIEW_MATRIX*vec4(dp,.0)).xy+vec2(.000001,.0));
		vec2 st=VERTEX.xy;
		float width=(.033+.038*c)*(heal?1.029:.847);
		float length0=1.39+.947*a+(tide?.882:.0);
		eye.xy+=width*(turn(up)*st.x+up*length0*st.y);
		VERTEX=eye;
		energy=smoothstep(.0,.167,k)*(1.-smoothstep(.56,.996,k));
		dye=tide?vec3(.213,.964,1.862):vec3(1.981,1.244,.318);
		if(heal){
			dye=mix(vec3(.074,1.221,.196),vec3(1.679,1.256,.259),b);
			energy*=.629+.343*b;
		}
		profile=vec3(st,2.);
		drift=vec2(.0);
	}
	power=vec4(dye,opacity*energy);
}
void fragment(){
	float depth=textureLod(depth_map,SCREEN_UV,.0).x;
	vec4 floor_pos=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float meet=smoothstep(.0,.126,VERTEX.z-floor_pos.z/max(.000001,floor_pos.w));
	float amount;
	float core;
	if(profile.z>1.5){
		vec2 seed=profile.xy;
		seed.x+=.39*seed.y*seed.y;
		if(effect==3)seed.x*=.967+.764*abs(seed.y);
		float d=dot(seed,seed);
		amount=exp2(-2.87*d)*(1.-smoothstep(.38,.968,d));
		core=exp2(-8.27*d);
	}else{
		float grain0=texture(grain,drift).r;
		float x=profile.x+.322*(grain0-.5);
		float edge=1.-smoothstep(.476,.984,abs(profile.x));
		float vein=x-.091;
		core=exp2(-76.*vein*vein)*edge*(.336+1.111*profile.z);
		amount=edge*(.211+.852*grain0)*exp2(-4.18*x*x);
	}
	ALBEDO=power.rgb*(.776*amount+.723*core)+vec3(.491,.391,.283)*core;
	ALPHA=power.a*meet*smoothstep(.127,.63,-VERTEX.z);
}
