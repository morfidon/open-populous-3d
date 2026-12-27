shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_add, skip_vertex_transform;

// Flight through air, in world space. The four wakes are attached to the
// moving primaries, not the bird's origin. The three contact arcs remain
// at the struck point while both wings sweep past and up.
uniform vec3 first_left;
uniform vec3 first_right;
uniform vec3 inner_left;
uniform vec3 inner_right;
uniform vec3 beak;
uniform vec3 back;
uniform vec3 right_axis;
uniform vec3 contact_at;
uniform vec3 strike_along;
uniform vec3 strike_up;
uniform float surge;
uniform float clock;
uniform float strike;
uniform float life;
varying vec3 light;
varying vec3 path;

void vertex(){
	float id=float(INSTANCE_ID);
	float side=VERTEX.x*2.;
	vec3 point=vec3(0.);
	vec3 pen=vec3(0.);
	float width=0.;
	light=vec3(0.);
	path=vec3(side,.0,.0);
	vec3 amber=vec3(1.,.352,.058);
	vec3 ivory=vec3(1.,.889,.492);
	if(id<54.){
		bool primary=id<36.;
		float count=primary ? 18. : 9.;
		float lane=floor(id/count);
		float u=(mod(id,count)+VERTEX.y+.5)/count;
		float hand=mod(lane,2.)<.5 ? -1. : 1.;
		vec3 tip=primary ? (hand<.0 ? first_left : first_right) : (hand<.0 ? inner_left : inner_right);
		float sweep=clock*8.-u*4.25+(primary ? .0 : 1.33);
		float rise=.146+.096*sin(sweep);
		float run=(primary ? 1. : .724)*(.454+1.35*surge);
		vec3 during=-beak*run+back*rise*u+right_axis*hand*(.142+sin(sweep)*.041);
		point=tip+u*during;
		pen=during+back*rise*u;
		width=(primary ? .065 : .033)*(.53+.74*surge)*(.94-.68*u);
		float taper=smoothstep(.0,.118,u)*(1.-smoothstep(.17,1.,u));
		vec3 shade=mix(ivory,amber,smoothstep(.0,.87,u));
		light=shade*taper*(.137+1.19*surge)*(primary ? 1. : .64)*life;
	}else if(id<84.){
		// The three strokes open a few frames apart. They rake up and
		// forward through the shoulders and then dissipate at their tips.
		float rank=floor((id-54.)/10.);
		float u=(mod(id-54.,10.)+VERTEX.y+.5)*.1;
		float t=clamp(strike*2.35-rank*.089,.0,1.);
		float line=u*smoothstep(.0,.35,t);
		vec3 across=normalize(cross(strike_up,strike_along));
		float offset=rank-1.;
		float bend=.124*sin(PI*line);
		vec3 dir=strike_along*(.81-.062*abs(offset))+across*.196+strike_up*.46;
		point=contact_at+dir*(line-.34)+across*offset*(.098+.083*line)+strike_up*(bend+.062*offset);
		pen=dir+strike_up*.124*PI*cos(PI*line);
		width=.084*sin(PI*u);
		float taper=smoothstep(.0,.061,t)*(1.-smoothstep(.098,.77,t));
		light=mix(amber,ivory,.74)*taper*(2.5+.52*line);
	}else{
		// The twist and scale vary by feather. Drift in the same
		// direction as the moving bird after the talons have cleared.
		float k=id-84.;
		float t=clamp((strike-.011*mod(k,4.))*1.56,.0,1.);
		float a=k*2.399963;
		vec3 across=normalize(cross(strike_up,strike_along));
		vec3 scatter=across*cos(a)+strike_along*sin(a);
		vec3 flight=scatter*(.65+.058*mod(k,6.))+strike_along*.68;
		float speed=1.14+.26*mod(k,5.);
		point=contact_at+t*(flight+strike_up*(speed-1.42*t));
		pen=flight+strike_up*(speed-2.84*t);
		float size=.016+.0071*mod(k,4.);
		point+=pen*VERTEX.y*size*2.21;
		width=size;
		path.y=VERTEX.y*2.;
		light=mix(ivory,amber,t)*1.99*smoothstep(.0,.074,t)*(1.-smoothstep(.14,.89,t));
	}
	vec3 vp=(VIEW_MATRIX*vec4(point,1.)).xyz;
	vec2 screen_axis=(VIEW_MATRIX*vec4(pen,.0)).xy;
	vec2 cross_axis=vec2(-screen_axis.y,screen_axis.x)/max(.002,length(screen_axis));
	vp.xy+=cross_axis*side*width;
	VERTEX=vp;
}

void fragment(){
	float r=dot(path.xy,path.xy);
	float edge=1.-smoothstep(.26,1.,r);
	float silk=.342*exp2(-3.33*r)+1.235*exp2(-23.6*r);
	ALBEDO=light*edge*silk;
	ALPHA=1.;
}
