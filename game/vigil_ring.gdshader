shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
// The circle around a kneeling stone. It is carved into the live ground, so
// it follows every bank, and a band of runes lights up as people pray.
global uniform float tide_radius;
#include "res://tidefield.gdshaderinc"
uniform sampler2D field : filter_linear,repeat_enable;
// Winter lays a blanket over the ground. The circle is trodden into the top of it.
uniform float snow=0.;
instance uniform vec4 paint=vec4(1.,.7,.3,0.);
// x outer radius, y share filled, z people kneeling 0..1, w clock
instance uniform vec4 state=vec4(2.,0.,0.,0.);
varying vec2 delta;
varying float grade;
varying float tilt;
void vertex(){
	vec3 center=MODEL_MATRIX[3].xyz;
	vec3 normal=normalize(center);
	vec2 p=vec2(atan(normal.x,normal.z),-asin(clamp(normal.y,-1.,1.)))*tide_radius;
	vec2 q=floor(p*2.)*.5+VERTEX.xz;
	vec2 uv=q/vec2(256.,128.)+.5+.5/vec2(512.,256.);
	float h=textureLod(field,uv,0.).r;
	vec2 ll=q/tide_radius;
	vec3 u=vec3(sin(ll.x)*cos(ll.y),-sin(ll.y),cos(ll.x)*cos(ll.y));
	delta=q-p;
	delta.x*=max(.44,cos(ll.y));
	vec2 dx=vec2(1./512.,0.);
	vec2 dy=vec2(0.,1./256.);
	grade=length(vec2(textureLod(field,uv+dx,0.).r-textureLod(field,uv-dx,0.).r,textureLod(field,uv+dy,0.).r-textureLod(field,uv-dy,0.).r));
	tilt=abs(max(h,0.)-(length(center)-tide_radius));
	POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(u*(tide_radius+max(h,0.)+.032+snow*.045),1.);
}
float hash(float n){return fract(sin(n*127.1)*43758.5453);}
float stroke(vec2 p,vec2 a,vec2 b){
	vec2 pa=p-a;vec2 ba=b-a;
	return length(pa-ba*clamp(dot(pa,ba)/dot(ba,ba),0.,1.));
}
float line(float d,float w,float px){return 1.-smoothstep(w-px*.6,w+px*.9,d);}
void fragment(){
	float r=length(delta);
	float px=clamp(fwidth(r),.002,.12);
	float R=state.x;
	float turn=atan(delta.y,delta.x)/TAU+.5;
	float outer=line(abs(r-R*1.02),.020,px);
	// The great ring of the last duel is a narrow band of many small signs.
	float big=smoothstep(6.,8.,R);
	float low=mix(.76,.905,big);
	float inner=line(abs(r-R*low),mix(.014,.030,big),px);
	// Sixteen cut signs. Each is three strokes chosen by its number.
	float cells=big>.5?48.:14.;
	float id=floor(turn*cells);
	vec2 c=vec2((fract(turn*cells)-.5)*TAU*R*mix(.9,.962,big)/cells,r-R*mix(.9,.962,big));
	float s=R*mix(.078,.032,big);
	vec2 g=c/s;
	float a=hash(id+3.);float b=hash(id+11.);float e=hash(id+23.);
	float d=stroke(g,vec2(-.7+a,-1.),vec2(.7-a*1.2,1.));
	d=min(d,stroke(g,vec2(-.8,b*1.6-.8),vec2(.8,e*1.6-.8)));
	if(a>.4)d=min(d,abs(length(g-vec2(0.,.5-b))-.42));
	float rune=line(d*s,.024,px)*step(abs(c.y),s*1.4);
	float lit=smoothstep(-.02,.02,state.y-(id+.5)/cells);
	// The next sign breathes while it is being filled.
	float edge=1.-smoothstep(0.,1.2/cells,abs(state.y-(id+.5)/cells));
	float breath=.5+.5*sin(state.w*4.2+id);
	float prayer=state.z*edge*breath*.75;
	float sweep=exp2(-90.*pow(fract(turn-state.w*.045)-.5,2.))*state.z*.35;
	float ink=rune*(.34+lit*.66+prayer*.5)+outer*(.42+.4*state.z+.2*lit)+inner*(.28+.3*state.z+.3*lit);
	// Worn stone let into the turf, dark enough to hold the light above it.
	float band=smoothstep(R*(low-.04),R*(low+.01),r)*(1.-smoothstep(R*1.01,R*1.06,r));
	float worn=.52+.16*hash(id+31.);
	float halo=exp2(-9.*pow((r-R*.89)/(R*.2),2.))*lit*(.34+.12*breath)*(1.-.6*big);
	float hearth=exp2(-5.*pow(r/R,2.))*(1.-smoothstep(R*.6,R*1.02,r))*(.10*state.z+.20*state.y*state.y)*(1.-.88*big);
	float reach=max(1.,R*.4);
	float fade=(1.-smoothstep(.36*reach,.86*reach,tilt))*(1.-smoothstep(.45,1.1,grade)*.7);
	float glow=clamp(ink+halo+hearth+sweep*.6*band,0.,1.);
	vec3 bright=mix(paint.rgb,vec3(1.,.95,.84),.30*rune*lit)*(1.05+.75*lit*rune+.4*prayer);
	vec3 stone=vec3(.055,.044,.038);
	float base=band*worn*(.55+.45*max(state.z,state.y))*(1.+.45*snow);
	float a_out=clamp(glow+base*(1.-glow),0.,.97);
	ALBEDO=(bright*glow+stone*base*(1.-glow))/max(a_out,.001);
	ALPHA=a_out*fade*paint.a;
}
