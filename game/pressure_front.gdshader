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
	// Air rolls up the advancing face, breaks at the lip and streams
	// back into two incomplete folds. The centre stays open for units.
	float i=VERTEX.z;
	float t=age;
	float front=sin(PI*t);
	float surge=smoothstep(.0,.18,t)*(1.-smoothstep(.297,.98,t));
	vec3 dye;
	float energy;
	if(i<2.5){
		float a=VERTEX.x;
		float x=VERTEX.y;
		vec2 radial=polar(a);
		float gust=.5+.5*sin(a*5.+1.97*t+.73*sin(a*3.-4.7*t));
		float curl=.5+.5*cos(a*8.+gust*2.7-8.*t);
		float fold=.5+.5*cos(a*3.-5.71*t+i*2.7);
		float d;
		float h;
		if(i<.5){
			float f=.5+.5*x;
			float cap=sin(PI*.793*f);
			float lip=.879+.073*gust+.044*curl;
			d=span*(lip-.386*(1.-cap));
			h=.022+(.097+.713*surge)*pow(f,1.66)*(.614+.446*gust+.363*curl);
			energy=(.491+.286*front)*(.395+.331*gust+.286*curl);
			dye=mix(vec3(.972,.113,.013),tint*2.08,.12+.81*f);
			profile=vec3(x,.0,gust);
		}else{
			float wave=sin(a*4.+t*7.327+i*2.46);
			float sweep=i<1.5?.71:.519;
			d=span*(sweep+.127*wave+.069*fold)+.161*x;
			h=.12+.34*surge*(.72+.54*i+.54*gust+.49*wave)+x*.078;
			energy=.441*(.43+.64*surge)*smoothstep(.13,.974,fold);
			dye=mix(vec3(1.71,.258,.019),vec3(2.14,1.16,.41),curl);
			profile=vec3(x,1.,curl);
		}
		vec2 q=anchor+radial*d;
		VERTEX=(VIEW_MATRIX*vec4(world(q,surface_at(q)+h),1.)).xyz;
		// Spatial texture coordinates close without a seam at the pole.
		drift=radial*(.319+.187*x-.284*t)+turn(radial)*(.031*curl+.047*t);
	}else{
		// Fine fragments of the edge skim the ground, carrying the same
		// outward impulse as the victims before fading in the falling arc.
		float a=pick(i+.8);
		float b=pick(i+14.636);
		float c=pick(i+31.75);
		float k=clamp((t-.163*c)/(.557+.364*a),.0,1.);
		vec2 radial=polar(i*2.39996323+.319*b);
		float d=span*(.417+.567*sqrt(k)+.122*a);
		vec2 q=anchor+radial*d;
		float peak=.34+.841*b;
		float h=surface_at(q)+.063+4.*peak*k*(1.-k);
		vec3 pos=world(q,h);
		vec3 dp=world(q+.036*radial,h+.071*peak*(1.-2.*k))-pos;
		vec2 dir=normalize((VIEW_MATRIX*vec4(dp,.0)).xy+vec2(.000001,.0));
		vec3 point=(VIEW_MATRIX*vec4(pos,1.)).xyz;
		vec2 st=VERTEX.xy;
		float size=.021+.027*c;
		point.xy+=size*(turn(dir)*st.x+dir*st.y*(2.27+4.41*a));
		VERTEX=point;
		energy=smoothstep(.0,.123,k)*(1.-smoothstep(.41,.938,k));
		dye=mix(tint,vec3(2.19,1.15,.42),.521+.46*a);
		profile=vec3(st,2.);
		drift=vec2(.0);
	}
	power=vec4(dye,opacity*energy);
}

void fragment(){
	float depth=textureLod(depth_map,SCREEN_UV,.0).x;
	vec4 floor_pos=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float meet=smoothstep(.0,.101,VERTEX.z-floor_pos.z/max(.000001,floor_pos.w));
	float amount;
	float core;
	if(profile.z>1.5){
		float d=dot(profile.xy,profile.xy);
		amount=exp2(-3.57*d)*(1.-smoothstep(.49,.994,d));
		core=exp2(-8.21*d);
	}else{
		float grain0=texture(grain,drift).r;
		float n=texture(grain,drift*2.71+.27).r;
		float flow=.74*grain0+.26*n;
		float side=profile.x;
		float edge=1.-smoothstep(.563,.999,abs(side));
		float x=side+.376*(flow-.5);
		if(profile.y<.5){
			float crest=x-.352-.138*(profile.z-.51);
			float rim=x+.474;
			core=exp2(-94.*crest*crest)+.42*exp2(-117.*rim*rim);
			amount=edge*(.081+.398*exp2(-8.93*crest*crest)+.112*exp2(-23.*rim*rim));
			amount*=.21+.84*smoothstep(.13,.817,flow);
			core*=edge*smoothstep(.169,.716,flow);
		}else{
			core=.434*exp2(-71.*x*x);
			amount=edge*exp2(-5.27*x*x)*(.31+.76*flow);
		}
	}
	ALBEDO=power.rgb*amount+vec3(1.88,.842,.319)*core;
	ALPHA=power.a*meet*smoothstep(.127,.63,-VERTEX.z);
}
