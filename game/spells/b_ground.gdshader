shader_type spatial;
// What a rite does to the soil. A disc that follows the height field.
render_mode blend_mix,depth_draw_never,cull_disabled,skip_vertex_transform,shadows_disabled;
global uniform float tide_radius;
uniform sampler2D field:filter_linear,repeat_enable;
uniform sampler2D foam_map:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rock_map:filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec2 anchor;
uniform vec2 axis=vec2(1.,0.);
uniform float reach=5.;
uniform float now;
uniform float gain=1.;
uniform float left=99.;
uniform int kind=0;
uniform float mood=0.;
uniform vec3 storm_at=vec3(0.,0.,1.);
uniform float night=0.;
varying vec2 chart;
varying float height;
varying float shade;
vec3 ball(vec2 p){
	vec2 ll=p/tide_radius;
	return vec3(sin(ll.x)*cos(ll.y),-sin(ll.y),cos(ll.x)*cos(ll.y));
}
float altitude(vec2 p){return textureLod(field,p/vec2(256.,128.)+.5+.5/vec2(512.,256.),0.).r;}
void vertex(){
	chart=anchor+VERTEX.xz*reach;
	height=altitude(chart);
	vec3 up=ball(chart);
	float lift=.055+.02*length(VERTEX.xz);
	vec3 world=up*(tide_radius+max(0.,height)+lift);
	float e=.5;
	float gx=max(0.,altitude(chart+vec2(e,0.)))-max(0.,altitude(chart-vec2(e,0.)));
	float gz=max(0.,altitude(chart+vec2(0.,e)))-max(0.,altitude(chart-vec2(0.,e)));
	vec3 east=normalize(vec3(up.z,0.,-up.x));
	vec3 south=cross(east,up);
	NORMAL=normalize(mat3(VIEW_MATRIX)*normalize(up-east*gx-south*gz));
	VERTEX=(VIEW_MATRIX*vec4(world,1.)).xyz;
	VERTEX*=1.-min(.004,.05/max(1.,length(VERTEX)));
}
void fragment(){
	vec2 p=chart-anchor;
	float r=length(p)/reach;
	float d=length(p);
	vec3 f1=texture(foam_map,chart*.19).rgb;
	vec3 f2=texture(foam_map,chart*.071+.3).rgb;
	vec3 k1=texture(rock_map,chart*.12).rgb;
	vec3 k2=texture(rock_map,chart*.31+.17).rgb;
	float rag=(k1.r-.5)*.8+(f2.g-.5)*.5;
	float dry=smoothstep(-.02,.06,height);
	float t=now;
	float a=0.;
	vec3 c=vec3(.1);
	float rough=.95;
	vec3 glow=vec3(0.);
	if(kind==0){
		// Tempest: cloud shadow, wet ground, rings of falling rain.
		float body=1.-smoothstep(.45,1.,r+rag*.22);
		float wet=smoothstep(.4,2.2,t);
		float pool=smoothstep(.56,.70,f2.g*.6+k1.b*.4)*wet;
		vec2 g=chart*3.1;
		vec2 id=floor(g);
		vec2 rnd=fract(sin(vec2(dot(id,vec2(127.1,311.7)),dot(id,vec2(269.5,183.3))))*43758.5);
		float tm=fract(t*1.7+rnd.x);
		float ring=abs(length(fract(g)-.3-.4*rnd)-tm*.42);
		float splash=(1.-smoothstep(.02,.06,ring))*(1.-tm)*step(.35,rnd.y);
		c=mix(vec3(.012,.018,.012),vec3(.012,.018,.022),pool);
		c+=vec3(.10,.12,.14)*splash*.5*mood;
		a=body*wet*(.46+.10*pool+.35*splash*mood);
		rough=mix(.75,.50,pool);
		// The storm itself: its shade, and the edge where its rain beats the ground.
		float sd=length((chart-storm_at.xy)*vec2(max(.44,cos(chart.y/tide_radius)),1.))/storm_at.z;
		float under=(1.-smoothstep(.70,1.04,sd+rag*.06))*mood;
		float beat0=exp2(-pow((sd-.97+rag*.05)/.045,2.))*mood*smoothstep(.22,.60,f1.g*.6+k2.b*.5);
		a=max(a,under*.50);
		c=mix(c,vec3(.34,.40,.46),beat0);
		a=max(a,beat0*.34);
		glow=vec3(.12,.16,.27)*beat0*mix(.35,1.,night);
	}else if(kind==1){
		// Veil: dew and a silver sheen.
		float body=1.-smoothstep(.55,1.,r+rag*.3);
		float bead=smoothstep(.72,.95,k2.b)*(.4+.6*f1.g);
		c=mix(vec3(.17,.24,.22),vec3(.72,.82,.86),bead);
		a=body*(.16+.26*bead);
		rough=.62;
	}else if(kind==2){
		// Terrace: soil pressed flat, a cut rim with layers.
		float grow=smoothstep(0.,1.,t/.9);
		float edge=grow*.86;
		float inside=1.-smoothstep(edge-.05,edge+.03,r+rag*.10);
		float rim=1.-smoothstep(.0,.060,abs(r-edge+rag*.10));
		float lee=1.-smoothstep(.0,.16,edge-r-rag*.10);
		float layer=.5+.5*sin(d*17.+rag*7.);
		vec3 soil=mix(vec3(.052,.040,.018),vec3(.128,.098,.048),clamp(k2.b*.45+k1.r*.35+k2.r*.3-.1,0.,1.));
		// Raked furrows, small stones, and shade under the cut.
		float comb=.5+.5*sin(d*9.5+rag*3.);
		soil*=(.86+.20*comb)*(1.-.25*smoothstep(.45,.75,k1.g));
		soil=mix(soil,vec3(.12,.105,.085),smoothstep(.80,.92,k2.b+.12*f1.g)*.7);
		soil*=1.-.42*lee;
		c=mix(soil,mix(vec3(.016,.009,.005),vec3(.15,.098,.052),layer),rim*.9);
		a=max(inside*mix(.10,.66,smoothstep(.30,.66,k1.r*.6+k2.r*.4+.22*lee)),rim*.80*grow);
		a*=smoothstep(0.,.06,t);
		// The plan itself: one line of warm light that the cut follows.
		float plan=exp2(-pow((r-edge+rag*.02)/.009,2.))*smoothstep(.05,.2,t)*(1.-smoothstep(1.0,2.1,t));
		glow=vec3(1.5,.92,.30)*plan;
		a=max(a,plan*.9);
	}else if(kind==3){
		// Purify: a clear ring runs out and colour comes back behind it.
		float front=1.08*(1.-exp(-t*1.9));
		float wave=r+rag*.05;
		float band=exp2(-pow((wave-front)/.024,2.))*(1.-smoothstep(.5,1.5,t))*(1.-smoothstep(.80,.95,r))*smoothstep(.25,.6,f1.r*.6+f1.g*.5);
		float back=smoothstep(front,front-.12,wave)*(1.-smoothstep(.82,1.,r+rag*.2));
		float spot=fract(sin(dot(floor(chart*1.7),vec2(41.3,289.1)))*45758.5);
		vec2 cell=fract(chart*1.7)-vec2(.3+.4*fract(spot*13.),.3+.4*fract(spot*29.));
		float petal=length(cell)*(1.+.16*cos(5.*atan(cell.y,cell.x)+spot*9.))*(1.1+.9*fract(spot*51.));
		float bloom=smoothstep(.6,2.2,t-r*1.6)*step(.60-.25*smoothstep(.45,.65,k1.r),spot);
		float flower=(1.-smoothstep(.115*bloom,.15*bloom+.001,petal))*back*bloom;
		c=mix(vec3(.020,.115,.012),vec3(.070,.250,.028),f1.b*.6+k2.b*.4);
		a=back*(.26+.26*f2.g);
		rough=.8;
		c=mix(c,mix(vec3(.62,.62,.56),mix(vec3(.60,.50,.10),vec3(.40,.24,.52),step(.5,fract(spot*83.))),step(.72,fract(spot*37.))),flower);
		c=mix(c,vec3(.95,.66,.10),(1.-smoothstep(.03,.05,length(cell)))*step(.01,flower));
		a=max(a,flower);
		c=mix(c,mix(vec3(.10,.42,.44),vec3(.55,.85,.85),smoothstep(.35,.8,f1.r+f1.g*.4)),band);
		a=max(a,band*.50);
		rough=mix(rough,.4,band);
		// Clear water carries its own light, and the blessed ground keeps an edge.
		float bless=exp2(-pow((r-.893+rag*.02)/.016,2.))*smoothstep(.9,1.6,t)*(1.-smoothstep(6.4,8.2,t));
		glow=vec3(.16,.62,.55)*band*.9+vec3(.30,.85,.48)*bless*(.55+.6*f1.g)+vec3(.05,.20,.07)*back*exp(-t*.7);
		glow+=mix(vec3(.5,.48,.4),vec3(.55,.35,.6),step(.72,fract(spot*37.)))*flower*.22;
		a=max(a,bless*.7);
	}else if(kind==4){
		// Caldera: cracks open in warning, then an ash field.
		float warn=smoothstep(.0,1.5,t)*(1.-smoothstep(1.7,2.6,t));
		float open=smoothstep(.97-.37*warn,1.02,k1.g+.35*k2.g*k1.g)*(1.-smoothstep(.10+.22*warn,.24+.34*warn,r+rag*.2));
		float ash=smoothstep(1.9,5.,t)*(1.-smoothstep(.35,1.,r+rag*.42));
		c=mix(vec3(.05,.045,.042),vec3(.17,.155,.145),k2.b*.7+.3*f1.g);
		a=ash*.9;
		vec3 fire=mix(vec3(1.1,.06,.003),vec3(3.2,.62,.045),open*open);
		glow=fire*open*warn;
		c=mix(c,vec3(.02,.012,.01),open*warn);
		a=max(a,smoothstep(.1,.6,open)*warn);
		float ember=smoothstep(.86,.98,k2.b)*exp(-max(0.,t-3.)*.12)*ash;
		glow+=vec3(2.2,.36,.02)*ember*.8;
	}else if(kind==5){
		// Rally: a pressed ring runs out from the banner, warm underfoot.
		float front=1.02*(1.-exp(-t*2.6));
		float ring=exp2(-pow((r-front+rag*.14)/.08,2.))*(1.-smoothstep(.3,1.2,t))*(1.-smoothstep(.78,.97,r));
		float body=(1.-smoothstep(front-.1,front,r+rag*.06))*(1.-smoothstep(.75,.98,r+rag*.2));
		c=mix(vec3(.052,.034,.016),vec3(.115,.078,.038),k2.b);
		a=body*(.16+.40*smoothstep(.45,.75,k1.b+.3*f1.b-.1))+ring*.42;
		c=mix(c,vec3(.17,.12,.062),ring);
		glow=vec3(1.,.55,.13)*body*.22*exp(-t*.9)*(1.-r);
	}else if(kind==6){
		// Trance: the grass lies down along a slow spiral.
		float arm=atan(p.y,p.x);
		float curl=.5+.5*sin(arm*3.-log(max(.05,r))*6.5-min(t,3.)*1.5);
		float grow=1.-smoothstep(t*.9-.2,t*.9,r);
		float body=(1.-smoothstep(.7,1.,r+rag*.2))*grow;
		float blade=smoothstep(.35,.8,curl+(k2.b-.5)*.5);
		c=mix(vec3(.026,.022,.052),vec3(.085,.155,.036),blade);
		// The arms are dyed, not only lit, so they stay violet in full sun.
		float arms=pow(curl,4.);
		c=mix(c,vec3(.070,.016,.20),arms*.9);
		a=body*(.20+.34*abs(blade-.45)*2.);
		glow=vec3(.20,.085,.62)*pow(curl,8.)*body*1.15*(.22+.78*(1.-smoothstep(1.4,4.6,t)))*(.4+.6*f1.r);
		a=max(a,arms*body*.62*(.45+.55*f1.r));
	}else if(kind==7){
		// Echo: a pool of shadow under the lure, with slow rings of pale light.
		float body=1.-smoothstep(.25,1.,r+rag*.12);
		float wave=fract(t*.476-.26);
		float ring=exp2(-pow((r-.12-wave*.80)/.045,2.))*(1.-wave)*smoothstep(.5,.9,t);
		c=vec3(.016,.015,.026);
		a=body*.52*exp(-max(0.,t-1.)*.12)+ring*.25;
		// The ring of the lure itself stays for as long as the lure does.
		float hold0=exp2(-pow((r-.58*smoothstep(.0,.45,t)+rag*.015)/.024,2.))*smoothstep(.0,.2,t);
		float haze0=exp2(-pow((r-.58)/.13,2.))*smoothstep(.2,.6,t);
		glow=vec3(1.,.72,.32)*(ring*1.2*(.45+.75*f1.g)+hold0*(1.25+.25*sin(t*3.))+haze0*.16);
		a=max(a,hold0*.85);
	}else{
		// Homeward: a ring of lamp light with the marks of many feet.
		float body=1.-smoothstep(.3,1.,r+rag*.2);
		vec2 g=chart*2.2+vec2(.5*floor(mod(chart.y*2.2,2.)),0.);
		float who=fract(sin(dot(floor(g),vec2(91.7,47.3)))*9758.5);
		vec2 q=fract(g)-.5;
		q=mat2(vec2(cos(who*2.-1.),sin(who*2.-1.)),vec2(-sin(who*2.-1.),cos(who*2.-1.)))*q;
		float foot=1.-smoothstep(.5,1.,length(q*vec2(6.,2.7)));
		foot*=step(.35,who)*body;
		c=vec3(.10,.065,.03);
		a=foot*.8;
		glow=vec3(2.3,1.05,.26)*foot*exp(-t*.42)*.85+vec3(.9,.42,.10)*body*(1.-r)*.32*exp(-t*1.1);
		a=max(a,.25*body*(1.-r)*exp(-t*1.1));
	}
	// Bare soil under blue moonlight turns violet black; keep it brown and readable.
	if(kind==2||kind==4||kind==5)c*=mix(vec3(1.),vec3(2.3,2.1,1.05),night);
	ALBEDO=c;
	EMISSION=glow;
	ROUGHNESS=rough;
	SPECULAR=kind==0?.12:(kind==2?.2:.5);
	ALPHA=clamp(a*gain*dry,0.,1.);
}
