shader_type spatial;
// Every puff, flame, splash, fog bank and spark of the spell kit. One draw.
// The whole flight is solved here from the birth record: no script per card.
//   MODEL_MATRIX[0] start velocity (world m/s)   [1] size at birth, final size, life
//   MODEL_MATRIX[2] drag, lift (m/s2), spin       [3] start point (world)
//   INSTANCE_CUSTOM birth second, seed, kind, opacity     COLOR tint, a = heat seconds
// Orbit cards (kind 7): [0] radius, turn (rad/s), climb (m/s)   [2] drag of climb, radius growth, spin
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled, skip_vertex_transform;
uniform sampler2D atlas : filter_linear_mipmap, repeat_disable, hint_default_white;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform sampler2D depth_map : hint_depth_texture, filter_nearest, repeat_disable;
uniform float clock;
uniform vec3 wind;
uniform vec3 sun_dir=vec3(0.,1.,0.);
uniform vec3 sun_col=vec3(1.);
uniform vec3 sky_col=vec3(.4,.5,.6);
uniform vec4 lamp_at[8];
uniform vec3 lamp_col[8];
varying flat vec4 tile;     // atlas corner, seed, kind
varying flat vec4 weights;  // light from right, left, top and front
varying flat vec3 glow;     // lamps
varying flat vec3 ink;
varying flat vec3 state;    // life fraction, opacity, heat
varying flat float softness;
void vertex(){
	float age=clock-INSTANCE_CUSTOM.x;
	vec3 shape=MODEL_MATRIX[1].xyz;
	float t=age/max(.01,shape.z);
	float kind=floor(INSTANCE_CUSTOM.z+.5);
	float seed=INSTANCE_CUSTOM.y;
	VERTEX=vec3(0.,0.,10.);
	NORMAL=vec3(0.,0.,1.);
	state=vec3(0.);
	if(age>=0. && t<1.){
		vec3 vel=MODEL_MATRIX[0].xyz;
		vec3 law=MODEL_MATRIX[2].xyz;
		vec3 at=MODEL_MATRIX[3].xyz;
		vec3 up=normalize(at);
		float drag=max(.05,law.x);
		float run=(1.-exp(-drag*age))/drag;
		float lag=(age-run)/drag;
		vec3 speed;
		if(kind>6.5 && kind<7.5){
			vec3 east=normalize(cross(vec3(0.,1.,.001),up));
			vec3 south=cross(up,east);
			float turn=seed*6.2832*7.+vel.y*age;
			float rad=vel.x+law.y*age;
			vec3 arm=east*cos(turn)+south*sin(turn);
			at+=arm*rad+up*vel.z*(law.x>.06?run:age);
			at+=wind*lag*.35;
			speed=cross(up,arm)*vel.y*rad+up*vel.z;
		}else{
			float airy=kind>4.5 && kind<5.5?.25:1.;
			at+=vel*run+up*law.y*lag*1.+wind*drag*lag*airy;
			speed=vel*exp(-drag*age)+(up*law.y/drag+wind*airy)*(1.-exp(-drag*age));
		}
		vec3 eye=(VIEW_MATRIX*vec4(at,1.)).xyz;
		float grow=1.-exp(-3.2*t);
		float size=mix(shape.x,shape.y,grow/.959);
		vec2 q=VERTEX.xy;
		q=UV-.5;
		q.y=-q.y;
		float a=law.z*age+seed*37.;
		mat2 turn2=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)));
		vec2 stretch=vec2(size);
		if(kind>4.5 && kind<5.5){
			// Sparks lie along their flight.
			vec3 sv=(VIEW_MATRIX*vec4(speed,0.)).xyz;
			vec2 dir=length(sv.xy)>.001?normalize(sv.xy):vec2(0.,1.);
			turn2=mat2(vec2(dir.y,-dir.x),dir);
			stretch=vec2(size,size+min(length(sv)*.055,size*9.));
			// Never thinner than a pixel and a half at command distance.
			stretch.x=max(stretch.x,-eye.z*.0021);
		}
		if(kind>3.5 && kind<4.5){
			// Fog lies down: wide and low, with the slope.
			vec3 u=(VIEW_MATRIX*vec4(up,0.)).xyz;
			vec2 axis=normalize(u.xy+vec2(0.,.0001));
			turn2=mat2(vec2(axis.y,-axis.x),axis);
			stretch=vec2(size,size*.46);
			if(fract(seed*19.)>.5)q.x=-q.x;
		}
		if(kind>1.5 && kind<2.5 && law.z==0.){
			// A flame that stands: a tongue along the up line, thinner as it climbs.
			vec3 u=(VIEW_MATRIX*vec4(up,0.)).xyz;
			vec2 axis=normalize(u.xy+vec2(0.,.0001));
			turn2=mat2(vec2(axis.y,-axis.x),axis);
			stretch=vec2(size*.62*(1.-.45*t),size*1.55);
			if(fract(seed*19.)>.5)q.x=-q.x;
		}
		VERTEX=eye+vec3(turn2*(q*stretch),0.);
		// Pull toward the eye so half of a round puff is not cut by its own ground.
		VERTEX*=1.-min(.4,size*.24/max(1.,-eye.z));
		float slot=floor(fract(seed*7.31)*16.);
		tile=vec4(mod(slot,4.)*.25,floor(slot*.25)*.25,seed,kind);
		vec3 L=(VIEW_MATRIX*vec4(sun_dir,0.)).xyz;
		L.xy=L.xy*turn2;
		if(kind>3.5 && kind<4.5 && fract(seed*19.)>.5)L.x=-L.x;
		vec3 pos=max(L,vec3(0.));vec3 neg=max(-L,vec3(0.));
		weights=vec4(pos.x*pos.x,neg.x*neg.x,pos.y*pos.y,pos.z*pos.z*.92+neg.z*neg.z*.42+neg.y*neg.y*.22);
		glow=vec3(0.);
		if(kind<4.5 || kind>6.5)for(int i=0;i<8;i++){
			vec3 d=lamp_at[i].xyz-at;
			float f=max(0.,1.-dot(d,d)/max(.01,lamp_at[i].w*lamp_at[i].w));
			glow+=lamp_col[i]*f*f;
		}
		ink=COLOR.rgb;
		float in0=kind>1.5 && kind<3.5?.035:(kind>4.5 && kind<6.5?.02:.11);
		if(kind>3.5 && kind<4.5)in0=.16;
		float fade=smoothstep(0.,in0,t)*(1.-smoothstep(kind>3.5 && kind<4.5?.62:.52,1.,t));
		// A card that would fill the lens steps back.
		float cover=size*abs(PROJECTION_MATRIX[1][1])/max(.4,-eye.z);
		fade*=1.-smoothstep(.55,1.25,cover);
		float heat=COLOR.a>.0?exp(-age/COLOR.a*1.6):0.;
		state=vec3(t,fade*INSTANCE_CUSTOM.w,heat);
		softness=clamp(size*.34,.05,.8);
		if(fade<.002)VERTEX=vec3(0.,0.,10.);
	}
	POSITION=PROJECTION_MATRIX*vec4(VERTEX,1.);
}
void fragment(){
	float kind=tile.w;
	vec2 p=UV*2.-1.;
	float r=dot(p,p);
	if(r>1.)discard;
	float z=texture(depth_map,SCREEN_UV).r;
	vec4 back=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);
	float soft=clamp((VERTEX.z-back.z/back.w)/softness,0.,1.);
	float t=state.x;
	if(kind>4.5 && kind<6.5){
		// Spark or soft glow: light only.
		float core=kind<5.5?exp(-9.*p.x*p.x)*(1.-smoothstep(.1,1.,abs(p.y))):pow(1.-r,2.4);
		vec3 c=mix(ink,vec3(1.)*dot(ink,vec3(.4)),kind<5.5?.35*core*core:0.);
		ALBEDO=c*core*state.y*soft;
		ALPHA=0.;
	}else{
		vec2 uv=clamp(UV,.004,.996)*.25+tile.xy;
		vec2 drift=texture(grain,UV*.55+vec2(tile.z*3.,-t*.23+tile.z)).rg-.5;
		vec4 s=texture(atlas,uv+drift*.030*(.4+t));
		float n=texture(grain,UV*1.25+vec2(tile.z*5.,t*.31)).r;
		float fine=texture(grain,UV*2.1+vec2(-tile.z*9.,t*.43)).r;
		float d=s.a*(.72+.56*n);
		d=d*1.15+(fine-.5)*.34;
		bool burning=kind>1.5 && kind<2.5;
		float eat=kind>1.5 && kind<3.5?.80*t*t:.55*t;
		float a=smoothstep(eat+.10,eat+(burning?.42:.80),d)*state.y*soft;
		float shade=dot(vec4(s.r,s.g,s.b,.80),weights);
		vec3 light=sun_col*shade*1.02+sky_col*(.62+.38*s.b)+glow*(.30+.45*max(s.r,s.g));
		vec3 body=ink*light;
		float mass=a;
		vec3 fire=vec3(0.);
		if(kind>.5 && kind<1.5)mass=min(1.,a*1.12);
		// Fog has a lit back and a heavy belly.
		if(kind>3.5 && kind<4.5)body*=mix(.46,1.22,smoothstep(.30,.72,1.-UV.y+(n-.5)*.35));
		if(kind>1.5 && kind<2.5){
			// Fire eats itself from the rim: white core, orange folds, then soot.
			// The heat sits in the folds between the lobes, soot on their outer faces.
			float fold=1.-smoothstep(.12,.62,(s.r+s.g+s.b)*.3333);
			float h=clamp(state.z*(.34+1.02*fold+.60*(fine-.5)+.50*(n-.5))*1.35*smoothstep(.02,.60,s.a)+1.0*max(0.,state.z-.74)*s.a,0.,1.4);
			vec3 hot=mix(vec3(1.35,.13,.008),vec3(3.1,.98,.12),smoothstep(.10,.80,h));
			hot=mix(hot,vec3(4.1,2.75,1.15),smoothstep(.80,1.38,h));
			fire=hot*smoothstep(.02,.34,h)*a;
			body*=1.-.75*smoothstep(.0,.6,h);
		}
		if(kind>2.5 && kind<3.5){
			// Water: bright edges, glassy middle, holes instead of haze.
			vec2 g1=mat2(vec2(.79,.61),vec2(-.61,.79))*UV*2.7+vec2(tile.z*4.,-t*.5);
			vec2 g2=mat2(vec2(.31,-.95),vec2(.95,.31))*UV*4.3+vec2(tile.z*6.,-t*.8);
			float grit=texture(grain,g1).g;
			float bead=(grit-.5)*.95+(texture(grain,g2).r-.5)*.75;
			float drops=smoothstep(.20+.26*t,.74+.26*t,s.a*(.42+.55*n)+bead*smoothstep(0.,.25,s.a));
			a=drops*state.y*soft;
			mass=a*.84;
			body=ink*(sun_col*(.20+.50*max(shade,s.b*.8)+.35*grit)+sky_col*(.55+.5*s.b)+glow*.5);
		}
		ALBEDO=body*mass+fire;
		ALPHA=clamp(mass,0.,1.);
	}
}
