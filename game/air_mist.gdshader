shader_type fog;
// low_mist. The valley_air volume with a real floor: mist lies in hollows,
// among trees and over cold water, never above a fighter's knee near people.
uniform float radius;
uniform sampler2D field : filter_linear,repeat_enable;
uniform sampler2D crowns : filter_linear,repeat_enable,hint_default_black;
uniform sampler2D currents : filter_linear_mipmap,repeat_enable;
uniform vec3 tint;
uniform vec3 eye;
uniform vec3 air;
uniform vec3 mist;
void fog(){
	vec3 p=WORLD_POSITION;
	float l=length(p);
	vec3 u=p/max(.05,l);
	vec2 m=vec2(atan(u.x,u.z+.00001),-asin(clamp(u.y,-1.,1.)))*radius;
	vec2 uv=(m+.25)/vec2(256.,128.)+.5;
	float h=textureLod(field,uv,0.).x;
	float over=l-radius-max(.0,h);
	// Hollows: the ground round about is higher than here.
	vec2 far=vec2(3.4)/vec2(256.,128.);
	float ring=.25*(max(.0,textureLod(field,uv+vec2(far.x,.0),0.).x)+max(.0,textureLod(field,uv-vec2(far.x,.0),0.).x)
		+max(.0,textureLod(field,uv+vec2(.0,far.y),0.).x)+max(.0,textureLod(field,uv-vec2(.0,far.y),0.).x));
	float hollow=smoothstep(.02,.75,ring-max(.0,h));
	float grove=smoothstep(.02,.22,textureLod(crowns,uv,0.).r+textureLod(crowns,uv+far*.4,0.).r*.6+textureLod(crowns,uv-far*.4,0.).r*.6);
	float water=1.-smoothstep(-.06,.10,h);
	vec2 flow=vec2(.73*p.x+.38*p.z-.36*p.y,.88*p.y-.42*p.z+.11*p.x);
	vec2 drift=vec2(.006,-.0024)*air.x;
	vec4 banks=textureLod(currents,flow*vec2(.032,.061)-drift,.75);
	vec4 curls=textureLod(currents,flow*vec2(.096,.174)+banks.rg*.18-drift*2.35,1.);
	float veil=smoothstep(.34,.66,.49*banks.b+.28*banks.g+.23*curls.a);
	float depth=smoothstep(2.6,13.3,distance(eye,p));
	float edge=smoothstep(.03,7.,-SDF);
	float above=smoothstep(-.43,.10,over);
	// The old high veil at a fraction, plus the new low bank.
	float high=(1.-smoothstep(.06,1.12+veil*2.86,over))*(.11+veil*.89)*.45;
	// Froxels are most of a metre deep: a thinner sheet than this vanishes.
	float bank=(1.-smoothstep(.12,.75+.85*veil+.6*grove+.7*hollow,over))*(.20+.80*veil);
	float where=mist.x*(.22-.17*mist.z+.95*hollow+.62*grove)+mist.y*water;
	DENSITY=edge*above*depth*(high*air.y+bank*where);
	ALBEDO=tint;
	// Moonlight held by the mist, so a hollow reads at night.
	EMISSION=tint*(.012+air.z*.02+mist.z*.072);
}
