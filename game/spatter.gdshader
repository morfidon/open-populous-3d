shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque, shadows_disabled;
uniform vec4 motion;
uniform vec4 pops[4];
uniform float near_strength=1.;
varying vec3 heat;

float random01(float x){
	float a=fract(x*.37191+.018);
	a*=a+22.67;
	return fract(a*(a+1.));
}

void vertex(){
	vec3 p=VERTEX;
	if(INSTANCE_ID<48){
		int lane=INSTANCE_ID/12;
		int drop=INSTANCE_ID-lane*12;
		vec4 e=pops[lane];
		float code=float(INSTANCE_ID)+e.x*11.05;
		float lead=random01(code+17.1);
		float side=random01(code-6.391);
		float grain=random01(code+4.18);
		float age=e.z+.018-.066*grain;
		float power=e.w*near_strength;
		if(age<.0 || age>1.17 || power<.009){
			VERTEX=vec3(.0,-1.,.0);
			heat=vec3(.0);
		}else{
			// A pressure spike drives a thick central tongue and an
			// asymmetrical spray. The tail follows the same ballistic arc
			// slightly behind the head; no screen-aligned quads.
			float crown=drop==0?1.:.0;
			float azimuth=float(drop)*2.39996+e.y*6.79+.65*side;
			vec2 heading=vec2(cos(azimuth),sin(azimuth));
			float speed=(.44+side*.92)*(.48+.84*power)*(1.-crown*.61);
			float rise=(1.87+2.36*lead+1.18*crown)*(.56+.58*power+.303*motion.y);
			float span=.061+.127*crown+.039*grain;
			float front=(p.y+1.)*.5;
			float t=max(.0,age-span*(1.-front)*(1.-smoothstep(.085,.44,age)*.84));
			float stretch=(.5+.54*front);
			float level=.066+rise*t-7.846*t*t;
			vec2 source=e.xy+heading*(.065+.087*power)*(1.-crown);
			vec2 xy=source+heading*speed*t;
			float width=(.018+.042*grain+.039*crown)*power;
			width*=smoothstep(.0,.049,age)*(1.-smoothstep(.017+rise*.121,.095+rise*.134,age));
			vec3 side_axis=vec3(-heading.y,.0,heading.x);
			vec3 tangent=normalize(vec3(heading.x*speed,rise-15.692*t,heading.y*speed));
			vec3 across=cross(tangent,side_axis);
			VERTEX=vec3(xy.x,level,xy.y)+width*(stretch*(across*p.x+side_axis*p.z)+tangent*p.y*1.12);
			float hot=clamp(.19+.57*front+.24*lead-.58*age+.17*power,.0,1.);
			heat=mix(vec3(.58,.019,.002),vec3(3.43,.49,.018),smoothstep(.03,.71,hot));
			heat=mix(heat,vec3(6.52,2.52,.47),smoothstep(.65,1.08,hot));
		}
	}else{
		vec3 rock=INSTANCE_CUSTOM.rgb;
		float n=sin(p.x*7.64+p.y*5.7+p.z*2.35);
		float facet=.83+.132*n-.087*p.z*p.x;
		VERTEX=p*facet;
		float seam=1.-smoothstep(.0,.56,abs(n-.18));
		float edge=clamp(.56-p.y*.44,.0,1.);
		float glowing=(.055+.681*seam+.39*edge)*rock.r+.21*rock.g;
		heat=vec3(.052,.026,.015)*(.69+.37*n)+vec3(3.21,.35,.012)*glowing*glowing;
	}
}

void fragment(){
	vec3 a=dFdx(VERTEX);
	vec3 b=dFdy(VERTEX);
	vec3 n=normalize(cross(a,b)+vec3(.0,.0,1e-8));
	float rim=1.-abs(dot(n,VIEW));
	ALBEDO=heat*(.79+.29*rim*rim+.156*abs(n.y));
}
