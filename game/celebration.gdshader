shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;
global uniform float tide_radius;

uniform sampler2D field : filter_linear, repeat_enable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec2 anchor;
uniform float height0 = 2.35;
uniform float age = -1.;
uniform float phase = 0.;
uniform float frost = 0.;
uniform float gain = 1.;

const vec3 amber=vec3(1.,.52,.092);
const vec3 honey=vec3(1.,.77,.31);
const vec3 blue=vec3(.066,.43,1.);
const vec3 foam=vec3(.23,.82,1.);

varying flat float lane;
varying vec2 arc;
varying float strength;
varying float tone;
varying float metric;
varying float depth0;

// Geometry in a shared surface. The ground patch uses exactly the same
// half-metre spherical grid as the island. Other strips spring from the
// existing blue stone, or the hearth's crown when no shrine has been held.
void vertex(){
	vec3 centre=MODEL_MATRIX[3].xyz;
	vec3 normal=normalize(centre);
	vec3 east=MODEL_MATRIX[0].xyz;
	vec3 south=MODEL_MATRIX[2].xyz;
	vec3 right0=INV_VIEW_MATRIX[0].xyz;
	vec3 above=INV_VIEW_MATRIX[1].xyz;
	float key=VERTEX.z;
	float t=max(age,0.);
	float start=smoothstep(.0,.62,t);
	float settle=smoothstep(2.62,4.36,t);
	float h=VERTEX.y;
	float u=VERTEX.x;
	lane=key;
	arc=vec2(u,h);
	metric=1.;
	tone=0.;
	strength=start;
	vec3 pos=centre;
	if(key<-.5){
		vec2 q=floor(anchor*2.)*.5+VERTEX.xy;
		vec2 uv=q/vec2(256.,128.)+.5+.5/vec2(512.,256.);
		vec2 dx=vec2(1./512.,0.);
		vec2 dy=vec2(0.,1./256.);
		float bed=textureLod(field,uv,0.).r;
		float du=max(.0,textureLod(field,uv+dx,0.).r)-max(.0,textureLod(field,uv-dx,0.).r);
		float dv=max(.0,textureLod(field,uv+dy,0.).r)-max(.0,textureLod(field,uv-dy,0.).r);
		float slope=length(vec2(du,dv));
		float blanket=.033*frost*smoothstep(.04,.55,bed)*(1.-smoothstep(.2,.82,slope));
		vec2 ll=q/tide_radius;
		vec3 radial=vec3(sin(ll.x)*cos(ll.y),-sin(ll.y),cos(ll.x)*cos(ll.y));
		pos=radial*(tide_radius+max(.0,bed)+.029+blanket);
		arc=(q-anchor)*vec2(cos(.5*(ll.y+anchor.y/tide_radius)),1.);
		float dry=smoothstep(.016,.37,bed)*(1.-smoothstep(.43,1.35,slope)*.87);
		float edge=1.-smoothstep(8.65,10.,max(abs(u),abs(h)));
		strength=start*dry*edge*(1.-smoothstep(2.31,3.54,t));
	}else if(key<2.5){
		// Rising pennants. An open waist keeps the doorway and any
		// villagers passing through it legible in silhouette.
		float rise=smoothstep(.1,2.14,t);
		float wind=t*.86+phase;
		float curl=wind+5.54*h+.42*sin(h*5.2-wind*.57);
		float lift=height0-.52+h*(.97+rise*(2.88-.66*settle));
		float angle=curl+(key-1.)*PI;
		float sway=.16*sin(wind*.77+h*4.77)*h;
		float sail=sin(PI*h);
		float width;
		vec3 drift=east*(.47*h*h+sway)+south*(.21*h*sin(h*3.1+wind));
		if(key<.5){
			width=.54+.53*sail+.61*h;
			metric=0.;
		}else{
			float radius=.108+.48*sail+.24*h;
			drift+=radius*(east*cos(angle)+south*sin(angle));
			width=.053+.26*sail+.063*(1.+cos(angle*1.52));
			metric=key;
		}
		pos=centre+normal*lift+drift+right0*(u*width);
		strength=start*(1.-settle*.61)*smoothstep(.0,.23,h)*(1.-smoothstep(.54,1.,h));
		tone=.5+.5*cos(curl+key*2.7);
	}else if(key<4.5){
		// Soft pin light over the stone, and a single hovering four-ray
		// sun at the crest. Both billboards are depth-tested in the world.
		bool sun=key>3.5;
		float rise=smoothstep(.34,2.57,t);
		float lift=sun?height0+.53+rise*1.87:height0;
		float pulse=.5+.5*cos(phase+t*2.36);
		float size0=sun?(.63+.10*pulse):1.57;
		pos=centre+normal*lift+(right0*u+above*h)*size0;
		if(sun)pos+=east*(rise*.19);
		strength=(sun?smoothstep(1.09,2.18,t):start)*(.85+.15*pulse)*(1.-settle*(sun ? .61 : .51));
	}else{
		// Slowly climbing points, one loose spiral and a smaller group
		// that keeps drifting after the first wave passes.
		float k=key-5.;
		float a=fract(.519+k*.61803399);
		float b=fract(.243+k*.41421356);
		float c=fract(.369+k*.75487767);
		float life=2.61+1.93*b;
		float progress=fract(t/life+.91*a);
		float az=k*2.399963+phase+.62*progress+.21*sin(k+1.32*t);
		float r=(.54+3.18*c)*(.91+.135*sin(k*2.8+t*1.52));
		float alt=.52+progress*(2.5+3.07*a)+.14*sin(2.91*t+k);
		vec3 radial=east*cos(az)+south*sin(az);
		float size0=.071+.064*b;
		metric=size0;
		tone=step(.79,c);
		pos=centre+normal*alt+radial*r+(right0*u+above*h)*size0;
		float wink=.67+.33*sin(3.21*t+phase+4.41*k);
		float birth=smoothstep(.23+b*1.26,.94+b*1.26,t);
		strength=birth*wink*smoothstep(.0,.24,progress)*(1.-smoothstep(.59,1.,progress));
		strength*=1.-settle*(k<19. ? .34 : 1.);
	}
	vec4 point=VIEW_MATRIX*vec4(pos,1.);
	depth0=-point.z;
	POSITION=PROJECTION_MATRIX*point;
	if(age<0.)POSITION=vec4(clamp(arc,vec2(-1.),vec2(1.))*.003,.01,1.);
	else if((key<-.5 && t>=3.54) || (key>23.5 && t>=4.36))POSITION=vec4(0.,0.,0.,1.);
}

void fragment(){
	float t=max(.0,age);
	vec3 light0;
	if(lane<-.5){
		float r=length(arc);
		float travel=clamp((t-.05)/3.12,.0,1.);
		float a=atan(arc.y,arc.x+.0001);
		float limit=clamp(8.27*cos(anchor.y/tide_radius),4.6,6.73);
		float radius=.57+limit*(1.-pow(1.-travel,1.43));
		float swell=.13*sin(3.*a-.91*t+phase)+.104*sin(7.*a+t*1.42);
		float d=r-radius+swell;
		float dusk=.42+.58*smoothstep(-.93,.7,cos(a*5.+.41*t+phase));
		float primary=exp2(-2.18*d*d);
		float trail=exp2(-.76*(d+.98)*(d+.98));
		float thread=exp2(-36.*d*d)*dusk;
		float glow=exp2(-.157*r*r)*(1.-smoothstep(.97,2.75,t));
		light0=amber*(.45*primary+.19*trail+.36*glow)+honey*(.33*thread);
	}else if(lane<2.5){
		float x=arc.x;
		float edge=1.-smoothstep(.57,1.,abs(x));
		if(metric<.5){
			float ray=sin(x*14.+arc.y*1.93-.54*t)*.5+.5;
			light0=mix(blue,foam,.24+tone*.42)*exp2(-5.71*x*x)*(.39+.23*ray);
		}else{
			float glint=exp2(-47.*x*x);
			vec3 dye=metric<1.5?mix(blue,foam,tone):mix(amber,honey,tone);
			light0=dye*(.76*exp2(-5.89*x*x)+1.23*glint)*(.78+.18*tone);
		}
		light0*=edge;
	}else{
		float r2=dot(arc,arc);
		float edge=1.-smoothstep(.52,1.,r2);
		if(lane<3.5){
			light0=foam*.36*exp2(-5.8*r2)+honey*.79*exp2(-21.*r2);
		}else if(lane<4.5){
			vec2 d=abs(arc);
			float star=exp2(-32.*(d.x*d.y)-3.13*(d.x+.73*d.y));
			light0=honey*(1.94*star+.46*exp2(-5.6*r2))+vec3(1.,.92,.66)*2.1*exp2(-73.*r2);
		}else{
			light0=mix(honey,foam,tone)*(2.66*exp2(-19.*r2)+.55*exp2(-4.3*r2));
		}
		light0*=edge;
	}
	float cover=1.;
	if(lane>-.5){
		float raw=textureLod(depth_map,SCREEN_UV,0.).r;
		vec4 scene=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,raw,1.);
		cover=smoothstep(.0,.15,-scene.z/max(.000001,scene.w)-depth0);
	}
	ALBEDO=light0*gain;
	ALPHA=clamp(strength*cover*smoothstep(1.8,4.3,depth0),.0,1.);
}
