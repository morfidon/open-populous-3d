shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;
// A small wet shoe on dry sand: ball, waist and heel.
uniform float wet=1.;
uniform float sheen=.5;
varying float age;
void vertex(){age=INSTANCE_CUSTOM.x;}
void fragment(){
	vec2 p=(UV-.5)*vec2(1.,2.1);
	float sole=length((p-vec2(.02,-.36))/vec2(.33,.5))-1.;
	float heel=length((p-vec2(-.02,.62))/vec2(.24,.27))-1.;
	float waist=max(abs(p.x)-.17,abs(p.y-.2)-.4)*3.;
	float d=min(min(sole,heel),waist);
	float body=1.-smoothstep(-.16,.12,d);
	float rim=(1.-smoothstep(.0,.3,abs(d-.12)))*.3;
	ALBEDO=mix(vec3(.07,.05,.032),vec3(.03,.026,.022),body);
	ROUGHNESS=mix(.9,.22,body*wet);
	SPECULAR=sheen;
	ALPHA=clamp(body*.8+rim,.0,1.)*age;
}
