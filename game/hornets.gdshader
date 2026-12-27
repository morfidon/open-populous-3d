shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, shadows_disabled;
uniform float time=0.;
uniform float fade=1.;
varying float strength;
varying float wing;
varying float glint;
varying float bearing;
float wing_hash(float x){return fract(sin(x*43.171)*9544.18);}
void vertex(){
	float id=float(INSTANCE_ID);
	float p=wing_hash(id+.431);
	float q=wing_hash(id+6.78);
	float j=wing_hash(id+87.14);
	float t=time*(.87+.34*p);
	float a=2.39996323*id+t*(2.407+2.67*q);
	float radius=(.5+2.81*p)*(.69+.26*sin(t*4.68+q*TAU));
	float y=1.14+.56*sin(t*2.7+j*TAU)+.31*cos(a*3.+id)+.67*j;
	vec3 offset=vec3(cos(a)*radius+.14*sin(t*18.+id),y,sin(a)*radius+.16*cos(t*16.1+id));
	// Project each insect's true flight tangent. No half-turn snaps as a
	// sprite crosses the front of the orbit or a camera changes bearing.
	float omega=2.407+2.67*q;
	float dr=(.5+2.81*p)*1.2168*cos(t*4.68+q*TAU);
	float vy=1.512*cos(t*2.7+j*TAU)-.93*omega*sin(a*3.+id);
	vec3 flight=vec3(cos(a)*dr-sin(a)*radius*omega+2.52*cos(t*18.+id),vy,
		sin(a)*dr+cos(a)*radius*omega-2.576*sin(t*16.1+id));
	vec3 tangent=mat3(MODELVIEW_MATRIX)*flight;
	vec2 c=normalize(tangent.xy+vec2(.0001,.0));
	bearing=smoothstep(.014,.303,length(tangent.xy)/max(.001,length(tangent)));
	float beat=sin(t*(49.+18.*q)+id);
	wing=.62+.29*beat;
	strength=fade*(.67+.33*j);
	glint=.46+.54*cos(3.2*a);
	vec4 view=MODELVIEW_MATRIX*vec4(offset,1.);
	vec2 size=vec2(.17,.164)*(.68+.74*q);
	size.x*=.58+.42*length(tangent.xy)/max(.001,length(tangent));
	float level=clamp(-view.z*.072,1.,1.81);
	view.xy+=mat2(c,vec2(-c.y,c.x))*VERTEX.xy*size*level;
	POSITION=PROJECTION_MATRIX*view;
}
void fragment(){
	vec2 p=UV*2.-1.;
	float abdomen=length((p-vec2(-.33,.012))*vec2(2.21,4.76));
	float head=length((p-vec2(.48,.0))*vec2(5.15,5.47));
	float middle=length((p-vec2(.137,.0))*vec2(3.88,4.12));
	float hull=min(min(abdomen,head),middle);
	float edge=clamp(fwidth(hull)*.41,.148,.69);
	float body=1.-smoothstep(.963-edge,1.+edge,hull);
	float d=length((vec2(p.x+.37*abs(p.y),abs(p.y)/wing)-vec2(.065,.473))*vec2(3.21,2.52));
	float wings=.41*(1.-smoothstep(.51,1.31,d));
	float curve=.052*(1.-abs(p.y*3.1));
	// Integrate the tiny honey stripes at a distance. Turning down
	// the lens reduces the silhouette to a compact thorax.
	float phase=(p.x+curve)*15.9;
	float stripe=mix(smoothstep(-.31,.267,sin(phase)),.494,smoothstep(.82,4.52,fwidth(phase)));
	stripe*=1.-smoothstep(-.113,.09,p.x);
	vec3 honey=mix(vec3(.029,.013,.003),vec3(1.165,.382,.018)*(1.+glint),stripe);
	honey+=vec3(.31,.089,.009)*smoothstep(.14,.83,hull);
	vec3 chitin=vec3(.029,.017,.007)+vec3(.273,.157,.081)*smoothstep(.9,1.37,p.y+glint);
	vec3 thorax=mix(honey,chitin,smoothstep(-.07,.041,p.x));
	float dotbody=1.-smoothstep(.216,.537,length(p));
	vec3 side=mix(vec3(.99,1.,.839)*(.72+.58*glint),thorax,body);
	ALBEDO=mix(vec3(.227,.094,.026),side,bearing);
	ALPHA=mix(dotbody,max(wings,body),bearing)*strength;
}
