shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add, skip_vertex_transform;
uniform sampler2D depth_map : hint_depth_texture,filter_nearest,repeat_disable;
instance uniform vec4 tint;
instance uniform vec2 stage;
instance uniform vec4 palms;
varying vec4 light_flux;
varying vec3 shape;
float hash(float n){return fract(sin(n*43.626+.937)*18743.82);}
void vertex(){
	float t=stage.x;
	float j=VERTEX.z;
	float cast=smoothstep(.15,.83,t);
	bool hand=tint.a<.5;
	bool cure=tint.a<1.5;
	vec3 ink=tint.rgb;
	vec3 p=vec3(0.);
	vec2 xy=VERTEX.xy;
	float strength=.0;
	float size=.0;
	if(tint.a>2.5){
		float seed=tint.a;
		float after=max(.0,t-1.);
		if(j<1.5){
			float x=xy.x;
			float y=xy.y;
			float h=(2.51+.65*j)*x;
			float angle=j*1.571+.43*sin(6.11*h-12.72*t)+seed;
			vec2 axis=vec2(cos(angle),sin(angle));
			float edge=sin(h*8.46-23.9*t+seed)*sin(19.2*h-t*15.3);
			float width=(.286+.095*edge)*(.092+.91*(1.-x*x));
			vec2 twist=axis*(y*width)+vec2(-axis.y,axis.x)*(.071+.086*x)*sin(5.*h-14.*t+seed+j);
			p=vec3(twist.x,max(-.063,h-13.8*after),twist.y);
			shape=vec3(y,x,.0);
			ink=mix(vec3(1.,.435,.086),vec3(.95,.051,.003),smoothstep(.0,.61,x));
			strength=(.65+.24*edge)*(1.-smoothstep(.0,1.,x))*smoothstep(-.05,.14,p.y);
		}else if(j<2.5){
			p=vec3(.0,.047,.0);
			size=.583;
			strength=.62*(1.-smoothstep(.0,.04,after));
			shape=vec3(xy,1.);
		}else{
			float id=j+seed;
			float a=hash(id);
			float b=hash(id*1.31);
			float k=fract(min(t,1.)*(2.62+1.23*b)+a);
			float ph=id*2.4+1.17*k;
			float r=(.092+.341*k)*(.51+.57*b);
			p=vec3(cos(ph)*r,(.74+1.95*b)*k-13.8*after,sin(ph)*r);
			size=(.037+.052*a)*(1.-.61*k);
			strength=sin(PI*k)*smoothstep(-.05,.061,p.y);
			shape=vec3(xy,2.);
		}
	}else if(j<1.5){
		// Two continuous sweeps wind into the raised wrist, then release
		// along the cast bearing. A blessing curls upward around its ally.
		float x=xy.x;
		float y=xy.y;
		float seam=sin(PI*x);
		float phase=j*PI+t*(hand?5.7:3.58)+x*(hand?5.8:5.24);
		float radius=.0;
		float height=.0;
		if(hand){
			float punch=smoothstep(.29,.83,t);
			radius=.09+(.087+.115*punch)*seam+.051*y-.048*cast;
			height=x*(.147+.847*punch)-.084;
			p=vec3(cos(phase)*radius,sin(phase)*radius,height);
			strength=.584*seam;
		}else{
			radius=.19+.107*(1.-t)+.083*y+.03*sin(x*5.2+t*7.);
			height=.046+.71*x+.47*t;
			p=vec3(cos(phase)*radius,height,sin(phase)*radius);
			strength=(.31+.183*j)*seam;
			ink=mix(ink,cure?vec3(.58,1.,.139):vec3(1.,.342,.091),x*.7);
		}
		shape=vec3(y,x,.0);
	}else if(j<2.5){
		// A soft camera-facing halo from the same world point as the light.
		float flash=exp2(-118.*(t-.43)*(t-.43));
		size=hand?.361+.139*flash:.367;
		strength=hand?.64+.38*flash:.27;
		p=hand?vec3(.0,.0,.024):vec3(.0,.214+t*.51,.0);
		shape=vec3(xy,1.);
	}else{
		float a=hash(j);
		float b=hash(j*1.27+.41);
		float k=clamp((t-.172*b)/(.674+.228*a),.0,1.);
		float phase=j*2.39996323+(hand?k*4.3:k*2.7);
		if(hand){
			float r=.077+(.042+.265*a)*abs(2.*k-1.);
			p=vec3(cos(phase)*r,sin(phase)*r,.074-.13*b+cast*(.19+.45*a));
		}else{
			float r=.127+.242*a;
			p=vec3(cos(phase)*r,.108+(.74+.74*b)*k,sin(phase)*r);
		}
		size=(.046+.027*b)*(.7+.3*sin(PI*k));
		strength=sin(PI*k)*(.63+.21*b);
		shape=vec3(xy,2.);
	}
	// While the two hands approach one another, draw energy from their
	// actual, separately sampled positions. Become the ordinary release
	// exactly at its existing brightest instant, with no second flash.
	if(hand&&palms.w>.0&&palms.w<1.){
		float f=palms.w;
		float weave=1.-smoothstep(.72,1.,f);
		float pull=smoothstep(.22,.96,f);
		float speed=f*9.2+pull*1.25;
		if(j<1.5){
			float x=xy.x;
			float k=x*(1.-x)*4.;
			float a=j*PI+speed+x*5.84;
			float r=(.217-.112*pull)*k+.049*xy.y;
			vec3 spool=palms.xyz*(1.-2.*j)*(1.-x);
			spool+=vec3(cos(a)*r,sin(a)*r,k*(.054+.068*pull)+.035*x);
			p=mix(p,spool,weave);
			strength=mix(strength,(.35+.24*pull)*k,weave);
		}else if(j<2.5){
			p=mix(p,vec3(.0,.0,.029),weave);
			size=mix(size,.257+.14*pull,weave);
			strength=mix(strength,.28+.36*pull,weave);
		}else if(j<4.5){
			p=mix(p,palms.xyz*(j<3.5?1.:-1.),weave);
			size=mix(size,.164-.057*pull,weave);
			strength=mix(strength,.72-.31*pull,weave);
		}else{
			float b=hash(j*1.47+.083);
			float x=fract(hash(j)*.98+min(f,.72)*(1.17+.59*b));
			float r=(.327+.141*b)*(1.-x);
			float a=j*2.39996323+speed*.51+x*3.4;
			vec3 spark=vec3(cos(a)*r,sin(a)*r,.047+(b-.5)*r*.9);
			p=mix(p,spark,weave);
			size=mix(size,(.033+.031*b)*(.7+.3*x),weave);
			strength=mix(strength,.92*sin(PI*x),weave);
		}
	}
	vec3 where=(MODELVIEW_MATRIX*vec4(p,1.)).xyz;
	where.xy+=xy*size;
	VERTEX=where;
	light_flux=vec4(ink,stage.y*strength);
}
void fragment(){
	float depth=textureLod(depth_map,SCREEN_UV,.0).x;
	vec4 proj=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float meet=smoothstep(.0,.043,VERTEX.z-proj.z/max(.000001,proj.w));
	float d=shape.z<.5?shape.x*shape.x:dot(shape.xy,shape.xy);
	float core=exp2(-d*(shape.z<.5?39.:(shape.z<1.5?73.:14.)));
	float penumbra=exp2(-4.3*d);
	float edge=1.-smoothstep(.59,.999,d);
	ALBEDO=light_flux.rgb*(1.9*core+.82*penumbra)+vec3(.91,.78,.62)*core;
	ALPHA=light_flux.a*edge*meet;
}
