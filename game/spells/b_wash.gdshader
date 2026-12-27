shader_type spatial;
// Before the wave: bare wet sand. Behind it: a running sheet of foam and
// silt, streams back to the sea, then pools and wet land for a minute.
render_mode blend_mix,depth_draw_never,cull_disabled,skip_vertex_transform,shadows_disabled;
global uniform float tide_radius;
uniform sampler2D field:filter_linear,repeat_enable;
uniform sampler2D foam_map:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rock_map:filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec2 start;
uniform vec2 dir;
uniform float breadth;
uniform float shore;
uniform float travel;
uniform float now;
uniform float seed;
uniform float lanes[11];
uniform float gain=1.;
uniform float open_sea=1.;   // foam left on open water
uniform float night=0.;
varying vec2 lay;
varying vec2 chart;
varying float bed;
varying float steep;
vec3 ball(vec2 p){
	vec2 ll=p/tide_radius;
	return vec3(sin(ll.x)*cos(ll.y),-sin(ll.y),cos(ll.x)*cos(ll.y));
}
float altitude(vec2 p){return textureLod(field,p/vec2(256.,128.)+.5+.5/vec2(512.,256.),0.).r;}
float lane(float x){
	float k=clamp(x/breadth*5.+5.,0.,9.999);
	int i=int(floor(k));
	return mix(lanes[i],lanes[i+1],smoothstep(0.,1.,fract(k)));
}
void vertex(){
	lay=vec2(VERTEX.x*(breadth+1.6),mix(-4.,travel+3.4,VERTEX.y));
	chart=start+vec2(-dir.y,dir.x)*lay.x+dir*lay.y;
	bed=altitude(chart);
	float e=.5;
	float gx=max(0.,altitude(chart+vec2(e,0.)))-max(0.,altitude(chart-vec2(e,0.)));
	float gz=max(0.,altitude(chart+vec2(0.,e)))-max(0.,altitude(chart-vec2(0.,e)));
	steep=length(vec2(gx,gz));
	vec3 up=ball(chart);
	vec3 east=normalize(vec3(up.z,0.,-up.x));
	vec3 south=cross(east,up);
	NORMAL=normalize(mat3(VIEW_MATRIX)*normalize(up-east*gx-south*gz));
	float sea=1.-smoothstep(-.1,.05,bed);
	VERTEX=(VIEW_MATRIX*vec4(up*(tide_radius+max(0.,bed)+.07+.10*sea),1.)).xyz;
	VERTEX*=1.-min(.004,.05/max(1.,length(VERTEX)));
}
void fragment(){
	float x=lay.x;float along=lay.y;
	float t=now;
	vec3 f0=texture(foam_map,chart*.055+seed).rgb;
	float rag=(f0.g-.5)*1.8+(f0.b-.5)*1.1;
	float side=1.-smoothstep(breadth-1.5,breadth+1.1,abs(x)+rag*.8);
	float front=(t-.82)*3.65;
	float set=1.7*pow(abs(x)/breadth,2.);
	float reachd=min(front,travel)-set+rag*.55+.9;
	float since=t-.82-max(0.,along)/3.65;
	float passed=smoothstep(-.12,.12,reachd-along)*side*lane(x);
	// Sea draws back first.
	float pull=1.05*smoothstep(.0,.78,t)*(1.-smoothstep(.0,.8,front-along+1.4));
	float bare=smoothstep(-pull-.05,-pull+.06,bed+.10*rag)*(1.-smoothstep(.02,.16,bed))*side*step(.01,pull);
	float lipline=exp2(-pow((bed+.10*rag+pull)/.07,2.))*side*smoothstep(.1,.5,pull);
	vec2 flow=vec2(x*.13,along*.10);
	float run=max(0.,front-along);
	vec2 up=flow+vec2(0.,-min(t,5.)*.16+max(0.,t-5.)*.05);
	vec3 a=texture(foam_map,up*vec2(1.,.8)+f0.rg*.05).rgb;
	vec3 b=texture(foam_map,up*vec2(2.6,1.9)+a.g*.06).rgb;
	float land=smoothstep(-.06,.05,bed);
	// The sheet drains from the top; streams stay longest in the hollows.
	float hollow=texture(rock_map,chart*.07+.4).r*.6+f0.b*.4;
	float hold=mix(5.6,2.5,clamp(bed*.55,0.,1.))+(hollow-.5)*3.2;
	float film=passed*(1.-smoothstep(hold,hold+1.6,since));
	film*=1.-.75*smoothstep(.75,1.7,steep);
	float edge=exp2(-pow((reachd-along-.35)/.42,2.))*passed*(1.-smoothstep(2.,4.4,since));
	float lace=smoothstep(.30,.85,max(a.r,b.r*.9)+.25*b.g);
	float froth=clamp((lace*(.55+.6*b.g)+edge*(.5+.7*b.g))*exp(-max(0.,since-.8)*.30)+.85*exp(-since*.9)*b.g,0.,1.);
	float pool=passed*smoothstep(.60,.70,1.-hollow+.12*(b.g-.5))*(1.-smoothstep(.35,.8,steep))*(1.-smoothstep(30.,80.,since));
	float wet=passed*(1.-smoothstep(25.,75.,since));
	float weed=smoothstep(.80,.92,texture(rock_map,chart*vec2(.21,.29)+seed).b)*exp2(-pow((min(front,travel)+.2-set-along+rag*.7)/.9,2.))*side*smoothstep(3.5,6.,since);
	vec3 mud=vec3(.052,.040,.024);
	vec3 water=mix(vec3(.022,.125,.140),vec3(.090,.130,.110),clamp(.20+bed*.4,0.,1.));
	vec3 white=mix(vec3(.34,.43,.45),vec3(.74,.79,.80),b.g)*mix(vec3(1.),vec3(.40,.56,.34),night);
	float seaside=1.-land;
	vec3 col=mud;
	float al=wet*.62*land;
	float rough=.34;
	col=mix(col,vec3(.028,.052,.060),pool);
	al=max(al,pool*.86*land);
	rough=mix(rough,.04,pool);
	col=mix(col,mix(water,white,froth),film);
	al=mix(al,max(.70,froth),film*land);
	al=max(al,film*froth*seaside*.85*open_sea);
	rough=mix(rough,mix(.06,.8,froth),film);
	col=mix(col,vec3(.045,.058,.016),weed*land);
	al=max(al,weed*.9*land);
	vec3 sand=mix(vec3(.125,.088,.047),vec3(.21,.155,.085),b.b*.6+.4*f0.g);
	col=mix(col,sand,bare*(1.-passed));
	al=max(al,bare*.94*(1.-passed));
	rough=mix(rough,.16,bare*(1.-passed));
	col=mix(col,white,lipline*(1.-passed)*smoothstep(.2,.6,b.g+a.r*.5));
	al=max(al,lipline*(1.-passed)*smoothstep(.2,.6,b.g+a.r*.5));
	// Only the shore that is struck, never the land behind the wave.
	al*=mix(smoothstep(shore-2.6,shore-1.4,along),1.,1.-smoothstep(-.02,.03,bed));
	al*=mix(1.,smoothstep(shore-5.5,shore-3.8,along),bare);
	ALBEDO=col;
	ROUGHNESS=max(rough,.2);
	SPECULAR=.5;
	ALPHA=clamp(al*gain,0.,1.);
	if(ALPHA<.004)discard;
}
