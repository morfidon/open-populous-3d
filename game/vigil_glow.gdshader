shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, blend_add, shadows_disabled, fog_disabled;
// Light wakes inside a stone. It climbs from the foot with the work done,
// running first along the cracks and edges that the carver left.
// It is added to the lit stone, so nearly all of it is the stone's own paint
// seen by a warmer light: colours and carving stay, day and night.
uniform sampler2D map:source_color,filter_linear_mipmap_anisotropic;
uniform float top=1.;
// How loud the cracks are. A carved face wants less of them than a bare stone.
uniform float cracks=1.;
// Eyes in model space: x, y, z and radius. See vigil_faces.gd.
uniform int eye_count=0;
uniform vec4 eyes[8];
varying vec3 raw;
varying vec3 front;
// Kept by climate.gd: x night, z snow, w rain.
uniform vec4 climate;
// The light of a low fire in front of the stone, by day and by night. The sun
// stands behind every face that looks at the opening view.
uniform vec2 fill=vec2(0.);
// Moonlight round the outline.
uniform float moon=0.;
// A lamp in model space and how far it reaches, for a stone with a room in it.
uniform vec4 door=vec4(0.);
instance uniform vec4 heart : instance_index(6) =vec4(1.,.66,.25,0.);
// x share filled, y people kneeling, z clock, w flare at the answer
instance uniform vec4 pulse : instance_index(7) =vec4(0.);
varying vec3 at;
float hash(vec3 p){p=fract(p*.3183+.1);p*=17.;return fract(p.x*p.y*p.z*(p.x+p.y+p.z));}
float noise(vec3 x){
	vec3 i=floor(x);vec3 f=fract(x);f=f*f*(3.-2.*f);
	return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),
		mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+vec3(1,1,1)),f.x),f.y),f.z);
}
void vertex(){
	at=VERTEX/max(top,.01);
	raw=VERTEX;
	front=NORMAL;
	VERTEX+=NORMAL*.004;
}
void fragment(){
	vec3 skin=texture(map,UV).rgb;
	float climb=pulse.x*1.18-.06;
	float n=noise(at*7.)*.6+noise(at*15.+3.)*.4;
	float vein=cracks*pow(1.-abs(noise(at*5.5+vec3(0.,-pulse.z*.05,0.))*2.-1.),9.);
	float edge=at.y+(n-.5)*.16;
	float awake=smoothstep(.0,.02,pulse.x);
	float under=(1.-smoothstep(climb-.16,climb+.03,edge))*awake;
	float rim=exp2(-1100.*pow(edge-climb,2.))*step(.004,pulse.x);
	float beat=.72+.28*sin(pulse.z*2.4-at.y*5.);
	float fres=pow(1.-clamp(dot(normalize(NORMAL),normalize(VIEW)),0.,1.),2.6);
	// How much more of its own paint the stone shows, and how much bare light.
	float warm=under*(.34+.5*vein)*beat+rim*.5+pulse.w*(.55+vein);
	float bare=under*vein*.07*beat+vein*.05*pulse.y+rim*.05+fres*((.015+.05*pulse.y)*beat+.16*pulse.w);
	for(int i=0;i<eye_count;i++){
		float d=length((raw-eyes[i].xyz)/eyes[i].w);
		if(d>4.)continue;
		float open=smoothstep(eyes[i].y/top-.1,eyes[i].y/top+.02,climb);
		float iris=exp(-d*d*d*1.4);
		// A painted iris burns in its own colour, a hollow socket glows a little.
		warm+=iris*(.35+.45*pulse.y+1.5*open*beat+.8*pulse.w);
		bare+=iris*(.03+.05*pulse.y+.17*open*beat+.2*pulse.w)+(exp(-d*1.3)-.0055)*(.015*pulse.y+.05*open+.08*pulse.w);
	}
	vec3 light=heart.rgb*(skin*warm*1.5+bare);
	float night=climate.x;
	// Eyes never sleep. They wait in the dark, and wake with the work.
	for(int i=0;i<eye_count;i++){
		float d=length((raw-eyes[i].xyz)/eyes[i].w);
		if(d>3.)continue;
		light+=heart.rgb*(exp(-d*d*d*1.6)*mix(.10,1.15,night)+(exp(-d*1.6)-.0082)*.13*night)*(.86+.14*sin(pulse.z*1.3));
	}
	float face=clamp(dot(normalize(front),vec3(0.,.12,.993))*1.15-.05,0.,1.);
	light+=skin*vec3(1.,.70,.40)*face*mix(fill.x,fill.y,night)*smoothstep(.10,.50,at.y);
	light+=vec3(.30,.44,.92)*fres*moon*night;
	if(door.w>0.){
		// The walls of the room, seen through the doorway: what faces its middle.
		float d=length((raw-door.xyz)*vec3(1.,1.5,1.))/door.w;
		float inside=smoothstep(.0,.35,-dot(normalize(front.xz+vec2(.0001)),normalize(raw.xz+vec2(.0001))))*length(front.xz)*step(d,1.3);
		// And the floor, which is most of what the opening view sees of it.
		inside=max(inside,smoothstep(.4,.7,front.y)*(1.-smoothstep(.95,1.15,length(raw.xz)))*step(raw.y,.6));
		light+=vec3(1.,.34,.055)*inside*exp(-d*d*1.5)*mix(1.25,1.45,night)*(.93+.07*sin(pulse.z*3.1)*sin(pulse.z*1.7));
	}
	ALBEDO=light*heart.a;
}
