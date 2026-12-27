shader_type spatial;
render_mode unshaded, shadows_disabled;
instance uniform vec2 stone;
varying vec3 local;
varying float entry;
mat2 turn(float t){
	float a=sin(t), b=cos(t);
	return mat2(vec2(b,a),vec2(-a,b));
}
void vertex(){
	vec3 p=VERTEX;
	float t=stone.x;
	float seed=stone.y;
	local=p/.164;
	float bent=sin(9.4*local.x+3.4*local.z+seed)*sin(2.3*local.z-6.8*local.y-.33*seed);
	float nick=.84+.18*bent+.079*sin(seed+5.23*local.y);
	p*=nick;
	p.xz=turn(t*6.92+seed)*p.xz;
	p.xy=turn(t*4.87+seed*.73)*p.xy;
	entry=smoothstep(.0,.083,t);
	VERTEX=p*max(.001,entry);
}
void fragment(){
	vec3 n=normalize(local);
	float gate=sin(n.x*5.47+n.y*2.7+stone.y);
	float basin=sin(n.z*5.4-n.y*4.11+gate*1.35);
	float vein=abs(gate*.46+basin*.58);
	float width=clamp(.65*fwidth(vein),.014,.21);
	float crack=1.-smoothstep(.061,.144+width,vein);
	float glow=1.-smoothstep(.034,.49,vein);
	vec3 black=vec3(.113,.041,.018)*(.67+.39*basin);
	float heat=.58+.24*sin(stone.x*14.+basin)+.17*entry;
	ALBEDO=black+heat*(glow*vec3(2.22,.187,.008)+crack*vec3(3.76,1.58,.173));
}
