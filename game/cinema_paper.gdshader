shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque, skip_vertex_transform;
#include "res://cinema_rise.gdshaderinc"
varying float heat;
varying float hue;
varying float lit;
varying float facing;
void vertex(){
	float t;
	float glow;
	vec3 at=lantern_at(MODEL_MATRIX,INSTANCE_CUSTOM,glow,t);
	lit=glow;
	float s=INSTANCE_CUSTOM.y*61.;
	float sway=.09*sin(t*1.1+s)+.05*sin(t*1.9+s*1.7);
	float tilt=.08*cos(t*.93+s*2.1);
	mat3 b=mat3(normalize(MODEL_MATRIX[0].xyz),normalize(MODEL_MATRIX[1].xyz),normalize(MODEL_MATRIX[2].xyz));
	float a=s+t*.21;
	vec3 v=VERTEX;
	v.xz=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*v.xz;
	v+=vec3(v.y*sway,0.,v.y*tilt);
	float size0=INSTANCE_CUSTOM.z*smoothstep(-2.3,-.6,t)*step(.001,lit);
	vec3 n=b*NORMAL;
	vec3 world=at+b*v*size0;
	VERTEX=(VIEW_MATRIX*vec4(world,1.)).xyz;
	NORMAL=normalize(mat3(VIEW_MATRIX)*n);
	facing=abs(dot(NORMAL,normalize(-VERTEX)));
	heat=lantern_heat(INSTANCE_CUSTOM,t);
	hue=INSTANCE_CUSTOM.w;
}
void fragment(){
	float y=UV.y;
	float aa=clamp(.65*fwidth(y),.003,.16);
	float meridian=abs(fract(UV.x*8.+.5)-.5);
	float frame=(1.-smoothstep(.013,.013+aa*3.,meridian))*.32;
	float seat=exp2(-7.4*(y-.2)*(y-.2));
	vec3 edge=mix(vec3(.74,.085,.02),vec3(.93,.22,.036),hue);
	vec3 core=mix(vec3(1.7,.34,.028),vec3(2.0,.66,.08),hue);
	vec3 c=mix(edge,core,.2+.8*seat)*(1.-frame);
	c*=.72+.42*facing;
	if(y<.0)c=vec3(.2,.06,.02);
	ALBEDO=c*heat*min(1.,lit);
}
