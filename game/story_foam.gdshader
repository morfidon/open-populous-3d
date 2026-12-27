shader_type spatial;
render_mode blend_mix,cull_disabled,depth_draw_never,shadows_disabled,diffuse_lambert,specular_disabled;
// Water worked white round something heavy that drifts along +x of this sheet:
// a collar where it meets the logs, a cushion before the bow, two lines and a
// broken trail behind. UV is in metres round the middle.
uniform vec2 half_size=vec2(1.42,.98);
uniform float now=0.;
uniform float power=1.;
uniform float swell[40];         // the water under her, 8 points long, 5 wide
global uniform vec4 bounce;
varying vec2 m;
float hash(vec2 p){vec3 z=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));z+=dot(z,z.yzx+33.33);return fract((z.x+z.y)*z.z);}
float noise(vec2 q){vec2 i=floor(q);vec2 f=fract(q);f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);}
float lie(vec2 q){ivec2 i=ivec2(clamp(floor(q),vec2(0.),vec2(6.,3.)));vec2 f=q-vec2(i);int k=i.y*8+i.x;
	f=f*f*(3.-2.*f);
	return mix(mix(swell[k],swell[k+1],f.x),mix(swell[k+8],swell[k+9],f.x),f.y);}
void vertex(){m=UV;VERTEX.y=lie(CUSTOM0.xy);}
void fragment(){
	vec2 flow=m+vec2(now*.62,.0);
	float a=noise(flow*2.3);
	float b=noise(flow*6.1+a*2.);
	float c=noise(flow*15.+b*2.);
	vec2 q=abs(m)-half_size;
	float edge=length(max(q,0.))+min(max(q.x,q.y),0.);
	edge+=.24*(a-.5)+.13*(b-.5)+.045*sin(now*1.9+m.x*2.6+m.y*3.);
	float front=smoothstep(-.2,1.3,m.x);
	float wide=mix(.13,.30,front);
	float collar=(1.-smoothstep(.0,wide,edge))*smoothstep(-.30,-.10,edge);
	float lace=smoothstep(.40,.72,.55*b+.45*c+.24*collar);
	// Thick at the wood, torn into flecks on the way out.
	float cover=collar*mix(lace,1.,.3*collar*collar);
	// The trail: two lines that open slowly, and froth between them.
	float back=-(m.x+half_size.x*.7);
	float gone=smoothstep(.0,.5,back)*(1.-smoothstep(1.2,4.3,back));
	float line=exp(-pow((abs(m.y)-(half_size.y*.88+back*.22)+.10*(a-.5))/(.10+.05*back),2.));
	float froth=smoothstep(.55,.80,.6*b+.4*c+.10*a)*(1.-smoothstep(.55,1.05,abs(m.y)/(half_size.y+back*.18)));
	cover=max(cover,gone*(line*(.25+.75*lace)*.85+froth*.55));
	ALBEDO=vec3(.72,.82,.88)*(.82+.25*c);
	EMISSION=ALBEDO*bounce.rgb*.10;
	ROUGHNESS=1.;
	ALPHA=clamp(cover*1.15,0.,.92)*power;
}
