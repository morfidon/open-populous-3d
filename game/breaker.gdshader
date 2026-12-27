shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
global uniform float tide_radius;
uniform sampler2D field:filter_linear,repeat_enable;
uniform sampler2D curl_tex:filter_linear_mipmap,repeat_enable;
uniform sampler2D depth_map:hint_depth_texture,filter_nearest,repeat_disable;
uniform vec2 anchor;
uniform vec2 forward_axis;
uniform vec4 climate;
uniform vec3 sun;
uniform float breadth;
uniform float variant;
uniform float phase_time;
uniform float left;
uniform float density=1.;
uniform bool red=false;
vec3 normal_at(vec2 p){
	vec2 ll=p/tide_radius;
	return vec3(sin(ll.x)*cos(ll.y),-sin(ll.y),cos(ll.x)*cos(ll.y));
}
float altitude(vec2 p){
	return textureLod(field,p/vec2(256.,128.)+.5+.5/vec2(512.,256.),0.).r;
}
vec2 crosswise(vec2 d){return vec2(-d.y,d.x);}
float clearance(vec2 uv,vec3 p,mat4 ip){
	float d=textureLod(depth_map,uv,.0).x;
	vec4 projected=ip*vec4(uv*2.-1.,d,1.);
	return p.z-projected.z/max(.000001,projected.w);
}
vec3 sky_tint(float lit){
	vec3 day=mix(vec3(.66,.805,.89),vec3(1.05,1.,.845),lit);
	day=mix(day,vec3(.476,.618,.71),.63*climate.w);
	return mix(day,vec3(.139,.225,.36),climate.x);
}
#include "tidefield.gdshaderinc"
#include "wave_shape.gdshaderinc"
uniform int blocked=0;
uniform sampler2D overcast:repeat_enable,filter_linear_mipmap;
uniform sampler2D currents:repeat_enable,filter_linear_mipmap;
uniform vec3 disc;
uniform float dusk;
uniform float hours;
uniform float run;
varying vec3 trace;
varying vec4 wash;
varying vec3 place;
varying vec3 base_normal;
varying float pale;
varying float separation;
varying vec3 sheet;
varying float washout;
varying float coastal;
float lane(float h){
	if(blocked==0)return 1.;
	float lane_j=clamp(h*5.+5.,.0,10.);
	int lane_id=int(floor(lane_j));
	float a=(blocked&(1<<lane_id))!=0?.0:1.;
	float b=(blocked&(1<<min(10,lane_id+1)))!=0?.0:1.;
	return mix(a,b,smoothstep(.04,.96,fract(lane_j)));
}
// Fold the sheet over a pocket of air, then plunge through the stirred
// foot. The back is broad and low, with no freestanding vertical edge.
vec2 barrel(float v,vec4 m){
	float a=m.x;
	float c=m.y;
	vec2 peak=vec2(-.481+.21*c,a);
	vec2 lip=curl_point(m);
	vec2 inside=vec2(-1.32,a*.478);
	vec2 foot=vec2(.96+.643*c,a*.045);
	if(v<.37)return cubic(vec2(-8.39,-.18),vec2(-4.83,.09),vec2(-2.01,a*.921),peak,v/.37);
	if(v<.604)return crest_point(m,(v-.37)/.234);
	if(v<.719)return cubic(lip,lip+vec2(-.14,-.143-a*.217*c),vec2(-1.21,a*1.047),inside,(v-.604)/.115);
	if(v<.876)return cubic(inside,vec2(-1.437,a*.111),vec2(-.41,a*.027),foot,(v-.719)/.157);
	return cubic(foot,vec2(1.69,a*.052),vec2(2.13,.027),vec2(3.84,-.16),(v-.876)/.124);
}
// On a beach the hollow fills and the water spreads into a dense
// shallow bore. Its low trailing sheet still carries rolling foam.
vec2 profile(float v,vec4 m){
	vec2 crest=barrel(v,m);
	float spread=smoothstep(.193,.817,m.w);
	float x=-6.93+9.68*v;
	float lip=x-.143-.236*m.y+.93*(1.-smoothstep(.0,1.34,left));
	float head=exp2(-lip*lip*1.52);
	float rise=smoothstep(.0,.32,v)*(1.-smoothstep(.793,1.,v));
	float front=rise*(.154+(.554+.25*min(1.37,m.x))*head)*(.436+.564*smoothstep(.0,1.49,left));
	return mix(crest,vec2(x,front),spread);
}
void vertex(){
	float t=phase_time;
	float across=VERTEX.x*2.-1.;
	float v=VERTEX.y;
	bool deep_layer=VERTEX.z<-.5;
	float column=across*breadth;
	float fleck=textureLod(curl_tex,vec2(column*.126+variant,v*.63-t*.139),1.45).r;
	float fleck2=textureLod(curl_tex,vec2(column*.329+v*.49+variant,.044*column+t*.237),1.81).r;
	float rift=.146*sin(column*5.26+t*3.18+v*16.8+fleck2*2.7)+.39*(fleck2-.5);
	float envelope=smoothstep(.0,.768,t)*smoothstep(.0,1.32,left);
	float edge=1.-smoothstep(.55,1.,abs(across));
	vec2 base=anchor+crosswise(forward_axis)*column;
	float here=altitude(base);
	vec4 m=roll(column,t,here);
	washout=smoothstep(.193,.817,m.w);
	float lip_mask=smoothstep(.357,.516,v)*(1.-smoothstep(.612,.695,v));
	float skin=smoothstep(.13,.41,v)*(1.-smoothstep(.79,.99,v));
	vec2 section=profile(v,m);
	float knee=smoothstep(.22,.38,v)*(1.-smoothstep(.648,.756,v));
	section.y+=(.51*rift*knee-.64*abs(rift)*lip_mask)*(1.-.91*washout);
	section.x+=.6*rift*lip_mask;
	if(deep_layer){
		section=vec2(-1.849+1.25*smoothstep(.21,.981,v),m.x*(.048+.977*v));
		lip_mask=.0;
		skin=.91;
	}
	float leading=section.x+m.z+(.176*sin(v*15.3+column*3.6-t*2.7)
		+.18*(fleck-.5)+.086*sin(t*7.7+column*7.95+v*6.28))*lip_mask;
	vec2 bank_axis=crosswise(forward_axis);
	float slope=altitude(base+bank_axis*.64)-altitude(base-bank_axis*.64);
	float drain=clamp(-slope*.53,-.42,.42)+across*.47;
	vec2 xz=base+forward_axis*leading+drain*m.w*bank_axis*skin;
	float h=altitude(xz);
	vec3 normal=normal_at(xz);
	float bank=max(.0,h);
	coastal=smoothstep(.04,.827,-h);
	float alive=1.-smoothstep(2.48,3.35,bank);
	// A steep bank stops the shallow sheet below the rock face.
	float ramp=smoothstep(1.49,2.53,bank);
	float cliff=smoothstep(.67,1.41,abs(slope))*smoothstep(.931,1.89,bank);
	alive*=1.-washout*max(ramp,.78*cliff);
	float ruffle=.119*sin(v*36.3-t*4.6+.9*sin(column*2.6+t*3.1))+.247*(fleck-.5);
	ruffle+=lip_mask*.152*sin(t*4.57+v*11.7+column*6.37+.382*fleck);
	float wave=section.y+.38*ruffle*skin+.147*sin(column*4.83-t*4.44)*lip_mask;
	float chop=(.087+.044*sin(t*3.8+column*3.))*max(.0,sin(v*31.+t*3.+column*1.13));
	wave+=chop*smoothstep(.042,.25,v)*(1.-skin)*.9;
	float bed=mix(bank,max(.0,here),skin*.71*(1.-washout));
	float surface=swell(normal,h);
	float roll_h=wave*alive*envelope+.067+surface*(1.-.41*skin);
	roll_h+=m.w*skin*.057*(.57+fleck2);
	if(!deep_layer)roll_h=max(roll_h,.186*washout*skin*envelope);
	float tide=1.-smoothstep(-.25,.25,h);
	roll_h-=.174*tide*(1.-smoothstep(.0,.175,v));
	roll_h-=.24*tide*smoothstep(.891,1.,v);
	vec3 point=normal*(tide_radius+bed+roll_h);
	// Derivatives of each pair of neighbouring sections yield a smooth
	// rolling specular instead of a bright triangle at a wavelet corner.
	vec2 along=profile(min(1.,v+.008),m)-profile(max(.0,v-.008),m);
	vec4 right=roll(column+.082,t,here);
	vec4 left0=roll(column-.082,t,here);
	vec2 sideways=profile(v,right)-profile(v,left0);
	sideways.x+=right.z-left0.z;
	vec3 east=vec3(cos(xz.x/tide_radius),.0,-sin(xz.x/tide_radius));
	vec3 south=cross(east,normal);
	vec3 dir=east*forward_axis.x+south*forward_axis.y;
	vec3 axis=normalize(cross(dir,normal));
	vec3 tangent=dir*along.x+normal*along.y;
	vec3 across_sheet=axis*.164+dir*sideways.x+normal*sideways.y;
	sheet=normalize(cross(tangent,across_sheet)+normal*.000015);
	separation=roll_h-surface;
	place=point;
	base_normal=normal;
	pale=deep_layer?-1.:lip_mask;
	trace=vec3(column,v,max(.0,roll_h)/3.);
	wash=vec4((1.-smoothstep(1.91,3.5,-leading-run))*alive*lane(across),edge,m.y,leading);
	VERTEX=point-MODEL_MATRIX[3].xyz;
}
void fragment(){
	float t=phase_time;
	float v=trace.y;
	float h=trace.z;
	float x=trace.x;
	float gap=clearance(SCREEN_UV,VERTEX,INV_PROJECTION_MATRIX);
	
	if(pale<-.5){
		// Subsurface attenuation in the thickest part of the curl. A soft
		// falloff at the crest preserves translucency near the free lip.
		float flow=texture(curl_tex,vec2(.169*x-.04*t,.36*v-.24*t)).r;
		float thickness=smoothstep(.0,.28,v)*(1.-smoothstep(.726,1.,v));
		float veil=smoothstep(.0,.39,gap);
		float power=smoothstep(.0,.81,t)*smoothstep(.0,1.53,left);
		ALBEDO=mix(vec3(.006,.061,.099),vec3(.017,.281,.306),v)*sky_tint(.46)*(.77+.49*flow);
		ALPHA=.71*power*wash.x*wash.y*thickness*veil*smoothstep(.011,.331,separation)*(1.-washout);
	}else{
		// The underside races up to the lip. Backwash flows the other way.

		vec2 motion=vec2(.114*x+.071*sin(t*.79+x*.42)+variant,v*1.29+t*.391);
		float broad=texture(curl_tex,motion*vec2(.622,.921)+vec2(.027*t,.086*t)).r;
		float streak=texture(curl_tex,motion*vec2(3.2,.72)+vec2(.022*t,.14*t)+.122*broad).r;
		float lace=texture(curl_tex,motion*vec2(1.56,2.1)+vec2(.05*t,-.31*t)+.153*streak).r;
		float comb=texture(curl_tex,motion*vec2(4.1,2.22)+.243*lace+vec2(.07*t,-.53*t)).r;
		vec2 grain_uv=motion*vec2(9.78,4.7)+vec2(.021*t,-1.207*t)+.16*lace+.127*comb;
		float grain=texture(curl_tex,grain_uv).r;
		float spray=texture(curl_tex,grain_uv*2.465+vec2(.0,.93*t)+grain*.127).r;
		float envelope=smoothstep(.0,.63,t)*smoothstep(.0,1.12,left);

		float froth=smoothstep(.36,.743,.26*comb+.33*spray+.52*grain);
		float tail=1.-smoothstep(.127,.324,v);
		float front=smoothstep(.729,.886,v);
		float under=smoothstep(.642+.047*(comb-.5),.732,v)*(1.-smoothstep(.737,.823,v));
		float white=pale*.78-.239+(lace-.5)*.49+(comb-.5)*.63+.367*wash.z;
		float bubbles=smoothstep(.14,.842,white);
		float peel=clamp(.431+.62*(comb-.5)+.52*(streak-.5)+.67*(grain-.5),.0,1.);
		float edge_froth=1.-smoothstep(.0,.089,abs(v-.59+.072*(comb-.5)+.058*(lace-.5)));
		float web=1.-smoothstep(.011,.119,abs(comb+.16*(lace-.5)-.49));
		float rill=smoothstep(.44,.872,.63*streak+.37*comb);
		vec3 n=normalize(sheet+vec3(.000001));
		vec3 up=normalize(base_normal);
		vec3 eye=normalize(CAMERA_POSITION_WORLD-place);
		if(dot(n,eye)<.0)n=-n;
		vec3 east=normalize(vec3(up.z,.0,-up.x)+vec3(.00001));
		vec3 south=cross(east,up);
		vec2 chart=anchor+crosswise(forward_axis)*x+forward_axis*wash.w;
		vec2 wind=vec2(dot(chart,vec2(.951,.308)),dot(chart,vec2(-.308,.951)));
		vec4 ripple=texture(currents,wind*vec2(.207,.516)+vec2(.004*hours,.037*hours)+vec2(.047*lace,v*.736));
		vec3 tangent=normalize(cross(n,eye)+up*.0003);
		vec3 binormal=cross(n,tangent);
		vec3 ripples=tangent*(.232*(comb-.5)+.193*(ripple.r-.5)+.152*(grain-.5))
			+binormal*(.19*(streak-.5)+.231*(ripple.g-.5)+.174*(spray-.5));
		vec3 wet=normalize(n+ripples*1.83);
		n=normalize(n+ripples);
		float grazing=1.-clamp(abs(dot(eye,n)),.0,1.);
		float light=clamp(.53+.47*dot(n,sun),.0,1.);
		vec3 ray=reflect(-eye,n);
		vec3 glitter=reflect(-eye,wet);
		float shine=max(.0,dot(glitter,disc));
		float dazzle=max(.0,dot(glitter,sun));
		float scatter=smoothstep(.121,.952,h+.28*(broad-.5)+.22*(streak-.5));
		vec3 deep=vec3(.004,.053,.092);
		vec3 shoal=vec3(.004,.186,.249);
		vec3 body=mix(deep,shoal,scatter);
		float fresnel=.087+.53*pow(grazing,3.)*(.46+.76*peel);
		float sky_angle=dot(up,ray);
		float b=max(.0,sky_angle)*49.;
		float flight=sqrt(460.+b*b)-b;
		vec2 cloud_uv=vec2(chart.x,-chart.y)*.01171875+vec2(-.00186,-.00094)*hours+vec2(.286,.148);
		cloud_uv+=vec2(dot(east,ray),-dot(south,ray))*(flight/21.4);
		vec2 cumulus=textureLod(overcast,cloud_uv,1.56).rg;
		vec3 atmosphere=mix(vec3(.094,.283,.541),vec3(.74,.231,.054),dusk);
		atmosphere=mix(atmosphere,vec3(.16,.204,.272),climate.w);
		atmosphere=mix(atmosphere,vec3(.016,.043,.095),climate.x);
		vec3 soft_cloud=mix(vec3(.21,.306,.445),vec3(.38,.137,.055),dusk);
		vec3 layer=soft_cloud*cumulus.r+vec3(.76,.77,.83)*cumulus.g;
		layer*=1.-.84*climate.x-.24*climate.w;
		atmosphere=mix(atmosphere,atmosphere*(1.-cumulus.r)+layer,.73);
		atmosphere=mix(vec3(.017,.103,.119),atmosphere,smoothstep(-.73,.19,sky_angle));
		float clarity=(1.-climate.w)*(1.-climate.x);
		float disc_glow=pow(shine,42.)*1.76+pow(shine,213.)*4.12;
		float sun_glow=pow(dazzle,37.)*1.23+pow(dazzle,164.)*2.7;
		float lit_water=clamp(.721*h+.57*pale+.143,.0,1.)*(1.-under*.85);
		vec3 sun_hue=mix(vec3(1.,.739,.367),vec3(1.,.391,.053),dusk);
		// Ripples stretch the reflected solar path on a bending surface.
		vec3 azimuth=normalize(cross(disc,up)+east*.0001);
		float solar=1.-smoothstep(.056,.319,abs(dot(azimuth,glitter)));
		float sparkle=smoothstep(.625,.872,.277*spray+.19*ripple.g+.402*grain+.274*comb);
		float broken=solar*smoothstep(-.02,.872,shine)*(.041+2.18*sparkle);
		float plume=smoothstep(.519,.971,h+.16*pale)*(.13+.87*peel);
		float crackle=smoothstep(.527,.779,.283*spray+.19*ripple.r+.483*grain+.207*comb);
		float silver=plume*crackle*crackle*(1.836+3.11*max(shine,dazzle))*(1.-.17*under);
		vec3 glints=sun_hue*(disc_glow+sun_glow+broken+silver)*clarity*(.167+.91*peel)*lit_water;
		float back=clamp(.528-.46*dot(eye,disc),.0,1.);
		float thin=smoothstep(.36,1.1,h+.49*pale+.37*(streak-.5));
		float light_through=thin*back*(.43+.58*grain+.164*comb)*clarity*(1.-.83*under);
		vec3 glow=mix(vec3(.091,.397,.436),vec3(.877,.459,.187),dusk)*light_through;
		body*=.63+.37*light+.109*streak+.16*grain;
		body+=vec3(.017,.063,.071)*rill;
		body*=1.-.537*under;
		body=mix(body,atmosphere,fresnel);
		vec3 foam=mix(vec3(.106,.256,.334),vec3(.692,.89,.953),clamp(.1+froth*.76+.13*light,.0,1.));
		float whitewater=bubbles*(.147+.512*froth)+front*(.094+.67*froth);
		whitewater+=edge_froth*(.09+.63*froth)*(.46+.49*wash.z);
		float spume=smoothstep(.473,.837,peel+.182*lace)*(.4+.58*froth);
		whitewater+=spume*smoothstep(.161,.43,pale+.151*h)*.53;
		// Bright strands on the plunging lip leave the hollow dark.
		whitewater+=.162*web*rill*pale*wash.z*(1.-under);
		whitewater+=tail*smoothstep(.396,.74,.63*broad+.37*lace)*(.014+.57*froth);
		whitewater+=.285*web*smoothstep(.31,.81,broad)*(.35+.51*lace)*smoothstep(.25,.65,grain);
		whitewater+=smoothstep(.63,.873,.64*grain+.36*comb)*.49;
		body=mix(body,foam,clamp(whitewater,.0,1.));
		vec3 color=body*sky_tint(light)+glints*(1.-.46*clamp(whitewater,.0,1.))+glow;
		color+=vec3(.013,.052,.059)*climate.x*(.51+whitewater);
		float edge=smoothstep(.0,.116,v)*(1.-smoothstep(.909,1.,v));
		float dry=clamp(.063+h*1.76+whitewater*.66,.0,.941);
		// The naturally translucent rolling edge disappears in hundreds of
		// small bubbles. An opaque tangency would look like a glass shell.
		float tangent_fade=smoothstep(.044,.562,1.-grazing+.17*(peel-.49));
		float bend=smoothstep(.291,.421,v)*(1.-smoothstep(.746,.858,v));
		float jet=1.-smoothstep(.01,.125,abs(v-.59+.074*(streak-.5)+.063*(lace-.5)));
		dry*=mix(1.,.08+.81*tangent_fade+.125*peel,min(.96,.85*bend+.24*h));
		// The forward tongue breaks up before it doubles over. Ease the
		// return independently. The falling sheet is separate moving spray.
		float lip_v=v+.027*(comb-.5)+.028*(lace-.5);
		float tongue=smoothstep(.392,.532,lip_v)*(1.-smoothstep(.589,.691,lip_v));
		dry*=mix(1.,.025+.079*peel+.111*spume,tongue);
		float cavity=smoothstep(.614,.686,v)*(1.-smoothstep(.665,.762,v));
		// The return is behind the thin front shelf. Dissolve its upper
		// contour before the thicker, darker interior becomes visible.
		float back_edge=v+.029*(streak-.5)+.047*(comb-.5);
		float film=smoothstep(.578,.646,back_edge)*(1.-smoothstep(.656,.752,back_edge));
		dry*=mix(1.,.023+.083*peel+.091*spume,film);
		dry*=mix(1.,.643+.218*peel+.132*spume,cavity);
		dry*=mix(1.,.052+.318*peel+.163*spume,jet);
		vec3 facet=normalize(cross(dFdx(place),dFdy(place))+vec3(1e-12));
		float silhouette=smoothstep(.033,.579,abs(dot(facet,eye)));
		float foreshorten=1.-smoothstep(.005,.047,fwidth(v));
		dry*=mix(1.,.054+.94*silhouette*foreshorten,bend*(.92-.24*peel));
		dry*=mix(1.,.88-.68*grazing+.27*peel,front*.77);
		// Resolve contact against the same lifted sea as the keel. Falling
		// foam attenuates into the water instead of ending at a hard contour.
		float contact=smoothstep(.019,.37,separation+.145*(peel-.5));
		dry*=mix(.074+.161*peel,1.,contact);
		float side=smoothstep(.0,.83,wash.y+.347*(lace-.5));
		float mask=mix(wash.y,side,.63)*wash.x;
		// Opaque objects piercing the spray pull small, lit caustics
		// out of the fluid. Wrecks already in the fade pass are covered
		// independently of their distance-sorted center.
		float wet_contact=coastal*(1.-smoothstep(.0,.682,gap));
		wet_contact*=smoothstep(.163,.714,separation)*(1.-washout);
		float soft=smoothstep(.0,mix(.38,.17,wet_contact),gap);
		float combing=smoothstep(.327,.851,.287*lace+.363*grain+.47*spray);
		float froth_line=wet_contact*(.179+.58*combing+.437*web);
		color+=mix(vec3(.13,.497,.543),sun_hue,.42*crackle)*froth_line*(.171+.61*clarity);
		dry*=1.+.374*froth_line;
		// During the last second the crest rolls back. Streaks in the
		// shallower film take longer to drain than the leading foam line.
		if(washout>.001){
			float crossflow=.129*sin(x*3.13-4.1*t)+.541*(broad-.5)+.392*(comb-.5);
			float spent=1.-smoothstep(.0,1.34,left);
			float track=wash.w+crossflow+spent*(.616+.693*streak);
			float band=1.-smoothstep(.117,1.062,abs(track-.534));
			float froth_edge=1.-smoothstep(.038,.389,abs(track-.791+.223*(comb-.5)));
			float cell=1.-smoothstep(.0,.127,abs(comb+.143*(lace-.5)-.412));
			float churn=smoothstep(.44,.819,.24*spray+.33*comb+.391*grain+.223*lace);
			float trail=smoothstep(.317,.69,streak)*(.14+.97*cell)*(.34+.669*grain);
			// A strip of deeper water under the breaking ridge, pinched
			// into thin strands by cross currents over the submerged ground.
			float rake=1.-smoothstep(.014,.162,abs(streak+.177*(broad-.5)-.512));
			float slack=1.-smoothstep(.129,.731,abs(track+.227+.317*(streak-.5)));
			float line=rake*(.084+.48*churn)*(.47+.53*lace);
			float whites=churn*(.151+.534*band)+trail*.53+band*.176+froth_edge*.335;
			whites+=line*(.65+.74*slack)-slack*(.085+.123*band);
			vec3 shallow=mix(vec3(.006,.078,.117),vec3(.014,.319,.353),.73*streak+.26*broad);
			shallow+=atmosphere*(.091+.184*grazing);
			shallow*=1.-.192*slack;
			vec3 waterline=mix(shallow,vec3(.817,.964,1.067),clamp(whites,.0,1.))*sky_tint(.749);
			waterline+=glints*.347+sun_hue*crackle*crackle*.232*clarity;
			float foot=1.-smoothstep(1.11,2.38,track);
			float wake=smoothstep(-6.34,-2.68,track+.87*(broad-.5));
			float stream=foot*wake*clamp(.467+.216*band+.244*whites+.227*streak,.0,.942);
			stream*=1.-spent*(.59-.391*rake);
			color=mix(color,waterline,washout);
			dry=mix(dry,stream,washout);
			soft=mix(soft,smoothstep(.0,.162,gap),washout);
		}
		// Only where the opaque depth is closer than the ground directly
		// under the sheet, turn the leading edge against the obstruction.
		float column_depth=max(.0,gap)*max(.18,dot(eye,up));
		float pinch=smoothstep(.038,.227,separation-column_depth);
		float bow=1.-smoothstep(.36,1.49,abs(wash.w-.19+.175*(lace-.5)));
		float impact=pinch*bow*(1.-smoothstep(.084,.456,gap))*(1.-coastal);
		impact*=smoothstep(.03,.126,gap)*(.274+.53*combing+.196*web);
		color=mix(color,vec3(.731,.94,1.013)*sky_tint(.81),.69*impact);
		dry+=.231*impact*(1.-dry);
		ALBEDO=color;
		ALPHA=clamp(dry*edge*mask*soft*envelope*density,.0,.973);
	}
}
