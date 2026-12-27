shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx,skip_vertex_transform;
// The ground under a drawing (stage_drawing.gd): snow swept aside to damp earth
// and old ash, or a scraped place in the grass, and the furrows of the stick.
// A sheet of its own with real height. Its rim thins out over the land.
global uniform float tide_radius;
global uniform vec4 bounce;
uniform sampler2D field : filter_linear,repeat_enable;
uniform sampler2D currents : repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D map_riverpath : repeat_enable,filter_linear_mipmap_anisotropic;
// x distance to the nearest line, y its place along the drawing, z width factor
uniform sampler2D lines : repeat_disable,filter_linear;
uniform vec4 box;
uniform vec2 centre;
uniform vec2 ax=vec2(1.,0.);
uniform vec2 az=vec2(0.,1.);
uniform vec2 half_size=vec2(1.7,1.1);
uniform float seed=3.;
uniform float width=.058;
uniform float drawn=0.;
uniform float gain=1.;
uniform float hot=1.;
uniform vec4 climate;
// The broom: earth is bare to the right of x where it has not passed yet, of y
// where it has, z how far it is, w which way it goes.
uniform vec4 sweep=vec4(-99.,-99.,0.,1.);
// Who touches the ground: place, radius, how firmly. And their long shadows.
uniform vec4 under[40];
uniform int under_n=0;
uniform vec4 thrown[8];
uniform int thrown_n=0;
varying vec2 l;
varying vec3 side_x;
varying vec3 side_y;
varying float level;
float high(vec2 q){return max(0.,textureLod(field,q/vec2(256.,128.)+.5+.5/vec2(512.,256.),0.).r);}
// x metres inside the cleared place, negative outside, y the same with crumbs. One closed, uneven line:
// strokes of a broom make its lobes, the grain its crumbs.
vec2 inside(vec2 p,vec2 chart){
	vec2 u=p/half_size;
	float r=pow(pow(abs(u.x),2.6)+pow(abs(u.y),2.6),1./2.6);
	float a=atan(u.y,u.x);
	float rho=1.+.060*sin(a*2.+seed)+.075*sin(a*3.+seed*2.3)+.055*sin(a*5.+seed*4.1)+.045*abs(sin(a*6.5+seed))-.03;
	vec4 big=textureLod(currents,chart*.23+.1*seed,1.);
	vec4 fine=textureLod(currents,chart*.71,0.);
	float e=(rho-r)*min(half_size.x,half_size.y)+(big.g-.5)*.10+(big.r-.5)*.08;
	float passed=smoothstep(-.22,.22,(sweep.z-p.y)*sweep.w);
	e=min(e,p.x-mix(sweep.x,sweep.y,passed)+(big.g-.5)*.22+(big.r-.5)*.12);
	return vec2(e,e+(fine.a-.5)*.060+(fine.b-.5)*.050);
}
// Height over the land, e as above.
float lay(vec2 rim,vec2 chart){
	float e=rim.x;
	vec4 clod=textureLod(currents,chart*.83+.37,0.);
	float grain=textureLod(currents,chart*2.1,0.).b;
	float z=climate.z*(1.-step(hot,.5));
	// Pushed-up snow: steep on the swept side, long and lumpy behind.
	float bank=1.-smoothstep(-.060,.022,mix(e,rim.y,.6));
	float heap=exp(-pow((e+.105)/.115,2.))*(.024+.040*smoothstep(.2,.85,clod.r*.65+clod.g*.35)+.005*(grain-.5));
	float snow=mix(.012,.010+heap,bank);
	// Scraped soil: a low crumbly lip.
	float soil=.012+exp(-pow((rim.y-.03)/.05,2.))*(.002+.010*clod.g);
	return mix(soil,snow,z);
}
void vertex(){
	l=VERTEX.xz;
	vec2 q=centre+ax*l.x+az*l.y;
	vec2 u=q/tide_radius;
	vec3 up=vec3(sin(u.x)*cos(u.y),-sin(u.y),cos(u.x)*cos(u.y));
	vec3 east=vec3(cos(u.x),0.,-sin(u.x));
	vec3 south=cross(east,up);
	float h=high(q);
	float du=high(q+vec2(.5,0.))-high(q-vec2(.5,0.));
	float dv=high(q+vec2(0.,.5))-high(q-vec2(0.,.5));
	float slope=length(vec2(du,dv));
	level=climate.z*smoothstep(.04,.55,h)*(1.-smoothstep(.2,.82,slope))*.033;
	vec3 n=normalize(up-east*du-south*dv);
	mat3 v=mat3(VIEW_MATRIX);
	NORMAL=v*n;
	side_x=v*normalize(east*ax.x*cos(u.y)+south*ax.y);
	side_y=v*normalize(east*az.x*cos(u.y)+south*az.y);
	VERTEX=(VIEW_MATRIX*vec4(up*(tide_radius+h+level+lay(inside(l,q),q)),1.)).xyz;
}
vec3 stroke(vec2 p){
	vec2 uv=(p-box.xy)/box.zw;
	if(uv.x<=0.||uv.y<=0.||uv.x>=1.||uv.y>=1.)return vec3(.17,2.,1.);
	return textureLod(lines,uv,0.).xyz;
}
// The furrow alone: a round groove and the crumbs pushed out of it.
float groove(float d,float w,float crumb){
	return -.022*(1.-smoothstep(w*.10,w*.62,d))+(.010+.010*crumb)*exp(-pow((d-w*.82)/(w*.21),2.));
}
vec4 dice(vec2 p){vec4 q=fract(p.xyxy*vec4(.1031,.1030,.0973,.1099));q+=dot(q,q.wzxy+33.33);return fract((q.xxyz+q.yzzw)*q.zywx);}
// Loose bits, one to a cell and never two alike: broken charcoal, ash, grit.
// xy slope, z how much of the point it covers, w its tone. dark = under its edge.
vec4 bits(vec2 p,float n,float share,float px,inout float dark){
	vec2 g=p*n;
	vec2 cell=floor(g);
	vec4 r=dice(cell+n);
	if(r.w>share)return vec4(0.);
	vec2 v=g-cell-.5-(r.xy-.5)*.42;
	float a=r.z*37.;
	v=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*v;
	float size=mix(.09,.27,r.x*r.y+.35*r.z*r.z);
	vec2 u=v*vec2(1.,1.15+r.y*.8);
	// Broken faces, not a disc.
	float d=max(max(abs(u.x)*(.92+.2*r.x),abs(u.y)),max(abs(u.x*.62+u.y*.80)*1.04,abs(u.x*.80-u.y*.55)*(.9+.25*r.y)));
	float soft=max(px*n,.012);
	float on=1.-smoothstep(size-soft,size+soft,d);
	dark*=1.-.55*(1.-on)*(1.-smoothstep(size,size*1.55+soft,d))*(1.-smoothstep(.10,.35,soft));
	float edge=smoothstep(size*.35,size*.95,d);
	vec2 face=normalize(v+1e-4)*edge*.95+(r.xy-.5)*.5;
	face=vec2(cos(a)*face.x+sin(a)*face.y,-sin(a)*face.x+cos(a)*face.y);
	return vec4(-face*on,on*(1.-smoothstep(.22,.55,soft)),fract(r.z*7.+r.x*3.));
}
void fragment(){
	vec2 q=centre+ax*l.x+az*l.y;
	vec2 rim=inside(l,q);
	float e=rim.y;
	const float s=.006;
	float z=climate.z*(1.-step(hot,.5));
	float h0=lay(rim,q);
	float hx=lay(inside(l+vec2(s,0.),q+ax*s),q+ax*s);
	float hy=lay(inside(l+vec2(0.,s),q+az*s),q+az*s);
	vec2 tilt=vec2(hx-h0,hy-h0)/s;
	// --- bare earth
	vec2 turned=vec2(dot(q,vec2(.83,.56)),dot(q,vec2(-.56,.83)));
	vec4 path=texture(map_riverpath,turned*1.02+.21);
	vec4 grit=texture(map_riverpath,turned.yx*2.71+.57);
	vec4 cloud=texture(currents,q*.31+.05);
	vec4 dust=texture(currents,q*1.37);
	float a=atan(l.y/half_size.y,l.x/half_size.x);
	float broom=texture(currents,vec2(a*1.9,length(l/half_size)*.16)).b-.5;
	float tone=clamp(.52*path.b+.34*grit.b+.30*(cloud.b-.5)+.35*broom*smoothstep(.2,.8,length(l/half_size)),0.,1.);
	vec3 earth=mix(vec3(.040,.027,.018),vec3(.165,.113,.073),smoothstep(.12,.78,tone));
	earth=mix(earth,vec3(.155,.128,.104)*(.6+.6*path.b),smoothstep(.45,.85,path.a)*.30);
	vec4 sand=texture(map_riverpath,turned*7.3+.13);
	earth*=.80+.40*sand.b;
	earth=mix(earth,vec3(.125,.105,.088),smoothstep(.55,.9,grit.a)*.30);
	vec2 bump=(path.rg-.5)*.80+(grit.rg-.5)*.85+(sand.rg-.5)*.70;
	// Old ash lies in soft grey fans with bits of black charcoal.
	float ash=hot*smoothstep(.40,.74,.55*cloud.b+.30*dust.a+.25*(1.-length(l/half_size)))*smoothstep(.04,.30,e);
	earth=mix(earth,mix(vec3(.080,.068,.058),vec3(.185,.165,.145),dust.b),ash*.55);
	bump*=1.-.45*ash;
	// Crumbs lie in drifts, thick where the ash is, sparse between.
	float px=length(fwidth(l))*.7;
	float drifted=smoothstep(.30,.72,.6*cloud.a+.4*dust.r);
	float dark=1.;
	for(int i=0;i<3;i++){
		float n=i==0?10.:(i==1?25.:61.);
		float share=(i==0?.15:(i==1?.22:.46))*mix(.25,1.45,drifted)*mix(.45,1.,hot);
		vec4 b=bits(i==1?vec2(l.y,-l.x)*1.03+.7:l+float(i)*.37,n,share,px,dark);
		vec3 coal=mix(vec3(.013,.011,.011),vec3(.050,.045,.043),fract(b.w*5.));
		vec3 grey=mix(vec3(.12,.105,.092),vec3(.235,.215,.195),fract(b.w*9.));
		vec3 stone=mix(vec3(.070,.047,.031),vec3(.175,.128,.088),fract(b.w*11.));
		vec3 tint=b.w<.50*hot?coal:(b.w<.68*hot?grey:stone);
		earth=mix(earth,tint*(.72+.56*grit.b),b.z);
		bump=mix(bump,b.xy*1.25+(sand.rg-.5)*.5,b.z);
	}
	earth*=dark;
	float rough=.95;
	// Melt water darkens the ring along the snow.
	float damp=z*(1.-smoothstep(.02,.26,e+(dust.b-.5)*.10));
	earth*=1.-.52*damp;
	rough=mix(rough,.40,damp*smoothstep(.35,.65,1.-path.b));
	earth*=mix(1.,.55+.45*smoothstep(-.01,.07,e),z);
	// --- the furrow
	float crumb=dust.a;
	vec3 st=stroke(l);
	float w=max(.01,width*st.z);
	float d=st.x+(dust.a-.5)*.010+(grit.b-.5)*.008;
	float on=smoothstep(st.y-.0015,st.y+.0025,drawn)*(1.-smoothstep(.14,.165,st.x));
	float g0=groove(d,w,crumb);
	float dx=stroke(l+vec2(s,0.)).x-st.x;
	float dy=stroke(l+vec2(0.,s)).x-st.x;
	float g1=groove(d+s,w,crumb);
	vec2 way=vec2(dx,dy)/s;
	tilt+=on*(g1-g0)/s*way;
	float deep=on*(1.-smoothstep(w*.22,w*.66,d));
	float ridge=on*exp(-pow((d-w*.84)/(w*.24),2.))*smoothstep(.30,.72,dust.r*.6+dust.b*.4);
	vec3 bed=mix(earth*.34,vec3(.011,.009,.008),hot);
	earth=mix(earth,mix(earth*1.55+.022,mix(vec3(.085,.070,.058),vec3(.185,.165,.145),crumb),hot),ridge*(.35+.5*crumb));
	earth=mix(earth,bed,deep*.94);
	bump*=1.-.6*deep;
	// --- the snow, coloured as in ground_look.gdshaderinc
	vec2 terrain=vec2(dot(q,vec2(.743,.671)),dot(q,vec2(-.671,.743)));
	terrain+=vec2(.63,-.52)*high(q);
	vec4 crust=texture(currents,terrain*vec2(.071,.192));
	vec4 grain=texture(currents,terrain*vec2(.819,.635)+.021*crust.rg);
	vec4 tiny=texture(currents,terrain*vec2(2.17,3.546));
	float wind=(crust.b-.5)*.54+(crust.a-.49)*.29+(grain.b-.5)*.17;
	float drift=smoothstep(.29,.69,.34*crust.r+.4*crust.b+.26*crust.g);
	float edge=smoothstep(.37,.79,grain.a*.48+drift*.52);
	vec3 powder=mix(vec3(.360,.430,.545),vec3(.520,.570,.640),.75+.25*edge);
	vec3 snow=powder*(1.+.20*wind+.10*(grain.a-.5)+.05*(tiny.r-.5));
	snow+=vec3(.55,.52,.46)*smoothstep(.93,.995,tiny.g*.55+grain.b*.45);
	vec2 dimple=(crust.rg-.5)*.34+(grain.rg-.5)*.17+(tiny.rg-.5)*.04;
	// Wet, glassy and a little dirty where it melts into the earth.
	float melt=smoothstep(-.085,.0,e+(tiny.b-.5)*.05);
	snow=mix(snow,snow*vec3(.70,.78,.90)+vec3(.0,.004,.012),melt);
	snow=mix(snow,vec3(.20,.17,.15),melt*.42*smoothstep(.45,.75,dust.b));
	float white=z*smoothstep(.010,-.012,e+(tiny.b-.5)*.030);
	// Crumbs of snow the broom has left.
	float left=z*smoothstep(.60,.80,tiny.b*.50+texture(currents,q*3.1+.3).b*.50+.20*(1.-smoothstep(.0,.20,e))-.02*path.a)*(1.-smoothstep(.10,.30,e))*(1.-deep);
	white=max(white,left*.80);
	// Rain darkens all of it as it does the land.
	ALBEDO=mix(earth,snow,white)*mix(vec3(1.),vec3(.55,.65,.78),climate.w*.74);
	float lit=1.;
	for(int i=0;i<under_n;i++)lit*=1.-.66*under[i].w*(1.-smoothstep(.10,1.,distance(l,under[i].xy)/under[i].z));
	for(int i=0;i<thrown_n;i++){
		vec2 way=thrown[i].zw;
		vec2 v=l-thrown[i].xy;
		float reach=length(way);
		float k=clamp(dot(v,way)/max(1e-4,reach*reach),0.,1.);
		float far=length(v-way*k)/(reach*(.13+.10*k));
		lit*=1.-.46*(1.-.85*k)*(1.-smoothstep(.25,1.,far));
	}
	ALBEDO*=lit;
	ROUGHNESS=mix(rough,mix(.90,.50,melt),white);
	SPECULAR=mix(.10+.32*damp,.108+.2*melt,white);
	vec3 n=normalize(NORMAL);
	vec3 lift=-side_x*tilt.x-side_y*tilt.y;
	lift*=inversesqrt(1.+.35*dot(lift,lift));
	lift-=(side_x*bump.x+side_y*bump.y)*(1.-white)*.85;
	vec3 e0=normalize(side_x*ax.x+side_y*az.x);
	vec3 s0=normalize(side_x*ax.y+side_y*az.y);
	lift+=(e0*dot(dimple,vec2(.743,-.671))+s0*dot(dimple,vec2(.671,.743)))*white;
	NORMAL=normalize(n+lift);
	EMISSION=ALBEDO*vec3(.046,.068,.14)*climate.x+(.004+ALBEDO*.08)*bounce.rgb*(1.-white)*(1.-climate.x);
	EMISSION+=vec3(.016,.012,.007)*white*(1.-.82*climate.x);
	// --- heat: the bed under the coals, and their light on the crumbs beside it
	float beat=.62+.55*smoothstep(.25,.75,textureLod(currents,vec2(st.y*7.,TIME*.021),0.).b)+.10*sin(TIME*2.3+st.y*90.);
	float live=on*hot*gain*beat;
	EMISSION+=vec3(1.,.17,.018)*live*.80*exp(-d*d/(w*w*.075))*smoothstep(.35,.80,dust.a*.5+grit.b*.5);
	EMISSION+=(ALBEDO+.015)*vec3(1.,.36,.085)*live*1.25*exp(-d/.034)*(1.-smoothstep(.07,.12,d))*(1.-deep*.6);
	// Soil thins out between the tufts, pushed-up snow runs out into the drift.
	ALPHA=mix(smoothstep(-.055,.050,e+(dust.b-.5)*.10+(tiny.b-.5)*.09),smoothstep(-.40,-.20,rim.x+(crust.b-.5)*.12),z);
}
