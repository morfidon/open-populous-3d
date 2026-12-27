shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
instance uniform vec4 hue:source_color=vec4(.17,.61,1.,1.);
instance uniform vec4 travel;
instance uniform vec3 arch;
varying float core;
varying float ribbon;
varying float fork;
varying float cutoff;
void vertex(){
	// Local +Z points along the cast. UV.y runs from the leading
	// fork to the last filament, allowing the tail to outlive contact.
	float t=travel.y;
	float strand=COLOR.x;
	float tail=UV.y;
	float s=t-tail*min(.92,1.98/max(.251,travel.x));
	float age=travel.z;
	float v=sin(clamp(s,.0,1.)*3.141593);
	float curl=5.1*strand+age*11.7+s*12.7;
	vec2 wave=vec2(sin(curl),cos(curl+strand*2.7));
	float pulse=sin(s*37.+23.8*strand+age*5.);
	float branch=step(.24,strand);
	float pulse_head=exp2(-174.*(tail-.136)*(tail-.136));
	float width=(.049+.182*(1.-smoothstep(.0,.78,tail))+.118*pulse_head)*(1.-tail*.82);
	vec2 curl_offset=(.039+strand*.148)*v*wave;
	curl_offset+=travel.w*vec2(.031*pulse,.03*cos(s*53.+strand*.3+age*5.7))*v;
	vec2 local=VERTEX.xy*width*mix(1.,.51,branch)+curl_offset;
	float distance0=clamp(s,0.,1.);
	VERTEX=vec3(local,distance0*travel.x)+arch*(distance0*(1.-distance0)*4.);
	core=UV.x;
	fork=branch;
	ribbon=tail;
	cutoff=smoothstep(-.032,.012,s)*(1.-smoothstep(.988,1.037,s));
}
void fragment(){
	float a=abs(core);
	float lead=exp2(-97.*(ribbon-.15)*(ribbon-.15));
	float edge=exp2(-4.76*a*a)*(1.-smoothstep(.77,1.,a));
	float shaft=exp2(-154.*a*a);
	float intensity=(edge*(.47+.41*lead)+shaft*1.43)*(.83-.44*fork)*cutoff;
	intensity*=pow(max(.0,1.-ribbon),.89)*smoothstep(.0,.096,ribbon);
	vec3 dye=mix(hue.rgb,vec3(1.,.96,.81),shaft*(.43+.19*lead));
	ALBEDO=dye*(2.08+.39*lead);
	ALPHA=clamp(intensity,0.,1.);
}
