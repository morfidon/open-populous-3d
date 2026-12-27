shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

global uniform float tide_radius;
uniform sampler2D field : filter_nearest, repeat_enable;
varying vec4 mark;
float terrain(ivec2 q) {
	return texelFetch(field,ivec2((q.x+512)%512,clamp(q.y,0,255)),0).r;
}
void vertex() {
	mark=INSTANCE_CUSTOM;
	if(mark.g>.75) {
		vec4 centre=VIEW_MATRIX*MODEL_MATRIX[3];
		centre.xy+=vec2(VERTEX.x,-VERTEX.z)*vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz));
		POSITION=PROJECTION_MATRIX*centre;
	}else{
		vec3 n=normalize((MODEL_MATRIX*vec4(VERTEX,1.)).xyz);
		vec2 ll=vec2(atan(n.x,n.z),-asin(clamp(n.y,-1.,1.)))*(2.*tide_radius);
		ivec2 cell=ivec2(floor(ll))+ivec2(256,128);
		vec2 uv=fract(ll);
		float a=terrain(cell+ivec2(1,0));
		float b=terrain(cell+ivec2(0,1));
		bool second=uv.x+uv.y>1.;
		float c=terrain(second?cell+ivec2(1):cell);
		float h=second?c+(b-c)*(1.-uv.x)+(a-c)*(1.-uv.y):c+(a-c)*uv.x+(b-c)*uv.y;
		float slope=length(vec2(a,b)-c)*2.;
		float cap=mark.a*.033*smoothstep(.04,.55,h)*(1.-smoothstep(.2,.82,slope));
		POSITION=PROJECTION_MATRIX*VIEW_MATRIX*vec4(n*(tide_radius+max(h,0.)+cap+.009),1.);
	}
}
void fragment() {
	vec2 q=UV*2.-1.;
	float fog=step(.75,mark.g);
	float swirl=sin(q.x*5.+q.y*2.+mark.b*5.)*sin(q.y*7.-q.x*3.+mark.b*2.);
	if(mark.g>1.5) {
		// An eye that gives the light back: a small warm point in a faint ring.
		float d=dot(q,q);
		float core=1.-smoothstep(.03,.24,d);
		ALBEDO=vec3(1.45,.93,.31);
		ALPHA=mark.r*max(core,.17*(1.-smoothstep(.0,.95,d)));
	}else{
		float r=dot(q,q)*(1.+fog*.29*swirl);
		float profile=1.-smoothstep(.0,.95,r);
		ALBEDO=mix(vec3(.006,.006,.009),vec3(.73,.806,.897),fog);
		ALPHA=mark.r*profile*profile;
	}
}
