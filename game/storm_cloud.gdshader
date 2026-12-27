shader_type spatial;
// The inside of a storm cloud, right in front of the lens: it opens from the middle.
render_mode unshaded,cull_disabled,depth_draw_never,depth_test_disabled,shadows_disabled,fog_disabled,skip_vertex_transform;
uniform sampler2D currents:filter_linear_mipmap,repeat_enable;
uniform float amount=0.;
uniform float rush=0.;
uniform float flash=0.;
uniform vec3 tint=vec3(.006,.010,.018);
void vertex(){POSITION=vec4(VERTEX.xy*2.,1.,1.);}
void fragment(){
	vec2 q=(UV-.5)*vec2(VIEWPORT_SIZE.x/VIEWPORT_SIZE.y,1.);
	float r=length(q);
	float thick=0.;
	// Two layers that come towards the lens and go past it.
	for(int i=0;i<2;i++){
		float k=fract(rush+float(i)*.5);
		vec2 s=q*mix(.62,.16,k)+float(i)*.37+.05*rush;
		float n=texture(currents,s).r*.6+texture(currents,s*2.3+.2).b*.4;
		thick+=n*sin(k*3.1416);
	}
	float open=smoothstep(1.-amount-.18,1.-amount+.5,.55*r+thick*.62);
	open=mix(open,1.,smoothstep(.86,1.,amount));
	ALBEDO=mix(tint,vec3(.075,.10,.14),thick*thick*.7*(1.15-amount))+vec3(.55,.66,.85)*flash*thick*thick*.75;
	ALPHA=clamp(open,0.,1.)*step(.001,amount);
}
