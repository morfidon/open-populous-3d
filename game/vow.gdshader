shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add;
global uniform float tide_radius;
uniform sampler2D field:filter_linear,repeat_enable;
uniform sampler2D depth_map:hint_depth_texture,filter_nearest,repeat_disable;
uniform vec2 anchor;
uniform int effect=0;
uniform float span=1.;
uniform float age=0.;
uniform float remaining=0.;
uniform vec3 tint:source_color;
uniform bool red=false;
varying float energy;
varying vec3 color0;
varying float blaze;
varying float band_phase;
varying float across;
void vertex(){
	float arc=VERTEX.x;
	float edge=VERTEX.y;
	float i=VERTEX.z;
	float f=arc/TAU;
	float k=age;
	float seed=sin(i*13.47)*3.1;
	float a=arc+seed;
	float d=span;
	float width=.09;
	float h=.086;
	float alpha=.6;
	color0=tint;
	blaze=.5+.5*cos(a*7.+i*2.7+k*4.16);
	float enter=smoothstep(0.,.21,k);
	float fade=1.-smoothstep(-.68,0.,-remaining);
	if(i<.5){
		// Feather the outside of each short warning arc.
		alpha=.44;
		width=.146;
		if(effect==0)alpha*=1.-smoothstep(.76,1.,age);
		if(effect==5){
			width=.192;
			float tongues=smoothstep(-.58,.706,sin(arc*7.+.92*sin(arc*3.)+age*.74));
			alpha=(.078+.169*tongues)*(.766+.234*cos(age*5.12));
			alpha*=1.-smoothstep(1.65,2.38,k);
			color0=mix(tint,vec3(1.37,.308,.038),tongues);
		}
		if(effect==7){
			float breaks=.131+.69*smoothstep(-.42,.95,sin(arc*5.-age*1.916));
			width=.159;
			alpha=.237*breaks;
		}
	} else if(effect<0){
		float wave=sin(a*3.+k*1.83+i);
		d*=.51+.04*i+wave*.138;
		d+=.019*sin(7.*a+k*1.36);
		a+=k*.34;
		alpha=.058+.094*blaze;
		h+=.115*i+wave*.127+.093*edge;
		width=.32;
		color0=mix(tint,vec3(.317,.72,.027),blaze);
	} else if(effect==0 || effect==7){
		float storm=effect==7?1.:0.;
		float wave=storm>.5?smoothstep(0.,.61,k):smoothstep(.2,.94,k)*(1.-smoothstep(2.04,3.54,k));
		// Strips turn along the helices. A single crossing of a phase
		// seam is masked on both sides to avoid long chords in the air.
		float phase=fract(.72*f+.151*i+.49*k);
		float bell=smoothstep(.04,.22,phase)*(1.-smoothstep(.76,.966,phase));
		float level=mix(phase*phase,.85+.14*sin(arc+.51*i+k),storm);
		a=arc+seed+k*(3.45-.24*storm+.09*i);
		d=span*mix(.94,mix(.14+.55*phase,.23+.57*phase,storm)+.075*sin(i*.88+phase*3.),wave);
		h+=.037*i+wave*level*3.47;
		width=.025+.061*wave+.013*sin(k*7.+i);
		h+=width*edge*1.21;
		alpha=bell*(.37+.16*sin(k*6.+seed))*(.15+.85*wave)*(1.-.49*storm);
		if(storm>.5){
			// A few loose, faint gusts at the lower edge of the storm.
			// The electrical warning and rain reveal the rest of the field.
			alpha*=i<3.5?.437:.0;
			width*=.831;
		}
		if(effect==0){
			// A trace of magic shines through the dust. No opaque bands.
			alpha*=i<3.5?.47:.0;
			width*=.92;
			color0=mix(vec3(.101,.58,.87),tint,blaze);
		}
	} else if(effect==1){
		// The perimeter stays open at eye height. Cool light climbs
		// the interleaved facets of the shield before thinning at the crown.
		float seam_angle=(i-1.)*.785398+k*.17;
		float section=sin(.5*arc);
		float lift=section*(.66+.23*sin(i*1.71+k*.57));
		d=span*sqrt(1.-lift*lift);
		h+=lift*span*.626;
		a=seam_angle+arc*.39;
		float glint=smoothstep(.71,.99,cos(arc*1.87+k*2.32-i*2.15));
		width=.133+.094*glint;
		h+=edge*(.087+.021*glint);
		alpha=.19+.088*glint+.069*cos(k*2.+i);
		color0=mix(vec3(.075,.274,.94),vec3(.27,.97,1.),lift);
		blaze=glint;
	} else if(effect==2){
		float fold=cos(a*3.+k+i);
		h+=.082*i+.119*fold+edge*.079;
		d=span*(.57+.32*sin(2.*a+k*.6+i));
		a+=k*.25;
		width=.39;
		alpha=.06+.069*blaze;
		color0=mix(tint,vec3(.079,.356,.649),fold*.5+.5);
	} else if(effect==3){
		float wave=fract(k*.79+i*.334);
		d*=wave*(.97+.026*sin(a*7.+k*2.));
		alpha=(.21+.147*blaze)*sin(PI*wave)*(i>3.?.0:1.);
		width=.211;
		h+=.057*sin(a*5.+k*3.);
	} else if(effect==4){
		float wave=fract(k*.51+i*.213);
		float bloom=sin(a*4.+k*.52+i*1.37);
		a+=.51*k;
		h+=wave*wave*(1.64+.62*bloom)+edge*.092;
		d*=.96-.47*wave+.084*bloom;
		alpha=(.142+.16*blaze)*sin(PI*wave)*(i>5.?.0:1.);
		width=.182;
		color0=mix(vec3(.22,.91,.44),vec3(.58,.93,.97),wave);
	} else if(effect==5){
		// Narrow, irregular feeder cracks point away from the vent.
		// They spread gradually during the warning, then disappear under
		// the rising rim. Each follows the unsmoothed terrain height.
		float warning=smoothstep(.0,1.64,k);
		float branch=f*(.25+.75*warning);
		float toe=.67+.224*(.5+.5*sin(i*7.7));
		float turn=.084*sin(f*10.+seed)+.036*sin(f*33.-seed);
		d=span*(.049+toe*branch);
		float gauge=.095+.068*warning-.047*f;
		a=i*2.39996323+.214*sin(seed)+turn+edge*gauge/max(.18,d);
		h=.071+.037*sin(f*PI);
		width=.0;
		float flare=.46+.53*smoothstep(-.47,.964,sin(11.*f-k*8.26+i));
		alpha=(.236+.472*warning)*flare*(1.-smoothstep(1.633,2.106,k));
		color0=mix(tint,vec3(1.28,.419,.042),blaze);
	} else if(effect==6){
		// The echo belongs to the figure, not to the hillside behind it.
		// A gold double image orbits at shoulder height.
		float wave=fract(k*.57+i*.318);
		a=arc*.82+k*1.45+i*2.08;
		h+=wave*.97+edge*.056;
		d=span*(.14+.31*wave+.062*sin(a*2.+k));
		width=.119;
		alpha=(.21+.13*blaze)*sin(PI*wave)*(i>3.?.0:1.);
	} else if(effect==8){
		float wave=fract(k*.7+i*.168);
		a-=k*.39;
		float lope=sin(4.*a+i*1.82+k*3.);
		d*=.07+.91*wave;
		h+=wave*(.43+.32*lope)+edge*.114;
		width=.172;
		color0=mix(vec3(1.,.264,.043),tint,blaze);
		alpha=.46*sin(PI*wave)*(i>5.?0.:1.);
	}
	float flicker=.61+.39*smoothstep(-.87,.84,sin(arc*4.+seed+k*2.83));
	float seam=i>.5?smoothstep(.0,.12,f)*smoothstep(.0,.14,1.-f):1.;
	energy=fade*enter*flicker*seam*max(0.,alpha);
	band_phase=i>.5?1.:.48+.38*smoothstep(-.63,.43,sin(arc*6.-k*1.32));
	across=edge;
	vec2 q=anchor+vec2(cos(a),sin(a))*(d+edge*width);
	float ground=textureLod(field,q/vec2(256.,128.)+.5+.5/vec2(512.,256.),0.).r;
	vec2 ll=q/tide_radius;
	vec3 up=vec3(sin(ll.x)*cos(ll.y),-sin(ll.y),cos(ll.x)*cos(ll.y));
	float center=textureLod(field,anchor/vec2(256.,128.)+.5+.5/vec2(512.,256.),0.).r;
	float elevation=max(0.,ground);
	energy*=1.-smoothstep(.61,1.6,elevation-center-h);
	if(effect==6){
		elevation=max(.0,center);
		if(i<.5)energy*=1.-smoothstep(.27,.65,abs(ground-center));
	}else if(effect!=5){
		elevation+=clamp(max(.0,center)-elevation,-.82,.82)*smoothstep(.09,1.72,h)*.84;
	}
	VERTEX=up*(tide_radius+elevation+h);
}
void fragment(){
	float depth=textureLod(depth_map,SCREEN_UV,0.).x;
	vec4 proj=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float meet=smoothstep(.0,.064,VERTEX.z-proj.z/max(.000001,proj.w));
	float d=across*across;
	float hot=exp2(-39.*d);
	float halo=exp2(-4.81*d);
	vec3 dye=mix(color0,vec3(1.,.112,.024),red?.59:.0);
	ALBEDO=dye*(.82*halo+1.62*hot)+vec3(.65*blaze*hot);
	ALPHA=energy*band_phase*meet*(1.-smoothstep(.44,1.,d));
}
