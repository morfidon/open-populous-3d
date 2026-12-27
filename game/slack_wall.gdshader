shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, blend_mix, specular_schlick_ggx, shadows_disabled;
// The sea, standing. A round wall of water follows the ground it rose from.
// UV.x runs around it, UV.y from the foot to the crest.
global uniform float tide_radius;
uniform sampler2D field : filter_linear,repeat_enable;
uniform vec2 centre;
uniform float span=12.5;
uniform float tall=3.4;
uniform float rise=0.;
uniform float clock=0.;
uniform float break_out=0.;
varying float up_t;
varying vec3 flow;
float hash(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float noise(vec2 x){vec2 i=floor(x);vec2 f=fract(x);f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
float ring_noise(float a,float y,float n){return mix(noise(vec2(a*n,y)),noise(vec2((a-1.)*n,y)),smoothstep(.9,1.,a));}
float bed(vec2 q){return textureLod(field,q/vec2(256.,128.)+.5+.5/vec2(512.,256.),0.).r;}
void vertex(){
	float a=UV.x*TAU;
	float scale0=1./max(.44,cos(centre.y/tide_radius));
	float swell=ring_noise(UV.x,clock*.21,11.)-.5;
	float r=span+swell*.5+break_out*9.-.55*UV.y*UV.y*(1.-break_out)+break_out*UV.y*2.4;
	vec2 q=centre+vec2(cos(a)*scale0,sin(a))*r;
	float ground=max(bed(q),0.);
	float crest=(.78+.44*ring_noise(UV.x,clock*.33+7.,23.))*tall*rise*(1.-break_out*.93);
	float h=ground-.25+UV.y*crest;
	vec2 ll=q/tide_radius;
	vec3 u=vec3(sin(ll.x)*cos(ll.y),-sin(ll.y),cos(ll.x)*cos(ll.y));
	vec3 pos=u*(tide_radius+h);
	up_t=UV.y;
	flow=vec3(UV.x,UV.y*crest,crest);
	VERTEX=(inverse(MODEL_MATRIX)*vec4(pos,1.)).xyz;
	vec2 c=centre/tide_radius;
	vec3 mid=vec3(sin(c.x)*cos(c.y),-sin(c.y),cos(c.x)*cos(c.y));
	vec3 out_dir=normalize(u-mid*dot(u,mid));
	NORMAL=normalize((inverse(MODEL_MATRIX)*vec4(out_dir,0.)).xyz);
}
void fragment(){
	float a=flow.x;
	float y=flow.y;
	float n1=ring_noise(a,y*1.3-clock*1.15,46.);
	float n2=ring_noise(a,y*2.9-clock*2.1+9.,104.);
	float n3=ring_noise(a,y*.45+clock*.25,17.);
	float lace=pow(1.-abs(n1*2.-1.),3.)*.27+pow(1.-abs(n2*2.-1.),4.)*.2;
	float crest=smoothstep(.72+.12*n1,.99,up_t+.12*(n2-.5));
	float foot=1.-smoothstep(0.,.5+.4*n2,y);
	float facing=clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.,1.);
	float edge=pow(1.-facing,2.);
	vec3 deep=vec3(.004,.085,.135);
	vec3 mid=vec3(.012,.36,.43);
	vec3 bright=vec3(.20,.80,.76);
	vec3 c=mix(deep,mid,smoothstep(0.,.75,up_t+.25*(n3-.5)));
	c=mix(c,bright,smoothstep(.45,1.,up_t)*.45+.25*n1*up_t);
	float foam=clamp(lace*(.35+.5*up_t)+crest*.65+foot*.8*n1+break_out*.5*n1,0.,1.);
	ALBEDO=mix(c,vec3(.93,.98,.97),foam);
	EMISSION=c*(.12+.16*up_t)+vec3(.55,.8,.78)*foam*.05;
	ROUGHNESS=mix(.12,.75,foam);
	SPECULAR=.55;
	NORMAL=normalize(NORMAL+(vec3(n1-.5,n2-.5,0.))*.5*(1.-foam));
	if(!FRONT_FACING)NORMAL=-NORMAL;
	float top=1.-smoothstep(.93+.06*n2,1.,up_t);
	ALPHA=clamp(mix(.62,.95,max(foam,edge*.8))*top,0.,1.)*smoothstep(0.,.12,rise)*(1.-smoothstep(.55,1.,break_out));
}
