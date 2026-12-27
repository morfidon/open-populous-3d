// A house that somebody lives in. Shared by the round cottage (team) and the
// long hall (landscape). home = plot number, harm, fire, lamp light.
instance uniform vec4 home : instance_index(7) = vec4(0.);
uniform bool lived=false;

float home_hash(vec2 p){
	vec3 z=fract(p.xyx*vec3(.1031,.1030,.0973));
	z+=dot(z,z.yzx+33.33);
	return fract((z.x+z.y)*z.z);
}
float home_noise(vec2 q){
	vec2 i=floor(q);vec2 f=fract(q);f=f*f*(3.-2.*f);
	return mix(mix(home_hash(i),home_hash(i+vec2(1.,0.)),f.x),mix(home_hash(i+vec2(0.,1.)),home_hash(i+1.),f.x),f.y);
}
// low, high: foot and crown of the mesh. hole: where the smoke leaves.
// straw: 1 on thatch. pane: 1 on window glass. night: 0 to 1.
void home_weather(inout vec3 c,inout vec3 glow,vec3 at,float low,float high,vec3 hole,float straw,float pane,float night,float clock){
	float plot=home.x;
	float a=home_hash(vec2(plot*37.1,3.));
	float b=home_hash(vec2(plot*91.7,8.));
	float angle=atan(at.x,at.z);
	float coarse=home_noise(vec2(angle*2.4+plot*17.,at.y*6.));
	float fine=home_noise(vec2(angle*11.+plot*5.,at.y*23.));
	// Every wall its own mix of clay, every roof its own age.
	c*=mix(vec3(1.),mix(vec3(.90,.89,.88),vec3(1.10,1.07,1.02),a),1.-straw);
	float grey=dot(c,vec3(.3,.55,.15));
	vec3 aged=mix(c,vec3(grey)*vec3(1.05,1.,.90),.22)*.97;
	c=mix(c,aged,straw*clamp(b*.40+.35*(coarse-.5),.0,1.));
	// Rain channels run down the thatch from the crown.
	float rill=home_noise(vec2(angle*19.+.7*coarse,at.y*1.7+plot*9.));
	c*=1.-.24*straw*smoothstep(.56,.86,rill);
	// Mud thrown up by feet and rain, soot around the smoke hole.
	float span=high-low;
	float mud=1.-smoothstep(.05,.20,(at.y-low)/span-.10*(coarse-.4)-.05*fine);
	c=mix(c,vec3(.115,.078,.046)*(.72+.55*fine),mud*.38*(1.-straw));
	float far=length((at-hole)*vec3(1.,.62,1.))/span;
	float soot=1.-smoothstep(.02,.235,far-.075*(coarse-.5)-.03*(fine-.5));
	c=mix(c,vec3(.034,.029,.027),soot*.50*step(.001,plot));
	// Damage chars from the eaves inward. A living fire lights its edge.
	float harm=home.y;
	if(harm>.02){
		float up=(at.y-low)/span;
		float field=.52*coarse+.30*fine+.18*home_noise(vec2(angle*29.,at.y*47.))+.30*abs(up-.50)*straw;
		float gone=1.-smoothstep(harm*.98-.11,harm*.98+.05,field);
		// The front glows wide and low, like straw that smoulders, and browns
		// the thatch ahead of it.
		float rim=exp2(-220.*pow(field-harm*.98-.006,2.));
		float scorch=1.-smoothstep(harm*.98,harm*.98+.17,field);
		c*=mix(vec3(1.),vec3(.50,.40,.33),scorch);
		vec3 char_c=mix(vec3(.018,.015,.014),vec3(.075,.066,.060),fine*fine);
		c=mix(c,char_c,gone*.95);
		c*=1.-.45*rim*(1.-home.z);
		float breathe=.72+.28*sin(clock*3.1+field*41.);
		glow+=home.z*(rim*vec3(.85,.15,.011)+exp2(-45.*pow(field-harm*.98,2.))*vec3(.34,.055,.005)+gone*smoothstep(.62,.95,fine)*vec3(1.05,.13,.012))*breathe;
	}
	float lamp=pane*night*home.w;
	c=mix(c,vec3(.24,.10,.02),lamp*.8);
	glow+=lamp*vec3(2.35,1.02,.24)*(.88+.12*sin(clock*2.3+plot*60.))*(1.-home.y*.8);
}
