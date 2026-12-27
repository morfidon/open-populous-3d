shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, skip_vertex_transform, shadows_disabled, fog_disabled;
// A thrown line of light. NORMAL carries the tangent, UV.x the way along it.
uniform float grown=0.;
uniform float gain=1.;
uniform float width=.16;
uniform vec3 tint:source_color=vec3(1.,.62,.2);
varying float along;
void vertex(){
	vec3 v=(VIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	vec3 d=mat3(VIEW_MATRIX)*NORMAL;
	vec3 s=normalize(cross(d,normalize(-v)));
	v+=s*UV.y*max(width,-v.z*.006);
	along=UV.x;
	VERTEX=v;
}
void fragment(){
	float r=UV.y*UV.y;
	float body=exp2(-34.*r)*1.5+.24*exp2(-5.*r)*(1.-r);
	float head=exp2(-420.*(along-grown)*(along-grown))*(1.-smoothstep(.98,1.,grown));
	float shown=1.-smoothstep(grown-.004,grown+.004,along);
	float wave=.82+.18*sin(along*60.-TIME*5.);
	vec3 c=mix(tint,vec3(1.,.93,.78),.55*exp2(-60.*r));
	ALBEDO=c*(body*shown*wave+head*exp2(-9.*r)*3.)*gain;
}
