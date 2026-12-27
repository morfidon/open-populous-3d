// Selection rings only (Looks "panel_bars"). ring.gdshader keeps the build 44 light.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
global uniform float tide_radius;
#include "res://tidefield.gdshaderinc"
uniform sampler2D field : filter_linear,repeat_enable;
uniform int kind=0;
uniform float snow;
uniform float clock;
uniform float far_k;
instance uniform vec4 paint=vec4(0.);
instance uniform vec3 extent=vec3(1.);
instance uniform float charge_progress=.0;
varying vec2 delta;
varying float tilt;
varying float grade;
void vertex(){
	// Suspended rings share the ground ring's soft profile, without
	// projecting the basket down to the map. Only a landing airship
	// needs the local terrain under the ring as it settles.
	if(kind==3){
		delta=VERTEX.xz;
		tilt=0.;
		grade=0.;
		vec3 point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
		if(extent.z<1.){
			vec3 radial=normalize(point);
			vec2 coords=vec2(atan(radial.x,radial.z),-asin(clamp(radial.y,-1.,1.)))*tide_radius;
			vec2 sample_at=coords/vec2(256.,128.)+.5+.5/vec2(512.,256.);
			float ground=textureLod(field,sample_at,0.).r;
			float h=max(ground,0.)+.041+snow*.033+swell(radial,ground);
			point=mix(radial*(tide_radius+h),point,extent.z);
		}
		POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(point,1.);
	}else{
		vec3 center=MODEL_MATRIX[3].xyz;
		vec3 normal=normalize(center);
		vec2 p=vec2(atan(normal.x,normal.z),-asin(clamp(normal.y,-1.,1.)))*tide_radius;
		vec2 q=floor(p*2.)*.5+VERTEX.xz;
		vec2 uv=q/vec2(256.,128.)+.5+.5/vec2(512.,256.);
		float h=textureLod(field,uv,0.).r;
		vec2 ll=q/tide_radius;
		vec3 u=vec3(sin(ll.x)*cos(ll.y),-sin(ll.y),cos(ll.x)*cos(ll.y));
		delta=q-p;
		if(kind==0)delta.x*=max(.72,cos(ll.y));
		vec2 dx=vec2(1./512.,0.);
		vec2 dy=vec2(.0,1./256.);
		vec2 rise=vec2(max(.0,textureLod(field,uv+dx,0.).r)-max(.0,textureLod(field,uv-dx,0.).r),
		                max(.0,textureLod(field,uv+dy,0.).r)-max(.0,textureLod(field,uv-dy,0.).r));
		grade=length(rise);
		float step_y=max(h,0.)-(length(center)-tide_radius);
		tilt=kind==0?step_y:abs(step_y);
		// Coincident ground triangles with a small depth bias. The scene
		// still occludes the marks wherever people or buildings stand.
		float blanket=snow*.033*smoothstep(.04,.55,h)*(1.-smoothstep(.2,.82,grade));
		// Match the exact displaced vertices under ship and ford markers.
		float lift=.018+.017*far_k+blanket+swell(u,h);
		POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(u*(tide_radius+max(h,0.)+lift),1.);
	}
}
void fragment(){
	// Geometric radius keeps a foot mark round on the actual bank.
	float r=kind==0?length(vec3(delta,tilt)):length(delta);
	float off=abs(r-extent.x);
	float px=clamp(fwidth(r),.001,.18);
	float halfline=extent.y*(1.+far_k*.31);
	float d=off;
	float mask=1.;
	if(kind==1){
		float count=max(1.,extent.z);
		float phase=atan(delta.y,delta.x)/TAU*count+clock*.18;
		float arc=abs(fract(phase+.5)-.5)*TAU*extent.x/count;
		d=length(vec2(off,arc*.81));
		mask=(1.-smoothstep(.65,1.56,tilt)*.74)*(1.-smoothstep(.43,1.08,grade)*.89);
	}else if(kind==0){
		mask=1.-.83*smoothstep(.57,1.36,grade);
	}
	// A pending cast is three incomplete, tapered strokes. The
	// centre stays clear until the actual hit. These are the same
	// displaced triangles as the bank, lift, snow and water above.
	if(kind==2&&charge_progress>.5){
		float spin=atan(delta.y,delta.x+.00001)*3./TAU;
		float u=fract(spin-.54*(charge_progress-1.));
		float edge0=smoothstep(.014,.33,u)*(1.-smoothstep(.75,.981,u));
		float lead=extent.x*(.78+.22*smoothstep(.0,.93,u));
		d=abs(r-lead);
		halfline*=.61+.56*edge0;
		mask=edge0*(1.-.63*smoothstep(.32,1.23,grade))*(1.-.17*snow);
	}
	float w=max(halfline,.62*px);
	float core=1.-smoothstep(max(.0,w-.56*px),w+.56*px,d);
	float halo=exp2(-2.01*d*d/(w*w*10.));
	float edge=exp2(-2.47*d*d/(w*w*32.));
	float fade=clamp(halfline/w,.41,1.);
	float factor=(core*.82+halo*.21+edge*.064)*fade*mask;
	// Build 45 selection ring. Light laid over a thin dark footing, so it
	// reads on sand, snow and foam as clearly as on grass.
	float under=exp2(-1.35*d*d/(w*w*5.2))*.50;
	float lit=clamp(core*.92+halo*.22+edge*.06,0.,1.);
	float a=max(under,lit);
	vec3 tint=mix(paint.rgb,vec3(1.),.16*core);
	// Straight alpha: nothing at all is written away from the line.
	ALBEDO=tint*1.34*lit/max(a,.001);
	ALPHA=clamp(a*fade*mask*paint.a-.006,.0,.95);
}
