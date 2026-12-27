shader_type spatial;
// Low mist in a valley, or cloud that hangs on a hilltop: a breath with an
// inside, marched before the lens. It lies on its level, thins out upwards and
// never shows a sheet or an edge.
render_mode unshaded,cull_disabled,shadows_disabled,fog_disabled,depth_draw_never;
#define RIM false
#include "res://cloud_edge.gdshaderinc"
uniform sampler3D heads:repeat_enable,filter_linear_mipmap;
uniform int steps=26;
uniform vec3 tint:source_color=vec3(.80,.86,.93);
uniform vec3 shade:source_color=vec3(.60,.66,.80); // of its shadowed side, only with heads
uniform vec3 sun=vec3(0.,1.,0.);
uniform float thick=.34;
uniform float globe=36.;
uniform float reach=17.;
uniform float tall=1.;
uniform float hang=.7;       // how far it reaches down below its level
uniform float lump=0.;       // 0 a smooth breath, 1 round heads
uniform float clock=0.;      // seconds of the scene, so that every showing lies alike
uniform float knit=0.;       // higher: more gaps in it
uniform float drop=0.;       // the whole of it higher or lower
uniform float clear=10.;     // how far it gives way before the lens
varying flat vec3 eye;
varying flat mat3 turn;
void vertex(){
	turn=transpose(mat3(MODEL_MATRIX));
	eye=turn*(CAMERA_POSITION_WORLD-MODEL_MATRIX[3].xyz)-vec3(0.,drop,0.);
	POSITION=vec4(VERTEX.xy,1.,1.);
}
float body(vec3 q,out vec4 n,out vec4 m){
	n=textureLod(heads,q*vec3(.045,.085,.045),1.);
	m=textureLod(heads,q*vec3(.13,.21,.13)+n.bgr*.05,1.);
	return mix(n.b*.62+m.b*.38,m.r*.80+n.b*.34-.16,lump);
}
void fragment(){
	vec4 near=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,.5,1.);
	vec3 d=turn*(mat3(INV_VIEW_MATRIX)*normalize(near.xyz/near.w));
	float gate;
	float raw=standing(SCREEN_UV,RIM,gate);
	DEPTH=gate;
	if(raw<0.)discard;
	vec4 back=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,raw,1.);
	float wall=length(back.xyz/max(back.w,1e-7));
	// The round of its reach, then only as high as it lies.
	float a=dot(d.xz,d.xz);
	float b=dot(eye.xz,d.xz);
	float D=b*b-a*(dot(eye.xz,eye.xz)-reach*reach);
	if(D<=0.||a<1e-6)discard;
	float t0=max(.8,(-b-sqrt(D))/a);
	float t1=min(wall,(-b+sqrt(D))/a);
	float roof=1.7*tall+.3;
	float up=d.y+b/globe;
	float bend=a/(2.*globe);
	float high=eye.y+dot(eye.xz,eye.xz)/(2.*globe);
	float c=high-roof;
	float Q=up*up-4.*bend*c;
	if(Q<=0.){
		if(c>0.)discard;
	}else{
		t0=max(t0,(-up-sqrt(Q))/(2.*bend));
		t1=min(t1,(-up+sqrt(Q))/(2.*bend));
	}
	// From below: nothing before the ray comes up to where it hangs.
	float under=high+hang;
	if(under<0.)t0=max(t0,(-up+sqrt(max(0.,up*up-4.*bend*under)))/(2.*bend));
	if(t1<=t0)discard;
	float pace=(t1-t0)/float(steps);
	float sum=0.;
	vec3 glow=vec3(0.);
	float tau=1.;
	for(int i=0;i<steps;i++){
		float t=t0+(float(i)+.5)*pace;
		vec3 p=eye+d*t;
		float y=p.y+dot(p.xz,p.xz)/(2.*globe);
		vec3 q=vec3(p.x+clock*.11,y-clock*.012,p.z+clock*.04);
		vec4 n;
		vec4 m;
		float full=body(q,n,m);
		// Small heads on the round ones.
		float s=.5;
		if(lump>0.&&full>.3+knit){
			s=textureLod(heads,q*.37,.7).a;
			full-=(1.-s)*.20*lump;
		}
		float crest=tall*(.35+1.35*n.g);
		float lie=smoothstep(-hang,0.,y)*(1.-smoothstep(crest*.15,crest,y));
		float rho=smoothstep(.40+knit,.78+knit-.20*lump,full-lump*.30*(1.-lie))*lie;
		rho*=1.-smoothstep(reach*.45,reach*.98,length(p.xz));
		rho*=smoothstep(clear*.2,clear,t);
		// No line where it meets the ground or a trunk.
		rho*=smoothstep(0.,.7,wall-t);
		float alpha=1.-exp(-rho*pace*thick*.95);
		vec3 tone=tint*(.84+.26*m.r+.10*clamp(y/tall,0.,1.)+.30*lump*(s-.5));
		if(lump>0.&&alpha>.002){
			float there=textureLod(heads,(q+sun*.55)*vec3(.13,.21,.13)+n.bgr*.05,1.).r*.80+n.b*.34-.16;
			tone=mix(shade,tone,exp(-max(0.,there-.34)*3.2*lump));
		}
		glow+=tau*alpha*tone;
		tau*=1.-alpha;
	}
	sum=1.-tau;
	if(sum<.002)discard;
	ALBEDO=glow/sum;
	ALPHA=sum;
}
