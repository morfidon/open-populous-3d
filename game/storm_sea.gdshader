shader_type spatial;
// A sea in a storm, for story scenes: rows of steep waves with torn crests, laid
// over the calm water of the board. storm_sea.gd knows the same waves, so a boat
// rides exactly what one sees. VERTEX.xy is where a point lies on the flat sea,
// in metres round the middle o of the patch.
render_mode diffuse_burley,specular_schlick_ggx,cull_disabled,shadows_disabled;
uniform vec3 o;
uniform vec3 e1;
uniform vec3 e2;
uniform float radius=28.;
uniform float reach=34.;
uniform float clock=0.;
uniform float power=1.;
uniform vec2 wind=vec2(1.,0.);
uniform vec4 wall=vec4(-99.,0.,0.,9.);   // place along the wind, to the side, height, half width
uniform vec4 row[4];                     // direction x y, length, height
uniform sampler2D field:filter_linear,repeat_enable;
uniform sampler2D currents:filter_linear_mipmap,repeat_enable;
uniform vec3 sky_low=vec3(.1);
uniform vec3 sky_top=vec3(.05);
uniform vec3 deep=vec3(.004,.030,.058);
uniform vec3 thin=vec3(.012,.200,.225);
uniform vec4 lamp=vec4(0.);              // a warm lamp over the water, w = how strong
uniform vec3 flash_from=vec3(0.,1.,0.);
uniform float flash=0.;
varying vec2 q;
varying float crest;
varying float lie;
varying vec3 at;

vec3 globe(vec2 f,float up){
	float r=length(f);
	vec2 d=f/max(r,.0001);
	float a=r/radius;
	return (o*cos(a)+(e1*d.x+e2*d.y)*sin(a))*(radius+up);
}
float bed(vec3 u){
	vec2 ll=vec2(atan(u.x,u.z),-asin(clamp(u.y,-1.,1.)))*radius;
	return -textureLod(field,ll/vec2(256.,128.)+.5+.5/vec2(512.,256.),0.).r;
}
// Height, and in yz how far the water leans.
float shoulder(vec2 f){
	float x=dot(f,wind)-wall.x;
	float y=(dot(f,vec2(-wind.y,wind.x))-wall.y)/wall.w;
	x+=1.6*y*y;
	return exp(-pow(x/(x>0.?2.1:3.8),2.))*(1.-smoothstep(.45,1.,abs(y)));
}
vec3 wave(vec2 f,float calm){
	float up=0.;
	vec2 lean=vec2(0.);
	float group0=.80+.20*sin(dot(f,vec2(.21,.13))-clock*.23)*sin(dot(f,vec2(-.11,.24))+clock*.17+1.3);
	for(int i=0;i<4;i++){
		float k=6.2832/row[i].z;
		float s=k*dot(f,row[i].xy)-sqrt(22./row[i].z)*clock+float(i)*1.7;
		float h=.5+.5*sin(s);
		up+=row[i].w*2.*h*sqrt(h)*h;
		lean+=row[i].xy*row[i].w*.62*cos(s);
	}
	float hump=power*group0*calm;
	up*=hump;lean*=hump;
	float body=shoulder(f)*calm;
	float y=dot(f,vec2(-wind.y,wind.x))-wall.y;
	up=up*(1.-.45*body)+wall.z*body*(.95+.05*sin(y*.9+clock*1.3));
	lean+=wind*wall.z*.30*body*body;
	return vec3(up,lean);
}
vec3 place(vec2 f,float calm,float low){
	vec3 v=wave(f,calm);
	return globe(f+v.yz,v.x+low);
}
void vertex(){
	q=VERTEX.xy;
	vec3 u=globe(q,-radius+1.);
	lie=bed(u);
	float wide=lie;
	for(int i=0;i<6;i++){
		float a=float(i)*1.0472;
		wide+=bed(globe(q+2.4*vec2(cos(a),sin(a)),-radius+1.));
	}
	float edge=1.-smoothstep(.82,1.,length(q)/reach);
	float calm=smoothstep(.25,1.75,wide/7.)*smoothstep(.1,1.2,lie)*edge;
	float low=mix(-.35,.17,smoothstep(.10,.46,lie)*smoothstep(0.,.35,edge));
	vec3 v=wave(q,calm);
	// The great wave is dark up to its shoulders and white only on top.
	crest=v.x-.70*wall.z*shoulder(q)*calm;
	vec3 a=place(q,calm,low);
	vec3 b=place(q+vec2(.12,0.),calm,low);
	vec3 c=place(q+vec2(0.,.12),calm,low);
	at=a;
	NORMAL=normalize(cross(c-a,b-a));
	if(dot(NORMAL,u)<0.)NORMAL=-NORMAL;
	VERTEX=a;
}
float hash(vec2 p){vec3 z=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));z+=dot(z,z.yzx+33.33);return fract((z.x+z.y)*z.z);}
void fragment(){
	vec2 along=vec2(dot(q,wind),dot(q,vec2(-wind.y,wind.x)));
	float t=clock;
	float far=length(VERTEX);
	float close0=1.-smoothstep(9.,26.,far);
	vec4 a=texture(currents,along*vec2(.061,.047)+vec2(-.028,.006)*t);
	vec4 b=texture(currents,along.yx*vec2(.21,.16)+vec2(.012,-.055)*t+.05*a.rg);
	vec4 c=texture(currents,along*vec2(.52,.67)+vec2(-.10,.03)*t+.06*b.rg);
	vec4 comb=texture(currents,along*vec2(.035,.36)+vec2(-.045,.0)*t+.03*a.ba);
	vec3 up=normalize(at);
	vec3 n=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
	vec3 east=normalize(cross(vec3(0.,1.,0.),up));
	vec3 south=cross(east,up);
	vec2 rough=.30*(b.rg-.5)+.34*(c.gb-.5)*close0;
	n=normalize(n+(east*rough.x+south*rough.y)*mix(.30,.60,close0));
	vec3 sight=normalize(CAMERA_POSITION_WORLD-at);
	float facing=clamp(dot(n,sight),0.,1.);
	float face=clamp(1.-dot(n,up),0.,1.);
	// Torn water: thick on the crest, lace down its back, streaks along the wind.
	vec4 fine=texture(currents,along*vec2(1.25,1.9)+vec2(-.16,.05)*t+.05*c.rg);
	float lace=.34*c.r+.26*b.b+.14*a.r+.26*fine.g;
	float top=smoothstep(.62,1.60,crest+.8*(b.r-.5)+.5*(a.g-.5));
	float foam=smoothstep(.74-.44*top,1.02-.42*top,lace+.14*top)*smoothstep(.02,.4,top);
	float back=smoothstep(.2,1.2,crest+.4*(a.b-.5));
	foam=max(foam,smoothstep(.54,.68,comb.b*.45+lace*.55)*(.10+.36*back));
	// Surf where the sea meets the sand.
	float surf=1.-smoothstep(.25,1.05,lie+.45*(b.g-.5));
	foam=max(foam,surf*smoothstep(.36,.66,lace+.22*sin(lie*9.-t*2.1))*.85);
	// Rain that strikes the water, near by only.
	vec2 cell=q*3.6;
	vec2 id=floor(cell);
	float beat=fract(t*1.35+hash(id));
	float ring=abs(length(fract(cell)-.5-.3*(vec2(hash(id+floor(t*1.35+hash(id))),hash(id.yx+floor(t*1.35+hash(id))))-.5))-.34*beat);
	foam=max(foam,(1.-smoothstep(.0,.06,ring))*(1.-beat)*.30*close0*close0*power);
	float glass=smoothstep(.15,1.6,crest+.25*wall.z*shoulder(q));
	vec3 body=mix(deep,thin,glass*(.45+.55*(1.-facing))*(.75+.5*a.b));
	// A lightning behind a wave shines through the thin of it.
	float through=pow(clamp(dot(-sight,flash_from)*.5+.5,0.,1.),2.);
	float fresnel=.025+.52*pow(1.-facing,4.5);
	vec3 ray=reflect(-sight,n);
	vec3 above=mix(sky_low,sky_top,smoothstep(.0,.7,clamp(dot(ray,up),0.,1.)));
	vec3 froth=mix(vec3(.55,.68,.70),vec3(.92,.96,.97),smoothstep(.3,.7,c.r));
	ALBEDO=mix(body,froth,foam);
	EMISSION=above*vec3(.62,.92,1.)*fresnel*(1.-foam*.9)+body*.42*(1.-foam)+froth*foam*vec3(.15,.21,.25);
	EMISSION+=flash*(thin*.85*glass*(.25+through)+vec3(.62,.74,.95)*(fresnel*.40*(1.-foam)+foam*.16));
	// The lamp in the boat lies on the water as a torn warm road.
	vec3 to=lamp.xyz-at;
	float d=length(to);
	vec3 half0=normalize(sight+to/max(d,.01));
	float gleam=pow(max(0.,dot(n,half0)),26.)*1.5+.22*max(0.,dot(n,to/max(d,.01)));
	EMISSION+=vec3(1.,.50,.15)*lamp.w*gleam/(1.+d*d*.16)*(1.-.4*foam);
	ROUGHNESS=mix(.20,.85,foam);
	SPECULAR=mix(.5,.15,foam);
	NORMAL=normalize((VIEW_MATRIX*vec4(n,0.)).xyz);
}
