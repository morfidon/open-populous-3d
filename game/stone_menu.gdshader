shader_type canvas_item;
render_mode unshaded;
uniform sampler2D art: source_color, filter_linear, repeat_disable;

// The two game menu paintings supply the lit and unlit carving.
// Only the stone is sampled. The island remains the live 3D scene.
uniform sampler2D tablet: source_color, filter_linear, repeat_disable;
uniform sampler2D profile: filter_linear, repeat_disable;
uniform vec4 top_rows = vec4(1.,0.,0.,0.);
uniform vec3 foot_rows = vec3(0.);
uniform int page = 0;
uniform float disabled_hint = 0.;
uniform vec2 press = vec2(-1.,0.);
const vec2 source_size=vec2(1672.,941.);
const vec2 alt_size=vec2(1671.,941.);

float reflect_strip(float x) { return 1.-abs(2.*fract(x*.5)-1.); }
float text_pick(vec3 c) {
	return smoothstep(.20,.62,c.r)*smoothstep(.033,.29,c.r-c.b);
}
vec3 plain_stone( vec2 uv, float tag) {
	float x=137.+38.*reflect_strip(uv.x*6.8 + tag + .08*sin(uv.y*13.+uv.x*28.));
	float y=398.+54.*uv.y;
	vec3 grain=texture(art, vec2(x,y)/source_size).rgb;
	vec3 grain2=texture(art, vec2(456.+31.*reflect_strip(uv.x*9.4-uv.y*.37),y)/source_size).rgb;
	return mix(grain,grain2,.39)*(.87+.16*uv.y);
}
// Protect the original sculpted serif relief while sliding the two
// turquoise arrows and the inset behind each row's own mask.
vec3 light_slot( vec3 base, vec2 p, vec4 bounds, float amt, bool replace, float tag) {
	vec2 extent=bounds.zw-bounds.xy;
	vec2 s=(p-bounds.xy)/extent;
	if (max(abs(s.x-.5),abs(s.y-.5))>.5) return base;
	vec2 edge=min(s,1.-s)*extent;
	float cut=min(min(edge.x,edge.y),edge.x+edge.y-16.);
	float inside=smoothstep(-.05,1.15,cut);
	if (replace) {
		float wi=step(58.,edge.x);
		float core=inside*smoothstep(0.,2.8,edge.y);
		base=mix(base,plain_stone(s,tag),wi*core);
	}
	if(amt<=.001) return base;
	// Follow the chiselled edge and build an unlettered turquoise centre
	// from both side shoulders. Preserve the intact top and bottom lips.
	float source_x=86.+s.x*470.;
	float source_y=300.5+s.y*74.;
	vec3 rim_tex=texture(art,vec2(source_x,source_y)/source_size).rgb;
	vec3 face1=texture(art,vec2(152.+38.*reflect_strip(s.x*6.2+tag+s.y*.34),source_y)/source_size).rgb;
	vec3 face2=texture(art,vec2(470.+26.*reflect_strip(s.x*8.6-tag),source_y)/source_size).rgb;
	float blend=smoothstep(.145,.213,s.x)*(1.-smoothstep(.793,.877,s.x));
	float vertical=smoothstep(3.,10.,edge.y);
	vec3 enamel=mix(rim_tex,mix(face1,face2,.42+.14*sin(16.*s.x)),blend*vertical);
	enamel*=.96+.06*vertical;
	float txt=replace ? 0. : text_pick(base);
	if(!replace && txt<.95 && edge.x>62.) {
		vec3 above=texture(art,(p-vec2(1.2,3.8))/source_size).rgb;
		vec3 beside=texture(art,(p-vec2(0.,-1.3))/source_size).rgb;
		float emboss=max(text_pick(above),text_pick(beside)*.36);
		enamel*=1.-.73*emboss;
	}
	return mix(base,enamel,amt*inside*(1.-txt));
}
void fragment() {
	vec2 p=UV*source_size;
	float edge=texture(profile,vec2(.5,UV.y)).r-p.x;
	if(p.y<64. && p.x>=320. && p.x<=515.){
		float roof=mix(46.,36.,clamp((p.x-363.)/27.,0.,1.))+.183*max(0.,p.x-390.);
		float rise=min((p.x-350.)*.5,(486.-p.x)*.91);
		edge=max(edge,min(rise,p.y-roof-.55));
	}
	float width=clamp(fwidth(edge)*.67,.54,1.96);
	float rim=smoothstep(-width,width,edge);
	float shadow=.40*(1.-smoothstep(-1.,18.,-edge));
	vec3 c=texture(TEXTURE,UV).rgb;
	bool custom=page!=0;
	float y=p.y;
	float i=-1.;
	// The dark Campaign well and the selected Settings well are painted
	// at their own exact sizes on the alternate sheet.
	if(y>=291. && y<385. && p.x>77. && p.x<566.) {
		i=0.;
		vec3 dim=texture(tablet,p/alt_size).rgb;
		if(custom) c=light_slot(dim,p,vec4(85.,298.,558.,376.),top_rows.x,true,0.);
		else c=mix(dim,c,top_rows.x);
	} else if(y>=388. && y<464.) {
		i=1.;
		c=light_slot(c,p,vec4(97.,393.,545.,457.),top_rows.y,custom,1.);
	} else if(y>=466. && y<539.) {
		i=2.;
		if(custom) c=light_slot(c,p,vec4(100.,469.,532.,535.),0.,true,2.);
		else if(p.x>184. && p.x<464.) {
			float lit=text_pick(c);
			c=mix(c,vec3(.61,.53,.42)*c.r,lit*(.72+disabled_hint*.15));
		}
	} else if(y>=541. && y<617.) {
		i=3.;
		c=light_slot(c,p,vec4(104.,545.,523.,610.),top_rows.w,custom,3.);
	} else if(y>=619. && y<691.) {
		i=4.;
		c=light_slot(c,p,vec4(107.,624.,523.,685.),foot_rows.x,custom,4.);
	} else if(y>=692. && y<773. && p.x>94. && p.x<541.) {
		i=5.;
		if(custom) c=light_slot(c,p,vec4(107.,699.,528.,763.),0.,true,5.);
		else c=mix(c,texture(tablet,p/alt_size).rgb,foot_rows.y);
	} else if(y>=774. && y<850.) {
		i=6.;
		c=light_slot(c,p,vec4(119.,779.,515.,844.),foot_rows.z,custom,6.);
	}
	if(press.x>=0. && abs(i-press.x)<.45 && p.x>=110. && p.x<=526.) c*=1.-.16*press.y;
	float alpha=rim+shadow*(1.-rim);
	COLOR=vec4(mix(vec3(.052,.031,.023),c,rim/max(.001,alpha)),alpha);
}
