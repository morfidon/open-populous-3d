shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, skip_vertex_transform;

global uniform float tide_radius;
uniform sampler2D field : filter_linear,repeat_enable;
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform sampler2D depth_map : hint_depth_texture,filter_nearest,repeat_disable;
uniform float clock;
uniform float gain=1.;
varying vec4 radiance;
varying vec3 profile;
varying vec2 drift;

float terrain(vec2 q){
	return textureLod(field,q/vec2(256.,128.)+.5+.5/vec2(512.,256.),.0).r;
}
vec3 world(vec2 q,float alt){
	vec2 a=q/tide_radius;
	return vec3(sin(a.x)*cos(a.y),-sin(a.y),cos(a.x)*cos(a.y))*(tide_radius+alt);
}
vec2 polar(float a){return vec2(cos(a),sin(a));}
vec2 turn(vec2 d){return vec2(-d.y,d.x);}
float pick(float x){return fract(sin(53.17*x+1.67)*14371.72);}
vec2 path(float t,float seed){
	vec2 axis=polar(seed);
	float fold=sin(t*18.+seed)+.43*sin(t*47.-seed*3.);
	return axis*t+turn(axis)*(.047*fold*sin(PI*t));
}
void vertex(){
	// Each effect uses the same immutable surface, with one short-lived
	// instance per real strike. There is no screen-space explosion overlay.
	int kind=int(round(INSTANCE_CUSTOM.x));
	float heading=INSTANCE_CUSTOM.y;
	float age=max(.0,clock-INSTANCE_CUSTOM.z);
	float variety=INSTANCE_CUSTOM.w;
	vec2 origin=MODEL_MATRIX[3].xz;
	float radius=MODEL_MATRIX[3].y;
	bool electric=kind<=1;
	bool meteor=kind==2;
	bool fault=kind==3;
	bool vent=kind==4;
	float lifetime=kind==0?.83:(kind==1?.56:(meteor?.71:(fault?1.14:1.28)));
	float t=clamp(age/lifetime,.0,1.);
	float i=VERTEX.z;
	float a=pick(i*1.529+variety*33.);
	float b=pick(i*2.83+variety*27.);
	float c=pick(i*3.48+variety*19.);
	vec3 tint=vec3(1.);
	float intensity=.0;

	if(i<11.5){
		float f=VERTEX.x;
		float side=VERTEX.y;
		float arm=mod(i,6.);
		float angle=heading+arm*2.39996323+variety*TAU;
		vec2 axis=polar(angle);
		vec2 lateral=turn(axis);
		vec2 xy=vec2(.0);
		float lift=.0;
		float width=.08;
		float delay=.0;
		float hot=.0;
		if(electric){
			// Secondary currents split from an exact knot of the main
			// channel and turn away across the local ground.
			float len=radius*(.69+.294*pick(arm+variety*13.));
			float root=7./18.;
			float reach=f;
			if(i<5.5){
				xy=path(f,angle)*len;
				width=.158-.073*f;
			}else{
				float bend=(mod(arm,2.)<.5?-1.:1.)*(.46+.76*a);
				xy=(path(root,angle)+path(f,angle+bend)*(.33+.165*b))*len;
				lateral=turn(polar(angle+bend));
				reach=root+.507*f;
				width=.083-.044*f;
			}
			delay=reach*.161;
			float flash=t-delay;
			intensity=smoothstep(.0,.038,flash)*(1.-smoothstep(.102,.66,flash));
			intensity*=i<5.5?.71:.47;
			float return0=flash-.276;
			hot=.57+.38*exp2(-158.*return0*return0);
			tint=mix(kind==0?vec3(.043,.354,1.34):vec3(.31,.118,1.17),vec3(.46,1.32,2.38),hot);
			lift=.08+.039*sin(PI*f);
		}else if(meteor){
			// Ejecta carry the incoming angle. The bright head ends on
			// contact, leaving short, curved fissures in the landing fan.
			angle=heading+(a-.5)*(i<7.5?2.54:TAU);
			axis=polar(angle);
			lateral=turn(axis);
			xy=path(f,angle)*radius*(.414+.56*b);
			lift=.068+.03*c;
			width=(.133-.063*f)*(.81+.37*c);
			float spread=t-.047*c-.199*f;
			intensity=.39*smoothstep(.0,.051,spread)*(1.-smoothstep(.04,.59,spread));
			hot=1.-smoothstep(.0,.34,spread);
			tint=mix(vec3(.64,.041,.002),vec3(1.81,.571,.028),hot);
		}else if(fault){
			// Feather short, offset branches along the real fracture.
			// The heaved lips brighten just as each advancing crack opens.
			axis=polar(heading);
			lateral=turn(axis);
			float along=(f-.5)*1.17;
			float across=.092*sin(7.*f+variety*TAU)+.065*sin(17.*f+.14*i);
			if(i<1.5){
				across+=(i-.5)*(.193+.072*sin(PI*f));
				width=.186;
			}else{
				float sign0=mod(i,2.)<.5?-1.:1.;
				along=(a-.5)*.81+f*(.21+.53*b);
				across=sign0*(.061+f*(.41+.528*c))+.039*sin(f*19.+i);
				width=.127-.065*f;
				lateral=normalize(lateral*.42-axis*sign0);
			}
			xy=radius*(axis*along+turn(axis)*across);
			float spread=t-.177*f-.069*a;
			intensity=(i<1.5?.77:.406)*smoothstep(.0,.049,spread)*(1.-smoothstep(.164,.754,spread));
			hot=1.-smoothstep(.021,.511,spread);
			lift=.066+.032*hot;
			tint=mix(vec3(.73,.042,.005),vec3(2.072,.534,.029),hot);
		}else{
			// Lava fans crest, break and fall towards the expanding rim.
			angle=heading+i*2.39996323+.38*a;
			axis=polar(angle);
			lateral=turn(axis);
			float curl=.13*sin(PI*f)*sin(f*3.72+5.*b);
			xy=radius*(axis*f*(.59+.389*a)+lateral*curl);
			float flow=t-.111*b-f*(.457+.17*a);
			float strand=smoothstep(.0,.076,flow)*(1.-smoothstep(.069,.292,flow));
			lift=.08+(1.11+1.86*c)*4.*f*(1.-f);
			width=(.174+.074*b)*(1.-.39*f);
			intensity=strand*.71;
			hot=1.-smoothstep(.12,.83,f);
			tint=mix(vec3(1.68,.189,.009),vec3(2.88,.979,.162),hot);
		}
		vec2 q=origin+xy+lateral*side*width;
		float rock=terrain(q);
		float height=max(.0,rock);
		if(vent){
			// Interpolate the arc in free air, then meet the real slope.
			float start=max(.0,terrain(origin));
			height=mix(height,start,.73*sin(PI*f));
		}
		float surface=electric?1.:smoothstep(.0,.217,rock);
		intensity*=surface*smoothstep(.0,.094,f)*(1.-smoothstep(.77,1.,f));
		VERTEX=(VIEW_MATRIX*vec4(world(q,height+lift),1.)).xyz;
		profile=vec3(side,.0,hot);
		drift=vec2(.193*i+f*.42-.36*t,.218*i+.047*side+.041*t);
	}else{
		// A small number of fragments trace ballistic paths at the edge,
		// stretched along their projected velocities rather than the view.
		float k=clamp((t-.127*c)/(.557+.254*b),.0,1.);
		float angle=heading+i*2.39996323+.49*a;
		if(meteor)angle=heading+(a-.5)*3.63;
		if(fault)angle=heading+(mod(i,2.)<.5?-1.:1.)*(.714+1.68*a);
		vec2 axis=polar(angle);
		float range0=radius*(.326+.639*b);
		float peak=electric?.32:(vent?2.42:(fault?.97:.66));
		peak*=.413+.573*c;
		vec2 q=origin+axis*(.051+range0*k);
		float rock=terrain(q);
		float alt=max(.0,rock)+.073+peak*4.*k*(1.-k);
		vec3 pos=world(q,alt);
		vec3 trajectory=world(q+.024*axis*range0,alt+.096*peak*(1.-2.*k))-pos;
		vec3 point=(VIEW_MATRIX*vec4(pos,1.)).xyz;
		vec2 forward=normalize((VIEW_MATRIX*vec4(trajectory,.0)).xy+vec2(.000001,.0));
		vec2 st=VERTEX.xy;
		float size=(.022+.018*b)*(vent?1.49:1.);
		point.xy+=(turn(forward)*st.x+forward*st.y*(2.67+2.17*a))*size;
		VERTEX=point;
		tint=electric?vec3(.237,.86,1.94):mix(vec3(1.66,.111,.008),vec3(2.51,.919,.104),c);
		intensity=.84*smoothstep(.0,.096,k)*(1.-smoothstep(.296,.969,k));
		if(!electric)intensity*=smoothstep(.0,.209,rock);
		profile=vec3(st,2.);
		drift=vec2(.0);
	}
	radiance=vec4(tint,intensity*gain*(1.-smoothstep(.821,.999,t)));
}
void fragment(){
	float depth=textureLod(depth_map,SCREEN_UV,.0).x;
	vec4 floor_pos=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float soft=smoothstep(.0,.074,VERTEX.z-floor_pos.z/max(.000001,floor_pos.w));
	float shape=.0;
	float spark=.0;
	if(profile.z>1.5){
		float d=dot(profile.xy,profile.xy);
		shape=1.-smoothstep(.214,.995,d);
		spark=exp2(-8.51*d);
	}else{
		float grain0=textureLod(grain,drift,.84).r;
		float x=profile.x+.212*(grain0-.5);
		float mask=1.-smoothstep(.51,.997,abs(profile.x));
		shape=exp2(-5.91*x*x)*mask*(.473+.98*grain0);
		spark=exp2(-64.*x*x)*mask*(.34+.67*profile.z);
	}
	ALBEDO=radiance.rgb*(.674*shape+1.62*spark)+vec3(.31*spark);
	ALPHA=radiance.a*soft*smoothstep(.12,.49,-VERTEX.z);
}
