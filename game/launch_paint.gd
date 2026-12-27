extends RefCounted
# The skiff while it is put together. models/skiff_build.glb is the same boat, cut
# along the seams of its planks. CUSTOM0 of every point: the middle of its piece and
# kind+16*number (+.5 on faces that look into the boat), UV2.x how far along the
# piece it lies. The ribs of models/boatyard_kit.glb carry (place along the keel,
# height, kind). Same colours and shaders as the finished boat, with one passage more,
# worn by boats under construction only.
const Yard=preload("res://boatyard.gd")
static var hull_mesh
static var programs={}

const HULL_HEAD="""uniform float keel=1.;
uniform float planks=99.;
uniform float seats=9.;
uniform float rail=9.;
uniform float stem=1.;
uniform float gear=1.;
uniform float swing=0.;
uniform float fan=1.;
uniform float stay=1.;
uniform float haul=1.;
varying float hidden_away;
float settle(float t){t=clamp(t,0.,1.);float a=1.-t;return 1.-a*a*(1.+.35*sin(t*7.));}
vec2 spin(vec2 p,float a){float s=sin(a);float c=cos(a);return vec2(p.x*c+p.y*s,p.y*c-p.x*s);}
"""
# A piece grows out of the hand that holds it a little off the hull, then it is
# pressed home and sits. Nothing lies about before it is needed.
const HULL_BEND="""	vec3 size=vec3(1.94,1.71,2.50);
	float code=floor(CUSTOM0.w);
	float kind=mod(code,16.);
	float number=floor(code/16.);
	inner=fract(CUSTOM0.w)>.25?1.:0.;
	hidden_away=0.;
	if(kind<.5||kind>7.5||(kind>5.5&&kind<6.5)){
		float t=kind<.5?planks-floor(number*.5):(kind>7.5?rail-floor(number*.5):seats-number);
		if(kind<.5)t*=.62;
		float grow=smoothstep(.0,.42,t);
		float home=settle((t-.22)/.78);
		vec3 off=kind<.5?vec3(.02,.05,.17*sign(CUSTOM0.z)):(kind>7.5?vec3(.0,.13,.06*sign(CUSTOM0.z)):vec3(.0,.30,.0));
		if(kind<.5)off=vec3(.02,.045-.10*smoothstep(-.45,-.62,CUSTOM0.y),.15*sign(CUSTOM0.z));
		VERTEX=CUSTOM0.xyz+(VERTEX-CUSTOM0.xyz)*mix(vec3(.05,.35,.35),vec3(1.),grow)+off*(1.-home);
		if(t<=0.)hidden_away=1.;
	}else if(kind>6.5){
		// The carved stem is set on the keel lying ahead, and raised.
		float grow=smoothstep(.0,.30,stem);
		float up=smoothstep(.0,1.,clamp((stem-.18)/.82,0.,1.));
		vec2 foot=vec2(-.79,-.555);
		vec2 q=(VERTEX.xy-foot)*size.xy*mix(.05,1.,grow);
		q=spin(q,-1.12*(1.-up)-.03*sin(up*9.)*(1.-up));
		VERTEX.xy=q/size.xy+foot;
		VERTEX.z*=mix(.05,1.,grow);
		NORMAL.xy=spin(NORMAL.xy,-1.12*(1.-up));
		if(stem<=0.)hidden_away=1.;
	}else if(kind<1.5){if(UV2.x>keel)hidden_away=1.;}
	else{
		vec2 mast=normalize(vec2(.232*1.94,1.71));
		vec2 step0=vec2(-.552,-.47);
		if(kind<3.5){
			if(kind>2.5){
				vec2 p=(VERTEX.xy-vec2(-.528,-.269))*size.xy;
				float a=atan(p.x*mast.y-p.y*mast.x,dot(p,mast));
				p=spin(p,-a*(1.-mix(.045,1.,fan)));
				VERTEX.xy=p/size.xy+vec2(-.528,-.269);
				VERTEX.z=mix(VERTEX.z*.35+.012*sin(a*21.),VERTEX.z,fan);
			}
			vec2 q=spin((VERTEX.xy-step0)*size.xy,swing);
			if(length(q)>gear*3.4)hidden_away=1.;
			VERTEX.xy=q/size.xy+step0;
			NORMAL.xy=spin(NORMAL.xy,swing);
		}else if(kind<4.5){
			// The stay is hauled in from the stem and draws the mast up: always taut
			// between the stem and wherever the masthead is.
			vec2 a=vec2(-.775,-.25);
			vec2 b=vec2(-.335,.60);
			vec2 head=spin((b-step0)*size.xy,swing)/size.xy+step0;
			vec2 along=b-a;
			float u=clamp(dot(VERTEX.xy-a,along)/dot(along,along),0.,1.);
			VERTEX.xy+=mix(a,head,u)-mix(a,b,u);
			if(u>stay||stay<=0.)hidden_away=1.;
		}else if(UV2.x<1.-haul)hidden_away=1.;
	}
	at_local=VERTEX;
	eye_local=(inverse(MODEL_MATRIX)*vec4(MAIN_CAM_INV_VIEW_MATRIX[3].xyz,1.)).xyz;
"""
const HULL_CUT="""	if(hidden_away>.02)discard;
"""
# The boat goes down by the bow while she slides in, and the flat sea of the world
# would lie in the open hull like a floor. Where the eye looks over the rail into her,
# what it sees of her inside lies in front of that water.
const DRY_HEAD="""uniform vec4 sea=vec4(0.,1.,0.,-9.);
varying vec3 at_local;
varying float inner;
varying flat vec3 eye_local;
"""
const DRY_CUT="""	DEPTH=FRAGCOORD.z;
	float under=dot(sea.xyz,at_local)-sea.w;
	float over=dot(sea.xyz,eye_local)-sea.w;
	if(inner>.5 && under<0. && over>0. && PROJECTION_MATRIX[3][3]<.5){
		vec3 seen=mix(at_local,eye_local,under/(under-over));
		float s=clamp((seen.x+.775)/1.70*22.,0.,21.999);
		int i=int(s);
		float t=s-float(i);
		float low=mix(KEELS[i],KEELS[i+1],t);
		float high=mix(RAILS[i],RAILS[i+1],t);
		float f=clamp((seen.y-low)/(high-low),0.,1.);
		float wide=mix(BEAMS[i],BEAMS[i+1],t)*(1.-.82*pow(1.-f,5.));
		if(seen.x>-.80 && seen.x<.925 && seen.y<high+.03 && abs(seen.z)<wide){
			vec4 clip=PROJECTION_MATRIX*(VIEW_MATRIX*(MODEL_MATRIX*vec4(seen,1.)));
			// A little of her own depth stays, or floor and planks would fight for one place.
			DEPTH=max(FRAGCOORD.z,mix(clip.z/clip.w,FRAGCOORD.z,.03));
		}
	}
"""
const FLOOR_BEND="""	inner=1.;
	at_local=VERTEX;
	eye_local=(inverse(MODEL_MATRIX)*vec4(MAIN_CAM_INV_VIEW_MATRIX[3].xyz,1.)).xyz;
"""
const RIB_HEAD="""uniform float raised=3.;
varying vec3 rib_at;
"""
const RIB_BEND="""	rib_at=CUSTOM0.xyz;
	at_local=VERTEX;
	inner=1.;
	eye_local=(inverse(MODEL_MATRIX)*vec4(MAIN_CAM_INV_VIEW_MATRIX[3].xyz,1.)).xyz;
"""
# First the keel along its length, then the frames in pairs from the bow aft,
# each from the keel up, then the two battens that hold their heads.
const RIB_CUT="""	if(rib_at.z<.5){if(rib_at.y>raised)discard;}
	else if(rib_at.z<1.5){if(rib_at.y>((raised-1.)-rib_at.x*.72)/.28)discard;}
	else if(rib_at.y>(raised-2.-rib_at.x*.4)/.6)discard;
"""

static func row(name0:String,from:Array)->String:
	# The stations of the hull lie unevenly; the shader wants them every 77 mm.
	var xs=preload("res://shipwright.gd").XS
	var out=PackedStringArray()
	for i in 23:
		var x=-.775+1.70*i/22.
		var j=0
		while j<xs.size()-2 and x>xs[j+1]:j+=1
		out.append("%.4f"%lerpf(from[j],from[j+1],clampf((x-xs[j])/(xs[j+1]-xs[j]),.0,1.)))
	return "const float "+name0+"[23]=float[]("+",".join(out)+");\n"

static func boot(game):
	if !programs.is_empty():return
	var Ship=preload("res://shipwright.gd")
	var kit=Yard.pieces_of(game,"skiff_build")
	for id in kit:
		if kit[id] is Mesh:hull_mesh=kit[id]
	var dry=row("KEELS",Ship.KEEL)+row("RAILS",Ship.RAIL)+row("BEAMS",Ship.BEAM)+DRY_HEAD
	programs={"hull":patched("res://canvas.gdshader",dry+HULL_HEAD,HULL_BEND,HULL_CUT+DRY_CUT),
		"floor":patched("res://cedar.gdshader",dry+"uniform float laid=1.;\n",FLOOR_BEND,"	if(UV.x>laid)discard;\n"+DRY_CUT),
		"ribs":patched("res://landscape.gdshader",dry+RIB_HEAD,RIB_BEND,RIB_CUT+DRY_CUT)}

# Behind the first loading picture, never again.
static func prime(game,stack):
	boot(game)
	var kit=Yard.pieces_of(game,"boatyard_kit")
	var n=0
	for one in [[programs.hull,hull_mesh],[programs.ribs,kit.ribs],[programs.floor,game.climate.bilge.build()],[preload("res://landscape.gdshader"),kit.awning]]:
		var o=MeshInstance3D.new()
		o.mesh=one[1]
		o.material_override=ShaderMaterial.new()
		o.material_override.shader=one[0]
		stack.add_child(o)
		if one[1].get_blend_shape_count():o.set_blend_shape_value(0,.5)
		o.position=Vector3((n-1)*.2,-.6,-2.)
		o.scale=Vector3.ONE*.02
		n+=1

static func patched(path,head,bend,cut)->Shader:
	var text:String=load(path).code
	if text.find("void vertex()")<0:
		var spot=text.find("void fragment()")
		text=text.left(spot)+"void vertex(){\n}\n"+text.substr(spot)
	var at=text.find("void vertex()")
	# Behind the last line of the vertex stage, where the cloth has its shape.
	var close=text.find("{",at)+1
	var depth=1
	while depth>0:
		var a=text.find("{",close)
		var b=text.find("}",close)
		depth+=1 if a>=0 and a<b else -1
		close=(a if a>=0 and a<b else b)+1
	close-=1
	text=text.left(close)+bend+text.substr(close)
	var open=text.find("{",text.find("void fragment()"))+1
	text=text.left(open)+"\n"+cut+text.substr(open)
	text=text.left(at)+head+text.substr(at)
	var out=Shader.new()
	out.code=text
	return out

static func coat(kind,source:ShaderMaterial)->ShaderMaterial:
	var mat=source.duplicate()
	mat.shader=programs[kind]
	return mat
