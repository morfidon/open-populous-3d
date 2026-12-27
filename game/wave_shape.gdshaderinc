uniform float reach;
// A travelling bend precedes each plunge. The breaker shoals on the
// shelf. The shoulder starts folding before the middle so the lip rolls
// along the front. z = lateral setback. w = proportion above dry ground.
vec4 roll(float x,float tm,float bed){
	float sand=smoothstep(-.19,.85,bed);
	float coast=smoothstep(-.38,4.52,reach);
	float inland=max(.72*sand,coast*(.817+.183*sand));
	float k=x/breadth;
	float slant=.3*sin(.709*x-tm*1.52+variant);
	float lobe=sin(x*1.38+variant*.53-tm*3.47);
	float wind=sin(x*.83+tm*2.17);
	// The shoreward edge rolls first, collapses and is overtaken by
	// the next crest. A common phase across the central span keeps
	// the air pocket open between the opposite breaking shoulders.
	float wave=tm*3.46-.633*x+variant*.29+.49*wind;
	float drop=.5+.5*sin(wave);
	float breakage=smoothstep(.13,.96,drop);
	float height=3.37-2.37*inland+.229*wind+.163*lobe+.074*sin(2.94*x+tm*3.95);
	breakage=mix(breakage,.796+.161*wind,inland);
	height*=1.-(.173+.274*inland)*breakage*breakage;
	float crown=3.82-1.42*inland-.71*coast+.175*wind;
	height=min(height,max(.461+.163*wind,crown-max(.0,bed)));
	height*=smoothstep(.0,1.09,tm)*smoothstep(.13,1.73,left);
	height*=1.-smoothstep(.3+.23*inland,1.04+.037*inland,abs(k));
	float depth=(.065+.935*breakage)*smoothstep(.24,1.31,tm);
	float skew=-1.263*k*k+.49*k+slant-.21*lobe;
	skew+=inland*(.46*k*k+.33*wind-.74*max(.0,bed-.591));
	return vec4(height,depth,skew,inland);
}
vec2 cubic(vec2 a,vec2 b,vec2 c,vec2 d,float k){
	float l=1.-k;
	return a*l*l*l+3.*l*k*(b*l+c*k)+d*k*k*k;
}
vec2 curl_point(vec4 motion){
	float c=motion.y;
	return vec2(1.092+1.041*c,motion.x*(.857-.839*c));
}

// Spray is emitted from different positions along the same arch as
// the water mesh, including the fast front of the plunging tongue.
vec2 crest_point(vec4 m,float k){
	vec2 lip=curl_point(m);
	vec2 start=vec2(-.481+.21*m.y,m.x);
	return cubic(start,vec2(.92,m.x*1.037),lip+vec2(.486,.277+m.x*.626*m.y),lip,k);
}
