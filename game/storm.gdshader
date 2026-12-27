shader_type spatial;
render_mode unshaded,blend_mix,depth_draw_never,cull_disabled,shadows_disabled,skip_vertex_transform;
global uniform float tide_radius;
global uniform vec4 amber_edge;
global uniform vec4 sun_color;
global uniform vec4 bounce;
uniform sampler2D field:filter_linear,repeat_enable;
uniform sampler2D grain:filter_linear_mipmap,repeat_enable;
uniform sampler2D depth_map:hint_depth_texture,filter_nearest,repeat_disable;
uniform vec2 anchor;
uniform float time;
uniform float power=1.;
varying vec4 storm;
varying vec3 profile;
varying vec3 drift;
float h(float p){return fract(sin(p*213.31)*12391.247);}
float terrain_height(vec2 q){
	return max(.0,textureLod(field,q/vec2(256.,128.)+.5+.5/vec2(512.,256.),.0).r);
}
vec3 world_point(vec2 q,float alt){
	vec2 ll=q/tide_radius;
	return vec3(sin(ll.x)*cos(ll.y),-sin(ll.y),cos(ll.x)*cos(ll.y))*(tide_radius+alt);
}
void vertex(){
	// The dark canopy is one continuous body, with cool louvres of
	// direct sky light above, soft shadows and inner light below.
	float i=float(INSTANCE_ID);
	float a=h(i+20.1);
	float b=h(i+10.2);
	float c=h(i+.9);
	float t=fract(time*(.14+.09*b)+a);
	float theta=2.39996323*i+.39*time+.22*sin(t*TAU+i);
	vec2 radial=vec2(cos(theta),sin(theta));
	vec2 st=VERTEX.xy*2.;
	vec2 q=anchor;
	float flash=abs(fract((time-.83)/.96+.5)-.5);
	flash=(1.-smoothstep(.0,.159,flash))*smoothstep(.52,.78,time)*(1.-smoothstep(5.71,6.12,time));
	float center=terrain_height(anchor);
	drift=vec3(.17*i+time*.042,.061*i-time*.028,flash);
	if(i<57.){
		// Seven persistent, offset updrafts hold the cloud together.
		// Other billows roll around them, separate, and dissolve at the rim.
		bool core=i<6.5;
		float d=core?.166+.767*sqrt(b):(.516+2.013*sqrt(b))*(.787+.261*t);
		float crown=1.-smoothstep(.17,2.77,d);
		float heave=.071*cos(time*2.39+theta*1.93);
		float alt=center+2.618+.417*c+(.227+.697*c)*crown+heave;
		q+=d*radial;
		vec3 pos=world_point(q,alt);
		vec3 eye=(VIEW_MATRIX*vec4(pos,1.)).xyz;
		float volume=core?.94+.048*sin(theta):smoothstep(.0,.172,t)*(1.-smoothstep(.836,1.,t));
		float breadth=(.766+.397*c)*(.614+.386*volume)*(core?1.12:1.);
		float overhead=abs(dot(normalize(pos),normalize(INV_VIEW_MATRIX[3].xyz-pos)));
		float roof=smoothstep(.714,.967,overhead);
		vec2 size=vec2(1.039,.662+.261*roof)*breadth;
		eye.xy+=size*st;
		float lift=.39*c+.17*a+.39*crown;
		vec3 tint=mix(vec3(.013,.015,.048),vec3(.123,.167,.279),lift);
		// At globe distance several billows overlap the same unit.
		// Ease opacity per layer so the canopy remains transparent
		// in aggregate. Side views keep the full storm silhouette.
		float look_down=smoothstep(.59,.91,overhead);
		float density=power*volume*(core?.72:.673)*(1.-.836*look_down);
		storm=vec4(tint,density);
		profile=vec3(st,0.);
		VERTEX=eye;
	}else{
		// Fall to the actual ground. Rain accelerates and bends with a
		// gust. An oblique camera sees the tangent of that curved path.
		float k=fract(c+time*(1.49+.58*a));
		float d=.18+2.54*sqrt(b);
		float bend=.19+.13*cos(time*2.7+c*TAU);
		float spin=i*2.39996323+time*.13+.021*sin(time*1.72+i);
		q+=d*vec2(cos(spin),sin(spin))+vec2(-bend*k*k,.057*k);
		float height=terrain_height(q);
		float drop=max(.42,center+2.85-height);
		float alt=height+drop*(1.-k*(.367+.633*k));
		vec3 at=world_point(q,alt);
		vec3 eye=(VIEW_MATRIX*vec4(at,1.)).xyz;
		vec3 before=world_point(q+vec2(.028*bend*k,-.00089),alt+.021*drop);
		vec2 path=(VIEW_MATRIX*vec4(at-before,.0)).xy;
		vec2 axis=normalize(path+vec2(.000001,0.));
		vec2 size=vec2(.019+.013*a,.099+.138*b)*(.682+.51*k);
		eye.xy+=mat2(vec2(axis.y,-axis.x),axis)*size*st;
		storm=vec4(vec3(.337,.683,.983),power*.763*smoothstep(.0,.18,k)*(1.-smoothstep(.82,.99,k)));
		profile=vec3(st,1.);
		VERTEX=eye;
	}
}
void fragment(){
	float depth=textureLod(depth_map,SCREEN_UV,0.).x;
	vec4 proj=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	float meet=smoothstep(.0,mix(.32,.08,profile.z),VERTEX.z-proj.z/max(.000001,proj.w));
	float d=dot(profile.xy,profile.xy);
	vec3 rgb=storm.rgb;
	float cover=1.-smoothstep(.51,.999,d);
	if(profile.z<.5){
		vec2 uv=profile.xy*vec2(.153,.138)+drift.xy;
		float body=texture(grain,uv).r;
		float churn=texture(grain,uv*2.74+.061).r;
		float billow=.716*body+.284*churn;
		float edge=1.-smoothstep(.068,.98,d+.649*(.511-billow));
		// Approximate self-shadowing on the billow facing the actual sun.
		// The underside stays cool. The centre catches the return stroke.
		vec2 lamp=normalize(amber_edge.xy+vec2(-.024,.061));
		float sunward=texture(grain,uv+.043*lamp).r;
		float slope=dot(profile.xy,lamp);
		float faces=clamp(.24+.44*slope+.317*profile.y+1.23*(body-sunward),.0,1.);
		float rim=faces*faces*smoothstep(.09,.761,d);
		float light_amount=.277+.71*smoothstep(.078,.877,bounce.x);
		rgb*=light_amount*(.391+.86*faces);
		rgb+=mix(vec3(.184,.261,.481),sun_color.rgb,.314)*rim*light_amount;
		rgb+=vec3(.136,.214,.711)*drift.z*(.349+.71*billow)*(1.13-.72*faces);
		cover*=edge*(.746+.538*billow);
	}else{
		cover*=exp2(-8.04*profile.x*profile.x-2.9*profile.y*profile.y);
		rgb+=vec3(.36,.46,.74)*drift.z;
	}
	ALBEDO=rgb;
	ALPHA=storm.a*meet*cover*smoothstep(.69,2.17,length(VERTEX));
}
