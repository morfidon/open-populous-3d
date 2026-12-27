shader_type spatial;
// A burning stone on its arc, with the fire and the smoke it leaves behind.
// UV.y: 0 at the stone, 1 at the end of the trail.
render_mode unshaded,blend_premul_alpha,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled,skip_vertex_transform;
uniform vec3 from;
uniform vec3 to;
uniform float high=8.;
uniform float age=0.;      // 0..1 on its way
uniform float tail=.34;
uniform float size=.2;
uniform sampler2D currents:filter_linear_mipmap,repeat_enable;
uniform float seed=0.;
varying float back;
vec3 path(float s){
	vec3 a=normalize(from);vec3 b=normalize(to);
	float w=acos(clamp(dot(a,b),-1.,1.));
	vec3 u=(a*sin((1.-s)*w)+b*sin(s*w))/max(.0001,sin(w));
	return u*(mix(length(from),length(to),s)+high*4.*s*(1.-s));
}
void vertex(){
	back=UV.y;
	float s=age-UV.y*tail;
	float real=clamp(s,0.,1.);
	vec3 p=path(real);
	vec3 d=normalize(path(real+.01)-path(real-.01));
	vec3 across=normalize(cross(d,p-CAMERA_POSITION_WORLD));
	float w=size*(.75+2.6*UV.y)*step(0.,s)*step(s,1.);
	w=max(w,length(p-CAMERA_POSITION_WORLD)*.0028*step(.0001,w));
	p+=d*size*1.2*(1.-smoothstep(0.,.03,UV.y));
	POSITION=PROJECTION_MATRIX*(VIEW_MATRIX*vec4(p+across*(UV.x*2.-1.)*w,1.));
}
void fragment(){
	float x=abs(UV.x*2.-1.);
	float n=texture(currents,vec2(UV.x*.3+seed,back*1.1-age*1.6+seed)).r;
	float soft=(1.-smoothstep(.15,1.,x+.45*(n-.5)));
	float hot=exp(-back*8.);
	float head=(1.-smoothstep(.0,.06,back))*(1.-smoothstep(.2,.95,x));
	vec3 fire=mix(vec3(1.,.20,.03),vec3(1.,.74,.34),hot*soft)*soft*hot*2.6+vec3(1.,.85,.6)*head*3.;
	float smoke=soft*smoothstep(.05,.25,back)*(1.-smoothstep(.45,1.,back))*.55*(.4+n);
	ALBEDO=fire+vec3(.05,.042,.045)*smoke+vec3(.35,.10,.03)*smoke*exp(-back*5.);
	ALPHA=clamp(smoke+head,0.,1.);
}
