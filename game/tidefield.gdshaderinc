// The same low-frequency wave coefficients drive the globe vertices
// and the keel samples in water_motion.gd. Positions are on the radius,
// so the field crosses the map seam continuously, including at the poles.
uniform float tide_time;
uniform int tide_num;
uniform vec4 tide_origin[3];
uniform vec4 tide_aim[3];
uniform vec4 tide_data[3];

vec4 tide_field(vec3 u,float seabed){
	if(seabed>-.002)return vec4(0.);
	vec3 pos=u*tide_radius;
	float mask=smoothstep(.002,.49,-seabed);
	vec3 k1=vec3(.682,.419,.298);
	vec3 k2=vec3(-.734,.857,.613);
	float a=dot(pos,k1)-tide_time*1.52;
	float b=dot(pos,k2)-tide_time*2.08;
	vec3 k3=vec3(1.184,-1.562,.637);
	float c=dot(pos,k3)-tide_time*2.694;
	float lift=.068*sin(a)+.038*sin(b)+.018*sin(c)+.008*sin(2.*a);
	vec3 gradient=(.068*cos(a)+.016*cos(2.*a))*k1+.038*cos(b)*k2+.018*cos(c)*k3;
	for(int i=0;i<tide_num;i++){
		vec3 rel=pos-tide_origin[i].xyz;
		if(dot(rel,rel)>428.)continue;
		vec3 dir=tide_aim[i].xyz;
		vec3 span=tide_data[i].xyz;
		float x=dot(rel,dir);
		float y=dot(rel,span);
		float radius=tide_origin[i].w;
		float strength=tide_aim[i].w;
		float dist=tide_data[i].w;
		float lobe=x+.031*y*y;
		if(abs(y)>radius+3.5 || lobe>6. || lobe< -17.)continue;
		float side=(1.-smoothstep(radius*.64,radius+3.5,abs(y)));
		float decay=smoothstep(-17.,-6.,lobe)*(1.-smoothstep(-2.,.87,lobe));
		decay*=smoothstep(-4.2,-.55,lobe+dist);
		float crest=.37*exp(-.30*lobe*lobe);
		float trough=.18*exp(-.411*(lobe+2.86)*(lobe+2.86));
		float tail=1.48*lobe+.19*dist;
		float curl=crest-trough+.128*sin(tail)*decay;
		float dv=-.60*lobe*crest+.822*(lobe+2.86)*trough+.18944*cos(tail)*decay;
		lift+=strength*side*curl;
		gradient+=strength*side*dv*(dir+.062*y*span);
	}
	gradient-=dot(u,gradient)*u;
	return vec4(lift,gradient)*mask;
}
float swell(vec3 u,float h){return tide_field(u,h).x;}
vec3 wake_slope(vec3 u,float h){return tide_field(u,h).yzw;}
