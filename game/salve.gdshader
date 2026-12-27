shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;
instance uniform float reach;
uniform bool quiet=false;
void vertex() {
	// Keep the glint on the carved flower without inheriting the staff's roll.
	float scale=length(MODEL_MATRIX[0].xyz);
	vec4 centre=VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz,1.);
	centre.z+=.072*scale;
	centre.xy+=VERTEX.xy*scale*(.342+.658*reach)*(quiet?.56:1.);
	POSITION=PROJECTION_MATRIX*centre;
}
void fragment() {
	vec2 p=2.*UV-1.;
	float d=length(p);
	vec2 axes=abs(p);
	float star=exp(-19.*min(axes.x,axes.y)-4.*d);
	float halo=pow(max(0.,1.-d),3.7);
	float shine=exp(-d*d*69.);
	vec3 light=mix(vec3(.075,.931,.46),vec3(.976,.99,.602),shine);
	ALBEDO=light*(.893+reach*2.7);
	if(quiet){
		light=mix(vec3(.50,.62,.13),vec3(1.,.84,.42),shine);
		ALBEDO=light*(.50+reach*.80);
		star*=.35;
	}
	ALPHA=(halo*.532+shine*.62+star*.603*reach)*(.238+.762*reach)*(1.-smoothstep(.81,1.,d));
}
