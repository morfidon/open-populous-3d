// The look of every person, shared by the skinned path (team, gear) and any
// instanced crowd path. No textures, no screen reads, one call per stage.
//   vertex:   height=unit_height(MODEL_MATRIX,VERTEX,tall);
//             up_view=unit_up(VIEW_MATRIX,MODEL_MATRIX);
//   fragment: unit_shade(ALBEDO,EMISSION,tex,cloth,mask,NORMAL,VIEW,up_view,
//                        -VERTEX.z,height,bounce,amber_edge,person);
// sun_scatter.gdshaderinc must be included first: it owns sun_color.
// tall:   crown height in world metres (guard .52, navigator .80)
// person: any stable number per person from 0 to 1, or -1 for no variation.

// Equal weight in the eye: linear luminance .22 and .24.
const vec3 UNIT_BLUE=vec3(.016,.165,1.08);
const vec3 UNIT_RED=vec3(1.06,.034,.014);

float unit_height(mat4 model,vec3 v,float full_m){
	vec3 foot=model[3].xyz;
	return dot((model*vec4(v,1.)).xyz-foot,normalize(foot))/full_m;
}
vec3 unit_up(mat4 view,mat4 model){
	return normalize(mat3(view)*normalize(model[3].xyz));
}
float unit_hash(float a){return fract(sin(a*91.17+3.7)*4375.85);}

void unit_shade(inout vec3 albedo,inout vec3 emission,vec3 tex,vec3 cloth,float mask,
		vec3 n,vec3 v,vec3 rise_v,float dist,float rung,vec4 sky,vec4 key,float who){
	// The camera at command range sees a figure forty pixels full_m.
	float far=smoothstep(5.,24.,dist);
	float fold=max(tex.g,tex.b);
	// Close up the weave shows its folds, far away it is one clear patch.
	vec3 tunic=cloth*mix(.05+1.86*fold,.30+1.42*fold,far);
	// Skin, leather and wood lose their black floor and gain warmth.
	vec3 bare=pow(max(tex,vec3(.0)),vec3(.79))*vec3(1.30,1.14,1.);
	if(who>=.0){
		float a=unit_hash(who);
		float b=unit_hash(who+.37);
		float c=unit_hash(who+.71);
		tunic*=.84+.32*a;
		// A little sun or salt in the cloth. The team hue stays in charge.
		tunic=mix(tunic,vec3(dot(tunic,vec3(.21,.72,.07)))*1.35,.13*b);
		float skin=smoothstep(.012,.05,tex.r-tex.b)*smoothstep(1.45,1.9,tex.r/max(.004,tex.g));
		// Four kinds of trousers. Hair is above the line and stays dark.
		float legs=(1.-smoothstep(.014,.045,max(tex.r,max(tex.g,tex.b))))*(1.-smoothstep(.56,.66,rung));
		vec3 weave=b<.3?vec3(.030,.027,.028):(b<.55?vec3(.150,.078,.038):(b<.8?vec3(.235,.170,.098):vec3(.105,.108,.118)));
		bare=mix(bare,weave*1.35,legs);
		bare*=mix(vec3(1.),mix(vec3(.66,.62,.60),vec3(1.62,1.72,1.80),c),skin);
	}
	vec3 body=mix(bare,tunic,mask*.96);
	// Dark boots, bright shoulders: the figure separates from sunlit grass
	// at the foot and from shaded ground at the head.
	body*=mix(.46,1.14,smoothstep(.04,.74,rung));
	// Form first: the side turned from the sun and the turning edges go deeper.
	float key_len=length(key.xyz);
	float lit_side=key_len>.001?.5+.5*dot(n,key.xyz/key_len):.6;
	float form=mix(.58,1.12,smoothstep(.12,.88,lit_side))*mix(.76,1.,smoothstep(.0,.62,dot(n,v)));
	body*=mix(form,mix(1.,form,.45),far);
	albedo=body;
	float face_up=dot(n,rise_v);
	float open_sky=.5+.5*face_up;
	// At dusk the sky turns orange. Cloth takes its brightness, not its hue,
	// or blue goes mauve and red goes brown.
	float level=dot(sky.rgb,vec3(.30,.50,.20));
	vec3 fill=mix(sky.rgb*mix(vec3(1.),vec3(.84,.96,1.16),open_sky),vec3(level*1.12),mask);
	emission=body*fill*(.05+.24*open_sky*open_sky);
	float warm=clamp(sun_color.a,.0,1.);
	// The orange sun eats blue and browns red: the dye answers with its own light.
	// A little green keeps blue from turning mauve in the pink haze.
	vec3 answer=cloth+vec3(.0,.24,.0)*smoothstep(.4,.9,cloth.b-cloth.r);
	emission+=answer*mask*warm*.28*(.45+1.1*fold)*mix(form,1.,.5)*smoothstep(.02,.5,rung);
	emission+=cloth*mask*warm*mix(.35,1.,far)*(.045+.10*open_sky)*(.25+1.5*fold);
	// Wide enough to survive at forty metres, soft enough close up.
	float turn=1.-clamp(dot(n,v),0.,1.);
	float edge=pow(turn,mix(3.4,1.55,far))*mix(.35,mix(.80,.50,mask),far);
	float above=smoothstep(-.18,.82,face_up);
	float sunny=clamp(dot(n,key.xyz)*1.5+key.w*.6,0.,1.);
	vec3 rim=sky.rgb*vec3(.60,.80,1.04)*above*.62+sun_color.rgb*sunny*1.05;
	rim=mix(rim,vec3(dot(rim,vec3(.30,.50,.20)))*.6,mask*warm*.9);
	vec3 carry=.10+.90*sqrt(max(body,vec3(.0)));
	carry=mix(carry,cloth*1.1,mask*.62);
	emission+=edge*rim*carry;
}
