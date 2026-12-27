shader_type canvas_item;
render_mode unshaded;
uniform sampler2D art: source_color, filter_linear, repeat_disable;
uniform int tab = 0;
uniform vec4 current = vec4(1.);
uniform vec4 sliders = vec4(0.5);
uniform vec4 switches = vec4(1.);
uniform vec4 glow = vec4(-20.);
uniform float bright = 0.;
uniform int hover = -1;
const vec2 dims=vec2(1671.,941.);
vec3 sample_at( vec2 q) {return texture(art,q/dims).rgb;}
float fold(float x) {return 1.-abs(2.*fract(.5*x)-1.);}
vec3 granite( vec2 p) {
	// Unmarked areas of the inset provide the stone under dynamic labels.
	return mix(sample_at(vec2(1151.+67.*fold(p.x/76.),557.+39.*fold(p.y/47.))),
		sample_at(vec2(1055.+149.*fold(p.x/140.),553.+50.*fold(p.y/55.))),.43);
}
vec3 glass( vec2 p, bool enabled) {
	vec2 q=vec2(1406.,576.)+p;
	if(!enabled && abs(p.x)<18.0 && abs(p.y)<15.7) return vec3(.107,.086,.084);
	return sample_at(q);
}
vec3 slot(vec2 p, bool keep) {
	if (!keep && p.x>1282. && p.x<1531.) p.x=1285.+35.*fold((p.x-1285.)/37.);
	return sample_at(p);
}
vec3 slider(vec2 p,float f) {
	float x=p.x;
	float y=p.y;
	float center=1245.+f*313.;
	if(abs(x-center)<=19. && abs(y)<=21.) {
		vec2 local=vec2(x-center,y);
		if(abs(local.x)*1.046+abs(local.y)<20.25) return sample_at(vec2(1397.,646.5)+local);
	}
	if(abs(y)<11. && x>1235. && x<1570.) {
		float offset=(x<center ? 1261.+90.*fold(x/107.) : 1518.+32.*fold(x/41.));
		if(x<1246. || x>1558.)offset=x;
		return sample_at(vec2(offset,646.5+y));
	}
	return granite(p);
}
vec3 page_tab( vec2 p, vec3 base, int index, float left, float span) {
	if(index!=0 && index!=tab)return base;
	if(tab==0)return base;
	float u=(p.x-left)/span;
	float dist=min(u,1.-u);
	float at=(index==tab ? 919. : 1152.);
	float w=(index==tab ? 230. : 216.);
	float sx=at+u*w;
	if (dist>.099 && p.y>247. && p.y<294.) sx=at+21.+14.*fold(17.*u);
	else if(dist>.108 && p.y>=294. && p.y<297.)sx=at+39.;
	float lit=smoothstep(.19,.62,base.r)*smoothstep(.035,.22,base.r-base.b);
	if (dist<.112 || p.y<248. || p.y>294.)lit=0.;
	vec3 backdrop=sample_at(vec2(sx,p.y));
	if(dist>.103 && p.y>249. && p.y<294.) {
		vec3 shifted=sample_at(p-vec2(1.,3.));
		vec3 fringe=sample_at(p-vec2(-1.,1.));
		float v=max(smoothstep(.25,.55,shifted.r)*smoothstep(.058,.21,shifted.r-shifted.b),.76*smoothstep(.27,.53,fringe.r)*smoothstep(.06,.19,fringe.r-fringe.b));
		backdrop=backdrop*(1.-.84*v);
	}
	return mix(backdrop,base,lit);
}
void fragment() {
	vec2 p=UV*dims;
	vec3 c=texture(TEXTURE,UV).rgb;
	if (p.y>235. && p.y<306.) {
		if(p.x>919. && p.x<1149.) c=page_tab(p,c,0,919.,230.);
		if(p.x>1152. && p.x<1368.) c=page_tab(p,c,1,1152.,216.);
		if(p.x>1373. && p.x<1590.) c=page_tab(p,c,2,1373.,217.);
	}
	if(p.y>=333. && p.y<=678. && p.x>919. && p.x<1588.) {
		int row=clamp(int(floor((p.y-332.)/70.)),0,4);
		float y=(row==0 ? 366. : (row==1 ? 436. : (row==2 ? 506.5 : (row==3 ? 576. : 646.5))));
		float dy=p.y-y;
		if(abs(dy)<30.5) {
			if(tab==0){
				if(row<3 && p.x>1232. && p.x<1576.)c=slot(p,current[row]>.5);
				if(row==3 && abs(p.x-1406.)<30.) c=glass(vec2(p.x-1406.,dy),current.w>.5);
				if(row==4 && p.x>1210. && p.x<1582.) {
					float a=(1.-smoothstep(20.,30.,abs(dy)))*smoothstep(1210.,1225.,p.x)*(1.-smoothstep(1577.,1582.,p.x));
					c=mix(c,slider(vec2(p.x,dy),sliders.x),a);
				}
			} else {
				c=mix(c,granite(p),(1.-smoothstep(24.,30.,abs(dy)))*smoothstep(919.,933.,p.x)*(1.-smoothstep(1574.,1588.,p.x)));
				if(p.x>=1223. && p.x<=1579.) {
					if(tab==1 && row==0 && abs(p.x-1406.)<28.)c=glass(vec2(p.x-1406.,dy),switches.x>.5);
					if(tab==1 && row>=1 && row<=3)c=slider(vec2(p.x,dy),sliders[row]);
					if(tab==2 && row==0)c=slot(vec2(p.x,366.+dy),false);
					if(tab==2 && row==1)c=slider(vec2(p.x,dy),sliders.x);
					if(tab==2 && row>=2 && abs(p.x-1406.)<28.)c=glass(vec2(p.x-1406.,dy),switches[row-1]>.5);
				}
			}
		}
	}
	vec2 e=abs(p-glow.xy)-glow.zw;
	float f=(1.-smoothstep(-2.,1.,max(max(e.x,e.y),e.x+e.y+9.)));
	c*=1.+bright*f;
	COLOR=vec4(c,1.);
}
