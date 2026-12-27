shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;
global uniform float tide_radius;
uniform sampler2D field : filter_linear,repeat_enable;
uniform sampler2D depth_map : hint_depth_texture,filter_nearest,repeat_disable;
uniform vec3 tint : source_color;
uniform vec2 anchor;
uniform int effect;
uniform float span;
uniform float age;
uniform float opacity;
varying vec4 shine;
varying vec3 profile;
float surface_at(vec2 q){
	return max(.0,textureLod(field,q/vec2(256.,128.)+.5+.5/vec2(512.,256.),0.).r);
}
vec3 world(vec2 q,float alt){
	vec2 ll=q/tide_radius;
	return vec3(sin(ll.x)*cos(ll.y),-sin(ll.y),cos(ll.x)*cos(ll.y))*(tide_radius+alt);
}
vec2 polar(float a){return vec2(cos(a),sin(a));}
float hash(float n){return fract(sin(n*43.626+.937)*18743.82);}
void vertex(){
	// Each spell occupies one surface. Three folded ribbons and their
	// little drifting lights share the same age, terrain and release.
	float j=VERTEX.z;
	float t=age;
	float lift=sin(PI*t);
	vec3 dye=tint;
	if(j<2.5){
		float a=VERTEX.x;
		float x=VERTEX.y;
		float curl=a*3.+t*4.9+j*2.7;
		float w=.23;
		float d=span*(1.-j*.102);
		float h=.084;
		float soft=.0;
		float arc=.54+.43*sin(curl);
		float pulse=.5+.5*cos(a*7.+t*11.+j*3.1);
		if(effect==5){
			// A shock sweeps across the ground, rolls up and sheds two
			// thinner curling wisps. The underside fades into the soil.
			float here=a*4.+t*3.+j*.87;
			float fold=.5+.5*sin(here+.33*sin(a*7.-t*6.));
			float b=(x+1.)*.5;
			if(j<.5){
				float cap=.15+.85*lift;
				float crest=sin(b*PI*.89);
				d=span*(.743+.28*crest+.027*fold)+.036*cos(here*2.);
				h=.028+(.76+.24*fold)*cap*b*b;
				arc=.83+.17*cos(here);
				soft=2.;
			}else{
				float helix=sin(a*2.+t*5.+j*2.1);
				d=span*(.776+.148*helix+.038*fold)+x*.19;
				h=.103+lift*(.29+.17*j+.24*helix+.055*fold)+x*.123;
				arc=.57*smoothstep(-.44,.78,cos(here-a*2.+t*3.+j));
			}
			dye=mix(vec3(1.,.112,.014),tint,.21+.79*smoothstep(-.86,.24,x));
		}else if(effect==3){
			// Five open petals, phase shifted, sweep from the source out.
			float blossom=.5+.5*cos(a*5.-t*1.78+j*1.38);
			float petal=blossom*blossom*(3.-2.*blossom);
			d=span*mix(.66-.19*j,1.-.104*j,petal)+x*(.2+.041*j);
			h=.099+lift*(.21+.53*petal)*j+.86*t*t+x*(.06+.066*j);
			arc=(.31+.62*petal)*(.79+.21*sin(a*3.+t*5.2));
			dye=mix(vec3(.029,.81,.39),vec3(.69,1.,.13),petal*.82);
		}else if(effect==6){
			// Kinship weaves two warm, overlapping garlands above a pale
			// ground trace. One strand always sweeps behind the recruits.
			float bond=.5+.5*sin(a*3.+t*5.4+j*PI);
			float arch=j<.5?.0:bond;
			d=span*(.963-.23*arch-.099*j)+x*.212;
			h+=lift*(.14+j*.16+1.24*arch)+x*(.058+arch*.21);
			arc=j<.5?.37+.24*pulse:.32+.46*bond;
			dye=mix(vec3(1.,.292,.061),vec3(1.,.853,.38),bond);
		}else if(effect==2){
			// Fraying blue return current crawls radially across the rock.
			float zig=sin(19.*a+j*3.+8.*t+.72*sin(8.*a-t*7.));
			float trunk=.91-.24*j+.08*sin(curl)+.028*zig;
			d=span*trunk+x*(.14+.068*pulse);
			h+=.046*zig+.034*x+.146*lift*sin(curl);
			arc=(.21+.72*pulse)*(.63+.37*sin(5.*a-18.*t+j));
			dye=mix(vec3(.086,.312,1.),vec3(.213,.89,1.),pulse);
		}else if(effect==1){
			float spiral=.5+.5*cos(a*2.+t*8.+j*2.13);
			d=span*(.24+.75*spiral)+x*.24;
			h+=.16*lift*(1.+cos(curl))+.075*x;
			arc=(.29+.58*spiral)*smoothstep(.0,.28,span);
			dye=mix(vec3(.043,.16,.79),vec3(.076,.847,.982),spiral);
		}else if(effect==0){
			float ridge=sin(5.*a+t*4.+j);
			d=span*(.93-.16*j+.05*ridge)+x*w;
			h+=lift*(.113+.98*j*smoothstep(-.8,.85,ridge))+x*(.09+.091*j);
			arc=.32+.32*sin(curl)+.23*pulse;
			dye=mix(vec3(.98,.31,.05),tint,.5+.5*ridge);
		}else{
			// A captured gate or a landing hearth. Rising interlocked
			// bands with a stationary footprint at the true capture radius.
			float twist=sin(a*2.+t*4.8+j*PI);
			float flight=j<.5?.0:.5+.5*twist;
			d=span*(.97-j*(.068+.122*t)-.096*flight)+x*.19;
			h+=j*(.098+1.26*t)+flight*lift*.91+x*(.051+.058*j);
			arc=(j<.5?.58:.29)+.212*cos(curl);
			if(effect==7)dye=mix(vec3(.07,.53,.98),tint,flight);
		}
		vec2 side=polar(a);
		vec2 q=anchor+side*max(d,.011);
		vec2 dy=side.yx*vec2(.112,-.112);
		float level=surface_at(q);
		float mean=.5*(surface_at(q+dy)+surface_at(q-dy));
		// Respect rising and moving ground. Ease the height of the lifted
		// ends slightly, without projecting them across a whole hillside.
		float ground=mix(level,mean,.37);
		float hang=smoothstep(.12,1.31,h);
		ground+=clamp(surface_at(anchor)-ground,-.39,.39)*hang*.44;
		float fog=1.-smoothstep(.14,.46,abs(mean-level));
		shine=vec4(dye,arc*opacity*fog);
		profile=vec3(x,pulse,soft);
		VERTEX=world(q,ground+h);
	}else{
		// Soft, oriented dust or rising seeds. Quads are part of the same
		// mesh and never require new nodes or transforms per mote.
		float id=j-3.;
		float m=hash(id+.84);
		float n=hash(id+8.41);
		float p=hash(id+3.99);
		float k=clamp((t-.18*p)/(.67+.31*m),0.,1.);
		float a=id*2.39996323+k*(.48+.99*m);
		float r=span*(.36+.56*n);
		float h=.13+sin(PI*k)*(.16+.96*m);
		float energy=sin(PI*k)*(.54+.46*n);
		vec2 size=vec2(.092,.123)*(.68+m);
		if(effect==5){
			r=span*(.83+.28*n);
			h=.064+sin(PI*k)*(.12+.88*m);
			size*=.73;
		}else if(effect==3||effect==4||effect==6||effect==7){
			h=.066+k*(.89+2.67*m);
			r*=.68+.26*sin(k*PI);
			size*=vec2(1.,1.43);
			if(effect==3)dye=mix(vec3(.081,1.,.48),vec3(.92,1.,.235),n);
			if(effect==6)dye=mix(vec3(1.,.29,.032),tint,n);
		}else if(effect==1){
			a+=k*4.;
			h*=.41;
		}else if(effect==2){
			h=.087+1.72*k*m;
			size*=.77;
		}
		vec2 q=anchor+polar(a)*r;
		vec3 pos=world(q,surface_at(q)+h);
		vec2 xy=VERTEX.xy;
		float spin=a+sin(6.*t+p*3.);
		vec2 e=polar(spin);
		vec2 offset=mat2(e,vec2(-e.y,e.x))*(xy*size);
		VERTEX=pos+INV_VIEW_MATRIX[0].xyz*offset.x+INV_VIEW_MATRIX[1].xyz*offset.y;
		shine=vec4(dye,opacity*energy);
		profile=vec3(xy,1.);
	}
}
void fragment(){
	float depth=textureLod(depth_map,SCREEN_UV,0.).x;
	vec4 projected=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float meet=smoothstep(.0,.076,VERTEX.z-projected.z/max(.000001,projected.w));
	float x=profile.x;
	float pulse=profile.y;
	vec3 ink=shine.rgb;
	if(profile.z>1.5){
		// Broad amber pressure and a braided ivory edge, not a flat shell.
		float u=x+.073+pulse*.11;
		float core=exp2(-133.*u*u);
		float body=exp2(-6.8*x*x);
		float skirt=exp2(-42.*(x+.512)*(x+.512))*(.12+.31*pulse);
		ALBEDO=ink*(.54*body+.98*skirt+1.31*core)+vec3(1.,.84,.49)*core;
		ALPHA=shine.a*meet*(1.-smoothstep(.66,.993,abs(x)));
	}else if(profile.z>.5){
		float d=dot(profile.xy,profile.xy);
		float core=exp2(-17.*d);
		ALBEDO=ink*(2.5*core+.88*exp2(-4.3*d))+vec3(1.34*core);
		ALPHA=shine.a*meet*(1.-smoothstep(.49,1.,d));
	}else{
		float core=exp2(-75.*x*x);
		float halo=exp2(-5.3*x*x);
		ALBEDO=ink*(.52*halo+1.45*core)*(1.+.49*pulse)+vec3(.68*core*pulse);
		ALPHA=shine.a*meet*(1.-smoothstep(.61,1.,abs(x)));
	}
}
