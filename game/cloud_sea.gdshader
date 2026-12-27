shader_type spatial;
// A sea of cloud, marched. All lengths in metres of the scene, y up from the
// level of the cloud. A sheet across the lens: only the volume has a shape.
render_mode unshaded,cull_disabled,shadows_disabled,fog_disabled,depth_draw_never;
#define RIM false
#include "res://cloud_edge.gdshaderinc"
uniform sampler3D heads:repeat_enable,filter_linear_mipmap;
uniform sampler2D rolls:repeat_enable,filter_linear;
uniform vec3 moon=vec3(.3,.8,-.5);
uniform float globe=260.;
uniform int steps=84;
uniform float pace=1.;       // longer steps on the lower settings: through the air,
uniform float stride=1.;     // and inside the cloud
uniform bool rich=true;      // the second look at every cell and at the bank behind
uniform float shy=.75;       // how much shorter close over a surface
uniform float fine=1.;
uniform float swell=1.;      // how high the banks roll
uniform float broad=1.;      // how wide they are
uniform float far=120.;
uniform vec3 deep=vec3(.018,.040,.135);
uniform vec3 body=vec3(.085,.165,.430);
uniform vec3 shine=vec3(.66,.79,1.10);
uniform vec3 haze=vec3(.050,.095,.255);
uniform vec4 lamp=vec4(0.,0.,0.,.01);
uniform vec3 lamp_tone=vec3(0.);
uniform vec3 rocks[6];
uniform int rock_count=0;
uniform float gain=1.;
uniform float breath=.42;    // the thin haze above it
uniform float clear=1.1;       // how far it gives way before the lens
uniform float clock=0.;       // seconds of the scene, so that every showing lies alike
varying flat vec3 eye;
varying flat mat3 turn;

const float TOP=2.6;
const float LOW=-2.6;
void vertex(){
	turn=transpose(mat3(MODEL_MATRIX));
	eye=turn*(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz);
	POSITION=vec4(VERTEX.xy,1.,1.);
}
// Linear filtering shows its cells this close, easing makes little boxes of
// them. Two looks half a cell apart have neither.
vec4 soft(vec3 p,bool twice){
	if(!twice)return textureLod(heads,p,0.);
	const vec3 half_cell=vec3(.27,-.27,.27)/96.;
	return .5*(textureLod(heads,p+half_cell,0.)+textureLod(heads,p-half_cell,0.));
}
float level(vec3 p){return p.y+dot(p.xz,p.xz)/(2.*globe);}
// The lie of the land: how high the bank stands here, and how round its heads are.
vec2 land(vec3 p){
	float h=textureLod(rolls,(p.xz+vec2(clock*.10,clock*.045))*.031/broad,0.).r*swell-.55;
	// The lens looks over the nearest banks, never out of the middle of one.
	vec2 gap=p.xz-eye.xz;
	h-=clear*exp(-dot(gap,gap)*.045);
	// Mist climbs a little where something stands in it.
	// Right against it there are no heads, only a level that laps at the stone.
	float calm=0.;
	for(int i=0;i<rock_count;i++){
		float r=max(0.,distance(p.xz,rocks[i].xy)-rocks[i].z);
		float k=exp(-r*r*.28);
		h=mix(h,-.30,k);
		calm=max(calm,k*k*k*k*k*k);
	}
	return vec2(h,2.05*broad*(1.-.62*calm));
}
// How far inside the cloud, in metres; below zero outside.
float bank(vec3 p,vec2 lies,bool twice,out float crown){
	// The heads turn over slowly while they drift.
	crown=soft((p+vec3(clock*.10,-clock*.045,clock*.045))*vec3(.105,.125,.105)/broad,twice).r;
	return lies.x-level(p)+(crown-.55)*lies.y;
}
float small(vec3 p,bool twice){
	vec3 q=p+vec3(clock*.15,-clock*.085,clock*.03);
	return soft(q*.36,twice).a;
}
// The bank with its small heads, and open air round the lens.
float whole(vec3 p,float t,bool twice,out vec2 lies,out float crown,out float s,out float cut){
	lies=land(p);
	float f=bank(p,lies,twice,crown)-1.2*(1.-smoothstep(.3,2.4,t));
	float rough=fine*(1.-smoothstep(16.,44.,t));
	s=.6;
	cut=0.;
	if(rough>.01&&f>0.)s=small(p,false);
	// Only ever carves: nothing floats loose over the heads.
	cut=(1.-s)*(.34+.30*(1.-crown))*rough;
	return f-cut;
}
void fragment(){
	vec4 near=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,.5,1.);
	vec3 look=normalize(near.xyz/near.w);
	vec3 d=turn*(mat3(INV_VIEW_MATRIX)*look);
	float gate;
	float raw=standing(SCREEN_UV,RIM,gate);
	DEPTH=gate;
	if(raw<0.)discard;
	vec4 back=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,raw,1.);
	float wall=length(back.xyz/max(back.w,1e-7));
	// In and out of the layer, which bends away with its world.
	float a=dot(d.xz,d.xz)/(2.*globe);
	float b=d.y+dot(eye.xz,d.xz)/globe;
	float c=level(eye);
	float t0=0.;
	float t1=min(wall,far);
	float D=b*b-4.*a*(c-TOP);
	if(c>TOP){
		if(D<=0.||b>=0.)t1=-1.;
		else t0=(-b-sqrt(D))/(2.*a);
	}
	if(D>0.&&a>1e-7)t1=min(t1,(-b+sqrt(D))/(2.*a));
	float D2=b*b-4.*a*(c-LOW);
	if(D2>0.&&b<0.&&c>LOW)t1=min(t1,(-b-sqrt(D2))/max(2.*a,1e-7));
	float toward=dot(d,moon);
	// Thin edges in front of the moon light up.
	float silver=.10+.90*pow(max(0.,.5+.5*toward),5.);
	vec3 sum=vec3(0.);
	float tau=1.;
	float t=max(t0,.25);
	float last=t;        // the last place known to be clear air
	bool inside=false;
	float firm=1.;
	int used=0;
	// The step before: how thick it was there, how long, and its tone.
	float thick0=0.;
	float dt=0.;
	vec3 tone0=vec3(-1.);
	for(int i=0;i<steps;i++){
		if(t>=t1||tau<.03)break;
		used++;
		bool close=rich&&t<16.;
		float crown;
		float s;
		float cut;
		vec2 lies;
		float f=whole(eye+d*t,t,inside&&close,lies,crown,s,cut);
		if(!inside){
			if(f<=0.){
				last=t;
				// Close over a surface the steps are shorter, or they miss its thin caps.
				float go=max((.018+t*.0052)*pace*mix(shy,1.,smoothstep(0.,.35,-f)),-f*.5);
				// A ray that skims a long bank must not run out of steps and leave a hole.
				float hurry=smoothstep(.5,.9,float(i)/float(steps));
				t+=max(go,hurry*(min(t1,far*.7)-t)/float(steps-i));
				continue;
			}
			// Go back to where it begins. Steps that start on a smooth surface
			// leave no contour lines on it.
			float hi=t;
			for(int k=0;k<4;k++){
				float m=(last+hi)*.5;
				if(whole(eye+d*m,m,close,lies,crown,s,cut)>0.)hi=m;else last=m;
			}
			inside=true;
			// A scrap with air under it and behind it dissolves; what hangs on a bank stays.
			vec3 q=eye+d*hi;
			float none;
			float below=bank(q-vec3(0.,.42,0.),lies,false,none);
			float past=bank(q+d*.45,lies,false,none);
			firm=smoothstep(-.20,.12,max(below,past));
			thick0=0.;
			tone0.r=-1.;
			dt=(.022+hi*.003)*stride;
			t=hi+dt;
			continue;
		}
		vec3 p=eye+d*t;
		float wide=.20+.55*(1.-crown)+t*.010;
		// It thins out before anything solid: no line where the two meet.
		float rho=smoothstep(0.,1.,f/wide)*smoothstep(0.,.55,wall-t)*firm;
		float alpha=1.-exp(-(rho+thick0)*dt*3.);
		thick0=rho;
		if(alpha*tau>.004){
			// Two looks towards the moon: the head itself and the bank behind it.
			float none;
			float l1=bank(p+moon*.38,lies,false,none);
			float l2=l1-.55;
			if(rich){
				vec3 off=p+moon*1.5;
				l2=bank(off,vec2(textureLod(rolls,(off.xz+vec2(clock*.10,clock*.045))*.031/broad,0.).r*swell-.55,lies.y),false,none);
			}
			float lit=exp(-max(0.,l1+.20-.7*cut)*3.6-max(0.,l2+.30)*1.5);
			float high=smoothstep(-2.0,1.0,level(p));
			float open=smoothstep(.15,.95,crown)*(.25+.75*high)*(.55+.70*s);
			vec3 tone=mix(deep,body,open);
			tone+=shine*lit*(.34+.40*crown)*(.45+.55*high)*(.58+.66*s);
			tone+=shine*silver*exp(-max(0.,f)*4.)*lit*.7;
			vec3 to=lamp.xyz-p;
			float reach=dot(to,to)/(lamp.w*lamp.w);
			if(reach<12.){
				float seen=exp(-max(0.,bank(p+normalize(to)*.45,lies,false,none)+.2)*2.2);
				tone+=lamp_tone*seen*(.3+.7*crown)*(.35+.95*s)/(1.+reach*reach*1.6+reach);
			}
			tone=mix(tone,haze,1.-exp(-pow(t/52.,1.6)));
			alpha*=1.-smoothstep(far*.45,far*.98,t);
			sum+=tau*alpha*(tone0.r<0.?tone:(tone+tone0)*.5);
			tau*=1.-alpha;
			tone0=tone;
		}
		if(f<=0.){
			inside=false;
			last=t;
			t+=(.018+t*.0052)*shy*pace;
			continue;
		}
		// Short steps through a thin cap, long ones once it is thick.
		// What lies behind most of the cloud hardly shows: longer again.
		dt=min(min(.026+t*.0028+f*.5,.055+t*.015)*stride*mix(2.4,1.,smoothstep(.05,.55,tau)),(wall-t)*.4+.02);
		t+=dt;
	}
	// Out of steps far off, over cloud that is surely there: its plain tone.
	float dip=clamp(-b/max(2.*a,1e-6),t,max(t,t1));
	float under=c+b*dip+a*dip*dip;
	if(used>=steps&&under<-.2){
		float rest=tau*(1.-smoothstep(far*.45,far*.98,t))*(1.-smoothstep(-.9,-.2,under));
		sum+=rest*mix(body+shine*.22,haze,1.-exp(-pow(t/52.,1.6)));
		tau-=rest;
	}
	// The thin breath over it, thickest where the sea ends.
	float lowest=clamp(-b/max(2.*a,1e-6),0.,min(wall,far*1.4));
	float y=c+b*lowest+a*lowest*lowest;
	float veil=breath*exp(-max(0.,y+.2)*.62)*smoothstep(6.,60.,min(wall,far*1.4));
	// It lies on the sea: the sky overhead stays as dark as it was.
	veil*=exp(-max(0.,b)*7.);
	sum+=tau*veil*haze*1.5;
	tau*=1.-veil;
	float cover=(1.-tau)*gain;
	ALBEDO=sum/max(1e-4,1.-tau);
	// Half a step of an eight bit screen, so the glow in the sky has no rings.
	float grain=fract(52.9829189*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))))-.5;
	ALPHA=clamp(cover+grain*.006*step(.001,cover),0.,1.);
}
