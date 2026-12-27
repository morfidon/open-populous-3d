shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 tint : source_color;
void vertex(){
	vec4 focus=MODELVIEW_MATRIX[3];
	POSITION=PROJECTION_MATRIX*vec4(focus.xyz+vec3(VERTEX.xy,.0),1.);
}
void fragment(){
	vec2 v=UV-.5;
	float r=length(v);
	float transition=max(fwidth(r),.001);
	float pearl=1.-smoothstep(.102-transition,.106+transition,r);
	float arc=(1.-smoothstep(.002,.011+transition,abs(r-.141)))*.32;
	float aura=exp(-r*r*22.)*(1.-smoothstep(.32,.49,r));
	float glint=1.-smoothstep(.012,.068,length(v+vec2(.025,.034)));
	float scatter=1.-smoothstep(.029,.121,r);
	ALBEDO=tint*(1.08+1.23*scatter)+vec3(1.,.876,.63)*(glint*1.52+scatter*.35);
	ALPHA=clamp(pearl+arc+aura*.55,.0,1.);
}
