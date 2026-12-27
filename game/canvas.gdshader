shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D map:source_color,filter_linear_mipmap_anisotropic;
uniform vec4 climate;
global uniform vec4 bounce;
global uniform vec4 amber_edge;
#include "res://sun_scatter.gdshaderinc"
uniform bool red=false;
uniform vec3 banner=vec3(0.);
uniform float time;
uniform float rich=1.;
// Build 45: folds travel from the luff to the leech, the sun shines through.
uniform bool alive=false;
instance uniform float reef=0.;
varying vec3 local;
varying float upward;
varying float air;
varying float grainphase;
varying vec2 drift;

float grit(vec2 p) {
	vec3 z=fract(p.xyx*vec3(.1031,.1030,.0973));
	z+=dot(z,z.yzx+33.33);
	return fract((z.x+z.y)*z.z);
}
float fibre(vec2 q){
	vec2 i=floor(q);vec2 f=fract(q);f=f*f*(3.-2.*f);
	return mix(mix(grit(i),grit(i+vec2(1.,0.)),f.x),mix(grit(i+vec2(0.,1.)),grit(i+1.),f.x),f.y);
}
// Distance inward from head, tack and clew in unscaled model coordinates.
vec3 panel(vec2 p){
	float luff=p.x+.528-(p.y+.269)*.232;
	float foot=p.y+.269-(p.x+.528)*.047;
	float leech=.600-(p.x+.322)*.77-p.y;
	return vec3(luff*.973,foot,leech*.792);
}
float shape(vec2 p,float breeze){
	vec3 d=max(vec3(.0),panel(p));
	float stretch=clamp(23.1*d.x*d.y*d.z,0.,1.);
	return stretch*(.098+.016*sin(p.y*6.+breeze)+.009*sin(p.x*11.+p.y*9.+breeze*1.41));
}
void vertex(){
	local=VERTEX;
	vec3 centre=MODEL_MATRIX[3].xyz;
	float phase=time*(1.36+.7*climate.w)+dot(centre,vec3(.015,.021,.036));
	grainphase=phase;
	float tension=.91+.1*sin(phase*.68);
	// Haul the foot of the sail up along the mast while passengers board.
	// Alpha stores the same hoist weight on every LOD, including shadow geometry.
	VERTEX.y+=.449*reef*(1.-COLOR.a);
	float pressure=1.-.59*reef;
	float billow=shape(local.xy,phase)*pressure;
	float ripple=.0;
	if(alive){
		vec3 rim0=max(vec3(.0),panel(local.xy));
		float loose=clamp(9.*min(rim0.y,rim0.z)*rim0.x,.0,1.)*(1.-reef);
		float run=local.x*10.5+local.y*4.2-time*(2.7+1.4*climate.w);
		float gust=.62+.38*sin(time*.81+dot(centre,vec3(.418,-.194,.266)));
		ripple=loose*gust*(.024*sin(run)+.009*sin(run*2.3+1.7));
		billow=billow*mix(.80,1.16,gust)+ripple;
	}
	if(local.y>-.34){
		VERTEX.z+=tension*billow;
		// Give the deck crew headroom, with a fair curve at either end of the boom.
		VERTEX.y+=.034*smoothstep(-.34,-.235,local.y)*(1.-smoothstep(-.24,.47,local.y))*smoothstep(-.607,-.47,local.x)*(1.-smoothstep(.62,.85,local.x));
	}
	drift=vec2(shape(local.xy+vec2(.01,0.),phase)*pressure-billow,shape(local.xy+vec2(0.,.01),phase)*pressure-billow)*tension*100.;
	if(alive){
		float run=local.x*10.5+local.y*4.2-time*(2.7+1.4*climate.w);
		drift+=vec2(10.5,4.2)*.017*cos(run)*(1.-reef);
	}
	air=billow;
	upward=dot(normalize(centre),normalize(MODEL_NORMAL_MATRIX*NORMAL));
}
float line(float d,float w,float aa){return 1.-smoothstep(w-aa,w+aa,abs(d));}
float sunmark(vec2 mark,float aa){
	float r=length(mark);
	float a=atan(mark.y,mark.x+.00001);
	float teeth=cos(10.*a);
	float corona=smoothstep(.86-aa*2.,.86+aa*2.,teeth+(.905-r)*2.34)
				 *smoothstep(.638-aa,.638+aa,r)*(1.-smoothstep(.926-aa,.926+aa,r));
	float sun=max(corona,max(line(r-.504,.062,aa),line(r,.318,aa)));
	float wave=0.;
	for(int j=0;j<3;j++){
		float row=float(j);
		float y=mark.y+.194+.212*row-.065*sin(mark.x*5.45+row*.43);
		float taper=.941-.219*row;
		wave=max(wave,line(y,.058,aa)*(1.-smoothstep(taper-aa,taper+aa,abs(mark.x))));
	}
	return max(wave,sun*smoothstep(-.02-aa,-.02+aa,mark.y));
}
void fragment(){
	vec3 base=texture(map,UV).rgb*COLOR.rgb;
	vec2 p=local.xy;
	vec3 d=panel(p);
	float hem=min(d.x,min(d.y,d.z));
	float aa=max(.00025,.52*max(fwidth(p.x),fwidth(p.y)));
	vec2 timber=vec2(local.x+.37*local.z,local.y*9.);
	float tonal=fibre(timber*8.15);
	float dry=fibre(timber*19.4);
	vec3 c=base*(.63+.46*tonal+.249*dry);
	ROUGHNESS=.79;
	SPECULAR=.19;
	float edge=smoothstep(.012,.115,base.b-max(base.r,base.g));
	float sail=max(edge,smoothstep(.031-aa,.045+aa,hem)*.98)*smoothstep(-.012-aa,.006+aa,hem);
	vec2 qc=p+vec2(.149,-.039);
	vec2 fabric=mat2(vec2(.975,.224),vec2(-.224,.975))*qc;
	float mottled=fibre(fabric*10.);
	float blot=fibre(fabric*29.);
	float warp=fibre(fabric*vec2(246.,28.));
	float weft=fibre(fabric*vec2(21.,212.));
	float minute=fibre(fabric*378.);
	float detail=1.-smoothstep(.0012,.0052,aa);
	float small=1.-smoothstep(.003,.012,aa);
	float rough=(warp+weft-1.)*.43+(minute-.5)*.49;
	float shade=1.+(.5-mottled)*.21+(.5-blot)*.259+rough*detail;
	// Strips cut on a bias. Fold ridges converge on the lashings.
	float s=(p.x+.528-.232*(p.y+.269))/.177;
	float t=fract(s);
	float strip_dye=grit(vec2(floor(s),2.));
	float roll=sin(6.283*t-1.6)+.28*sin(12.566*t+1.);
	float bend=sin(grainphase*1.9-p.x*9.5+3.1*p.y);
	float diag=sin((p.y+.76*p.x)*36.+2.*mottled+bend*.78);
	float gathered=sin(41.*p.y+6.*p.x+sin(25.*p.x)*.46+.76*bend);
	float crease=(.19*roll+.13*diag+.16*gathered*(1.-smoothstep(.048,.36,hem)))*small;
	float seam=line(min(t,1.-t)*.177,.0032,aa)*small;
	float rim=line(hem-.032,.008,aa);
	float stitches=(line(hem-.049,.0024,aa)+line((t-.05)*.177,.0016,aa))*smoothstep(-.25,.25,cos(286.*fabric.y+fabric.x*27.))*small;
	float wear=smoothstep(.154,.41,.38*blot+.33*warp+.29*mottled-.318)*.24*detail;
	vec3 dye=red?vec3(.516,.047,.022):vec3(.016,.099,.46);
	vec3 faded=red?vec3(.76,.241,.077):vec3(.11,.384,.683);
	if(banner.g>.0001){dye=banner;faded=banner*.84+vec3(.096,.128,.156);}
	if(alive && banner.g<=.0001){dye=red?vec3(.90,.034,.012):vec3(.012,.135,.86);faded=red?vec3(.98,.20,.06):vec3(.07,.36,.98);}
	vec3 cloth=mix(dye,faded,.07+.22*strip_dye+.126*air+wear+.046*bend);
	vec3 flax=mix(vec3(.66,.34,.087),vec3(.999,.815,.45),.34+.42*blot+.13*weft);
	float inset=smoothstep(.054,.081,hem);
	vec2 point=(p-vec2(-.114,.029))*vec2(5.1,4.78);
	float crest=sunmark(point+vec2(.012*(warp-.5),.02*(weft-.5))*detail,aa*6.5);
	crest*=inset*(.93-.21*wear);
	// A faded linen applique. Keep the team's colour dominant at strategy scale.
	cloth=mix(cloth,flax,clamp(.65*rim+.58*stitches+.91*crest,0.,1.));
	cloth*=mix(.53,1.,smoothstep(.012,.042,hem));
	cloth*=shade*max(.31,1.+rich*crease+.33*air-.385*seam);
	c=mix(c,cloth,sail);
	vec3 N=FRONT_FACING?NORMAL:-NORMAL;
	if(sail>.05){
		vec2 change=drift+vec2(.181*cos(6.283*t),.148*diag+.167*gathered)*rich*small;
		vec3 sheet=normalize(mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*vec3(-change,1.));
		if(dot(sheet,VIEW)<0.)sheet=-sheet;
		NORMAL=normalize(mix(N,sheet,.85*sail));
		ROUGHNESS=.94;
		SPECULAR=.073;
	} else { NORMAL=N; }
	float snow=smoothstep(.38,.93,upward+.34*(tonal-.5))*climate.z;
	ALBEDO=mix(c*(1.-climate.w*.27),vec3(.57,.641,.731),snow);
	EMISSION=(ALBEDO*.158+.008)*bounce.rgb*(.17+.55*sail+.7*air);
	if(alive){
		// Weave lets the light through, seams and lashings stay dark.
		BACKLIGHT=sail*c*(1.-.75*seam)*(1.-.5*rim)*vec3(1.,.86,.74)*(1.-snow);
		EMISSION+=sail*c*(.045+.10*climate.x)*(1.-.6*seam);
	}
	float shoulder=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	EMISSION+=sun_wrap(NORMAL,VIEW,ALBEDO,amber_edge,sail,.88);
}
