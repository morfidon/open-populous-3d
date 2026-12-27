// One soldier of an instanced crowd. The pose comes from the baked clips of
// the real rig, everything else from one row of the crowd table.
uniform sampler2D crowd_poses:filter_nearest,repeat_disable;
uniform sampler2D crowd_table:filter_nearest,repeat_disable;
// joint matrices of the fallen, one row each
uniform sampler2D crowd_falls:filter_nearest,repeat_disable;
// x animation clock, y simulation clock, both in seconds
global uniform vec4 crowd_clock;

struct CrowdBone{vec4 a;vec4 b;vec4 c;};

float crowd_frame(vec4 c,out float last){
	last=floor(c.y+.5)-1.;
	float f=(crowd_clock.x-c.z)*c.w;
	float mode=fract(c.x);
	if(mode<.2)return clamp(f,0.,last);
	if(mode<.4)return mod(max(f,0.),last);
	f=mod(max(f,0.),last*2.);
	return f>last?last*2.-f:f;
}
CrowdBone crowd_bone(int bone,float row){
	int y=int(floor(row));
	float k=row-floor(row);
	int x=bone*3;
	vec4 a=texelFetch(crowd_poses,ivec2(x,y),0);
	vec4 b=texelFetch(crowd_poses,ivec2(x+1,y),0);
	vec4 c=texelFetch(crowd_poses,ivec2(x+2,y),0);
	if(k>.002){
		a=mix(a,texelFetch(crowd_poses,ivec2(x,y+1),0),k);
		b=mix(b,texelFetch(crowd_poses,ivec2(x+1,y+1),0),k);
		c=mix(c,texelFetch(crowd_poses,ivec2(x+2,y+1),0),k);
	}
	CrowdBone o;
	o.a=a;
	o.b=b;
	o.c=c;
	return o;
}
CrowdBone crowd_blend(CrowdBone p,float u,CrowdBone q,float w){
	p.a=p.a*u+q.a*w;
	p.b=p.b*u+q.b*w;
	p.c=p.c*u+q.c*w;
	return p;
}
CrowdBone crowd_palette(vec4 bones,vec4 weights,float row){
	CrowdBone m=crowd_bone(int(bones.x+.5),row);
	if(weights.x>.996)return m;
	m=crowd_blend(m,weights.x,crowd_bone(int(bones.y+.5),row),weights.y);
	if(weights.z>.004)m=crowd_blend(m,1.,crowd_bone(int(bones.z+.5),row),weights.z);
	if(weights.w>.004)m=crowd_blend(m,1.,crowd_bone(int(bones.w+.5),row),weights.w);
	return m;
}
float crowd_curve(float t){
	if(t<=0. || t>=1.)return 0.;
	if(t<.237)return smoothstep(0.,.237,t);
	if(t<.689)return 1.-1.149*smoothstep(.237,.689,t);
	return -.149*(1.-smoothstep(.689,1.,t));
}
vec2 crowd_turn(vec2 v,float a){
	float c=cos(a),s=sin(a);
	return vec2(v.x*c-v.y*s,v.x*s+v.y*c);
}
vec3 crowd_spin(vec3 v,vec3 r){
	float a=length(r);
	if(a<.0001)return v;
	vec3 k=r/a;
	return v*cos(a)+cross(k,v)*sin(a)+k*dot(k,v)*(1.-cos(a));
}
void crowd_apply(float slot,vec4 bones,vec4 weights,vec4 part,inout vec3 v,inout vec3 n,out mat4 model,out float who){
	int y=int(slot+.5);
	vec4 m0=texelFetch(crowd_table,ivec2(0,y),0);
	vec4 m1=texelFetch(crowd_table,ivec2(1,y),0);
	vec4 m2=texelFetch(crowd_table,ivec2(2,y),0);
	vec4 now=texelFetch(crowd_table,ivec2(3,y),0);
	vec4 old=texelFetch(crowd_table,ivec2(4,y),0);
	vec4 state=texelFetch(crowd_table,ivec2(5,y),0);
	model=transpose(mat4(m0,m1,m2,vec4(0.,0.,0.,1.)));
	who=state.z;
	if(now.x<0.){
		int pit=int(-now.x-.5);
		ivec4 at=ivec4(bones+.5)*3;
		vec4 a=vec4(0.),b=vec4(0.),c=vec4(0.);
		for(int i=0;i<4;i++){
			if(weights[i]<=.004)continue;
			a+=texelFetch(crowd_falls,ivec2(at[i],pit),0)*weights[i];
			b+=texelFetch(crowd_falls,ivec2(at[i]+1,pit),0)*weights[i];
			c+=texelFetch(crowd_falls,ivec2(at[i]+2,pit),0)*weights[i];
		}
		vec4 p=vec4(v,1.);
		v=vec3(dot(a,p),dot(b,p),dot(c,p));
		n=vec3(dot(a.xyz,n),dot(b.xyz,n),dot(c.xyz,n));
		return;
	}
	float last;
	float row=floor(now.x)+crowd_frame(now,last);
	// tension of the bow, freedom of the torso during a blow
	vec4 extra=texelFetch(crowd_poses,ivec2(CROWD_EXTRA,int(row+.5)),0);
	CrowdBone m=crowd_palette(bones,weights,row);
	float fresh=state.y>0.?clamp((crowd_clock.x-state.x)/state.y,0.,1.):1.;
	bool shaft=bones.x>28.5;
	if(fresh<1. && !shaft){
		float last0;
		CrowdBone before=crowd_palette(bones,weights,floor(old.x)+crowd_frame(old,last0));
		m=crowd_blend(m,fresh,before,1.-fresh);
	}
	if(bones.x>27.5 && !shaft)v.z-=extra.x*part.w;
	vec4 at=vec4(v,1.);
	v=vec3(dot(m.a,at),dot(m.b,at),dot(m.c,at));
	n=vec3(dot(m.a.xyz,n),dot(m.b.xyz,n),dot(m.c.xyz,n));
	// A blow, a recoil or a shove leans the drawn body over its planted feet.
	if(crowd_clock.y>state.w)return;
	vec4 hit0=texelFetch(crowd_table,ivec2(6,y),0);
	vec4 hit1=texelFetch(crowd_table,ivec2(7,y),0);
	vec4 shove=texelFetch(crowd_table,ivec2(8,y),0);
	vec4 spans=texelFetch(crowd_table,ivec2(9,y),0);
	float p0=(crowd_clock.y-hit0.w)/max(.01,spans.x);
	float p1=(crowd_clock.y-hit1.w)/max(.01,spans.y);
	float since=crowd_clock.y-shove.w;
	float standing=spans.z;
	float transfer=standing>.9?clamp(length(shove.xy)/.81,0.,1.)*(1.-smoothstep(.028,.181,since)):0.;
	if((p0<1.1 && p0>=0.) || (p1<1.1 && p1>=0.) || transfer>0.){
		float f0=crowd_curve(p0),f1=crowd_curve(p1);
		vec2 body=hit0.xy*f0+hit1.xy*f1;
		vec2 head=hit0.xy*crowd_curve(p0-.091)+hit1.xy*crowd_curve(p1-.091);
		float twist=hit0.z*f0+hit1.z*f1;
		vec2 axis=length(shove.xy)>.0001?normalize(shove.xy):vec2(0.);
		body+=axis*transfer*.138;
		twist+=sin(shove.z)*transfer*.083;
		float yaw=spans.w;
		body=crowd_turn(body,yaw);
		body*=min(1.,.441/max(.0001,length(body)))*extra.y;
		head=crowd_turn(head,yaw);
		head*=min(1.,.504/max(.0001,length(head)));
		twist=clamp(twist,-.258,.258);
		vec3 swing=vec3(body.y,twist*extra.y,-body.x);
		vec3 lag=vec3(head.y,twist,-head.x);
		float upper=clamp(part.x,0.,1.);
		float rise=mix(smoothstep(.09,.93,v.y),1.,upper);
		v=vec3(0.,1.11,-.03)+crowd_spin(v-vec3(0.,1.11,-.03),swing*(.664*part.x+.336*part.y));
		n=crowd_spin(n,swing*(.664*part.x+.336*part.y));
		if(part.z>.01){
			vec3 nod=(lag*.576-swing*.249)*part.z;
			v=vec3(0.,1.43,-.04)+crowd_spin(v-vec3(0.,1.43,-.04),nod);
			n=crowd_spin(n,nod);
		}
		v.xz+=body*.365*standing*rise;
		v.y-=(length(body)*.158*standing+transfer*.063*extra.y)*rise;
		if(transfer>0. && upper<.5){
			float phase=shove.z+(part.w<0.?3.14159:0.);
			vec2 cr_axis=crowd_turn(axis,yaw);
			float low=1.-smoothstep(.12,.85,v.y);
			v+=vec3(cr_axis.x*sin(phase),.37*max(0.,cos(phase)),cr_axis.y*sin(phase))*.209*transfer*extra.y*low;
		}
	}
}
