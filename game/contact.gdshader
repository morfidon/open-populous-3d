shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix, skip_vertex_transform;
global uniform float tide_radius;

uniform sampler2D field:filter_linear,repeat_enable;
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
uniform sampler2D depth_map:hint_depth_texture,filter_nearest,repeat_disable;
uniform vec4 climate;
uniform float clock;
// Build 45: blows and arrows strike sparks that read from command height.
uniform bool struck=false;
#include "tidefield.gdshaderinc"
vec3 normal_at(vec2 p){
	vec2 ll=p/tide_radius;
	return vec3(sin(ll.x)*cos(ll.y),-sin(ll.y),cos(ll.x)*cos(ll.y));
}
float altitude(vec2 p){
	return textureLod(field,p/vec2(256.,128.)+.5+.5/vec2(512.,256.),0.).r;
}
float seed1(float a){
	vec3 z=fract(vec3(a)*vec3(.1231,.1153,.1637));
	z+=dot(z,z.zyx+37.89);
	return fract((z.x+z.y)*z.z);
}
varying vec4 tint;
varying vec4 shape;
varying vec2 drift;

void vertex(){
	vec2 anchor=INSTANCE_CUSTOM.xy;
	int kind=int(round(INSTANCE_CUSTOM.z));
	float t=max(.0,clock-INSTANCE_CUSTOM.w);
	bool wash=kind==0;
	bool electric=kind==1 || kind==8;
	bool burning=kind==2 || kind==3;
	bool wind=kind==4;
	bool stone=kind==5;
	bool splinter=kind==6;
	bool fist=kind==7;
	bool poison=kind==9;
	bool stoop=kind==10;
	float i=VERTEX.z;
	float u=VERTEX.x*2.-1.;
	float v=VERTEX.y;
	float size=length(MODEL_MATRIX[0].xyz);
	vec3 fore=MODEL_MATRIX[0].xyz/size;
	vec3 up=MODEL_MATRIX[1].xyz/size;
	vec3 across=MODEL_MATRIX[2].xyz/size;
	vec3 root=MODEL_MATRIX[3].xyz;
	float seed=i+fract(.73*INSTANCE_CUSTOM.w+dot(anchor,vec2(.638,.157)))*137.91;
	float a=seed1(seed+.53);
	float b=seed1(seed+211.64);
	float c=seed1(seed+47.84);
	float d=seed1(seed+331.17);
	float e=seed1(seed+127.998);
	float side=mod(i,2.)<.5?-1.:1.;
	float duration=wash?.78:(wind || stone?.71:(burning?.63:(poison?.56:.397)));
	if(fist)duration=.229;
	if(stoop)duration=.81;
	float age=t/duration;
	float coverage=.0;
	float jets=.0;
	float streak=.0;
	vec3 point=root;
	vec3 hue=vec3(.81,.683,.481);
	vec3 illuminated=mix(vec3(.84,.923,1.),vec3(.443,.669,.813),climate.x);
	if(wash)hue=mix(vec3(.277,.823,.92),vec3(.97,1.12,1.28),d)*illuminated;
	if(electric)hue=mix(vec3(.119,.63,2.1),vec3(1.717,2.27,3.8),b);
	if(kind==8)hue=mix(vec3(.483,.137,2.1),vec3(1.9,.85,3.54),b);
	if(burning)hue=mix(vec3(2.79,.179,.017),vec3(3.43,1.639,.317),a);
	if(poison)hue=mix(vec3(.334,.51,.053),vec3(.815,1.19,.162),b);
	if(wind || stone || splinter || fist)hue*=illuminated*(.55+.584*c);
	if(i<2. && electric){
		// Two snaps of light curl around the actual struck point. Keep
		// them with the shoulders if the hit is high above the ground.
		float k=clamp(age,.0,1.);
		float arc=side*1.571+3.99*v+2.86*k;
		vec3 radial=fore*cos(arc)+across*sin(arc);
		float lift=.12*sin(2.46*v+k*3.1)+side*.32*(v-.5);
		float reach=.099+.52*(1.-(1.-k)*(1.-k))+.11*u;
		point=root+size*(radial*reach+up*(lift+.073*u));
		hue*=1.874;
		coverage=.685*smoothstep(.0,.107,k)*(1.-smoothstep(.21,.98,k));
		streak=1.;
	}else if(i<2.){
		// Pressure at the feet. A pair of broken wakes runs off the
		// shoulders into two tapering tails on the actual curved terrain.
		float k=clamp(age,.0,1.);
		float arc=-.79+v*2.33;
		float run=.147+.943*(1.-(1.-k)*(1.-k));
		float fringe=.024*sin(v*9.3+k*4.3+c*TAU)+.013*cos(v*13.-k*5.12);
		float reach=run*(.731+fringe)+u*(.078+.227*k)*(.83+.24*sin(v*8.+k*4.2));
		vec2 chart=vec2(cos(arc),side*sin(arc+.876))*reach;
		chart.x+=.436*k-.17-.78*v;
		chart.y*=.862;
		if(!wash){
			chart=vec2(cos(arc+.767),side*sin(arc+.767))*reach;
			chart*=stone || wind || kind==3?1.:.62;
		}
		vec3 east=vec3(cos(anchor.x/tide_radius),.0,-sin(anchor.x/tide_radius));
		vec3 south=cross(east,up);
		vec3 shift=(fore*chart.x+across*chart.y)*size;
		vec2 q=anchor+vec2(dot(east,shift),dot(south,shift));
		vec3 normal=normal_at(q);
		float bed=altitude(q);
		float level=max(.0,bed)+.045;
		if(wash)level+=swell(normal,bed)+.087*size*sin(v*PI)*sin(k*PI);
		if(!wash && bed<-.02)level-=.04;
		point=normal*(tide_radius+level);
		coverage=(1.-smoothstep(.19,.984,k))*smoothstep(.0,.081,k);
		coverage*=wash?.623:(stone?.526:(wind || kind==3?.35:.0));
		jets=1.38;
	}else if(stoop && i<13.){
		// Primary feathers flutter and descend behind the diving bird.
		float k=clamp((age-.113*c)/(.697+.177*d),.0,1.);
		float swing=t*(8.4+3.46*c)+d*TAU;
		float y=.19+(.281+.43*d)*sin(k*PI)+.147*cos(swing)-.267*k*k;
		vec3 slide=fore*(.149+.66*d)*k+across*(a-.5)*k*1.83;
		vec3 rib=normalize(fore*.263+across*cos(swing)+up*sin(swing));
		vec3 edge=normalize(cross(rib,fore));
		float width=(.021+.019*d)*(.12+.88*sin(v*PI));
		point=root+size*(slide+up*y+rib*(v-.5)*(.16+.12*a)+edge*u*width+fore*(.064*sin(v*PI)));
		hue=mix(vec3(.168,.104,.063),vec3(.864,.757,.578),smoothstep(.19,.62,a))*(.729+.26*v)*illuminated;
		coverage=i<9.?smoothstep(.0,.08,k)*(1.-smoothstep(.42,.984,k)):.0;
		jets=2.;
	}else if(i<13.){
		// Thin curved sheets eject in the direction of travel. For
		// electricity their centerlines branch and end at staggered times.
		float k=clamp((age-.16*b)/(.614+.36*c),.0,1.);
		float r=k*(1.71-.71*k);
		float phi=TAU*a+(wind?4.71*k:.0);
		float width=.026+.091*b;
		float distance0=(.18+.58*d)*r+v*(.14+.26*c);
		vec3 radial=fore*cos(phi)+across*sin(phi);
		vec3 tangent=across*cos(phi)-fore*sin(phi);
		float height=(.11+.77*b)*sin(k*PI)*(.6+.52*v)+.123;
		vec3 sway=fore*(.089+.31*c)*r;
		if(wash){
			// A low, sideways crown. Never a bright screen-facing disc.
			radial=normalize(fore*(.32+.67*a)+across*side*(.21+.89*b));
			tangent=normalize(cross(radial,up));
			height=(.053+.61*b)*sin(k*PI)*(.47+.57*v)-.105*v*v+.084;
			sway=fore*(.36*r-.23*v);
			width=.079+.148*d;
			height+=.12*v*(1.-v)*sin(k*PI);
			coverage=.77;
		}else if(electric){
			float sweep=phi+v*1.881+k*1.32;
			radial=fore*cos(sweep)+across*sin(sweep);
			tangent=across*cos(sweep)-fore*sin(sweep);
			float bend=.061*sin(t*21.+v*13.+d*73.);
			height=.04+(.33*b-.116)*v+.044*c*k+bend;
			distance0=.093+v*(.194+.286*d)*(.86+.34*k);
			sway=tangent*(v*bend)+fore*(.113*v);
			width=.022+.027*d;
			coverage=i<7.?.813:.0;
			streak=1.;
		}else{
			width=.059+.127*d;
			height*=wind?1.38:(poison?.667:(fist || splinter?.29:.52));
			distance0*=wind || kind==3 || stone?1.13:.58;
			if(fist || splinter)width*=.85;
			if(wind)width*=.76;
			if(burning){
				hue=mix(hue,vec3(.19,.105,.067),smoothstep(.18,.65,k));
				if(kind==3)height*=1.71;
			}
			coverage=fist || splinter?.517:(wind?.41:.53);
		}
		point=root+size*(radial*distance0+sway+up*height+(tangent+.293*up)*u*width*(.469+.531*sin(v*PI)));
		coverage*=smoothstep(.0,.092,k)*(1.-smoothstep(.241,1.,k));
		if(!electric)jets=1.;
	}else{
		// Droplets, sparks, shreds and grit follow ballistic paths.
		float k=clamp((age-.117*b)/(.57+.36*d),.0,1.);
		float path=max(.0,k-(1.-v)*(.027+.066*c));
		float phi=TAU*a;
		float spread=(.16+.771*b)*(wind || kind==3?1.41:1.);
		float rise=(.09+.821*c)*(burning || wind?1.31:1.);
		float width=.008+.015*b;
		float carry=.094+.46*d;
		if(wash){
			phi=(a-.5)*3.79;
			carry+=.213;
			width*=.84;
		}else if(stone || wind){
			width*=1.536;
			hue*=.47+.25*d;
		}else if(fist || splinter){
			spread*=.45;
			rise*=.39;
			carry*=.61;
			width*=1.07;
			if(splinter)hue*=.52+.71*b;
			else hue*=1.36;
			if(struck && d>.38){
				// Metal on metal: white hot, then orange, then gone.
				hue=mix(vec3(3.4,2.35,1.05),vec3(2.5,.62,.09),smoothstep(.05,.62,k));
				spread*=1.75;
				rise*=1.5;
				float pixel=length(CAMERA_POSITION_WORLD-root)*.00079;
				width=max(width*1.15,1.1*pixel/max(.01,size));
			}
		}else if(electric || burning){
			width*=.826;
			if(electric)rise*=.57;
			else { rise*=.73; spread*=1.24; }
		}
		vec3 travel=fore*(cos(phi)*spread+carry)+across*sin(phi)*spread;
		float arch=.053+rise*path*(3.74-4.1*path);
		point=root+size*(travel*path+up*arch);
		vec3 right=normalize(cross(travel+up*(rise*(3.74-8.2*path)),CAMERA_POSITION_WORLD-point)+vec3(1e-8));
		point+=size*right*u*width*(.167+.833*sin(v*PI));
		coverage=smoothstep(.0,.053,k)*(1.-smoothstep(.519,.992,k));
		if(stoop)coverage=.0;
		if((fist && i>20.) || (splinter && i>24.) || poison)coverage=.0;
		streak=1.;
	}
	if(coverage<=.001)point=root;
	tint=vec4(hue,coverage);
	shape=vec4(u,v,jets,streak);
	drift=vec2(a*3.+t*.42,b*3.-t*1.17);
	VERTEX=(VIEW_MATRIX*vec4(point,1.)).xyz;
}
void fragment(){
	float d=textureLod(depth_map,SCREEN_UV,.0).x;
	vec4 projected=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,d,1.);
	float soft=smoothstep(.0,mix(.109,.041,shape.w),VERTEX.z-projected.z/max(.000001,projected.w));
	float mass=1.-smoothstep(.117,.979,abs(shape.x));
	float tip=sin(shape.y*PI);
	float profile=mass*tip;
	if(shape.z>1.5){
		float barbs=.831+.17*cos((shape.y-abs(shape.x)*.39)*36.);
		profile=barbs*(1.-smoothstep(.69,.98,abs(shape.x)))*(.4+.56*tip);
	}else if(shape.z>.5){
		vec2 uv=shape.xy*vec2(.291,.84)+drift;
		float thread=texture(grain,uv).r;
		float fleck=texture(grain,uv*2.19+.217*thread).r;
		float torn=smoothstep(.162,.843,.561*thread+.666*fleck);
		if(shape.z>1.16){
			float chatter=texture(grain,uv*vec2(2.84,4.77)+.137*fleck).r;
			torn*=.12+.92*smoothstep(.303,.796,.32*thread+.39*fleck+.414*chatter);
		}
		profile*=torn;
	}
	ALBEDO=tint.rgb;
	ALPHA=clamp(profile*soft*tint.a,.0,.963);
}
