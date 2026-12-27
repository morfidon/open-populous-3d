shader_type fog;
// Density is fixed to the globe, so the low banks stay over their own
// coves as the camera turns. All distances are in local game metres.
uniform float radius;
uniform sampler2D field : filter_linear,repeat_enable;
uniform sampler2D currents : filter_linear_mipmap,repeat_enable;
uniform vec3 tint;
uniform vec3 eye;
uniform vec3 air;
void fog(){
	vec3 p=WORLD_POSITION;
	float l=length(p);
	vec3 u=p/max(.05,l);
	vec2 m=vec2(atan(u.x,u.z+.00001),-asin(clamp(u.y,-1.,1.)))*radius;
	float h=textureLod(field,(m+.25)/vec2(256.,128.)+.5,0.).x;
	float over=l-radius-max(.0,h);
	vec2 flow=vec2(.73*p.x+.38*p.z-.36*p.y,.88*p.y-.42*p.z+.11*p.x);
	vec2 drift=vec2(.006,-.0024)*air.x;
	vec4 banks=textureLod(currents,flow*vec2(.032,.061)-drift,.75);
	vec4 curls=textureLod(currents,flow*vec2(.096,.174)+banks.rg*.18-drift*2.35,1.);
	float streak=.49*banks.b+.28*banks.g+.23*curls.a;
	float veil=smoothstep(.32,.68,streak);
	float layer=1.-smoothstep(.06,1.12+veil*2.86,over);
	float mass=smoothstep(-.43,.17,over)*layer*(.11+veil*.89);
	float edge=smoothstep(.03,3.,-SDF);
	float depth=smoothstep(2.6,13.3,distance(eye,p));
	float cove=1.-smoothstep(.07,2.4,h);
	DENSITY=edge*mass*air.y*depth*(.72+.57*cove);
	ALBEDO=tint;
	EMISSION=tint*(.025+air.z*.065);
}
