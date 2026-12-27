extends RefCounted
# Spears level, two beats of a drum, and the third one doesn't come. The birds know
# it first. Then the mountain opens.
const S=preload("res://stagecraft.gd")
const B=preload("res://stagecraft_b.gd")
const K=preload("res://broll.gd")
const M=preload("res://stage_m10.gd")
const O=preload("res://scenes/open_m10.gd")
# Where each of them stands (turn from the middle of his side, metres from the
# fire), what he wears, how he holds himself and how his spear leans. Pose "":
# no spear left. They are farmers and fishermen, not a guard of honour.
const RANK=[
	[-.86,2.35,0,"spear",.05],[-.70,2.80,1,"guard1",.16],[-.42,2.50,0,"guard2",-.12],[-.26,2.15,3,"",.0],[-.04,2.62,1,"guard1",-.22],[.10,2.95,0,"guard3",.10],[.35,2.38,2,"guard2",.20],[.60,2.72,0,"spear",-.08],[.79,2.30,2,"",.0],
	[-.81,2.62,0,"guard1",-.14],[-.52,2.28,1,"guard2",.18],[-.35,2.88,1,"spear",.06],[-.12,2.42,0,"guard3",-.10],[.03,2.76,2,"guard1",.24],[.31,2.30,0,"guard2",-.18],[.43,2.62,2,"",.0],[.56,2.66,1,"guard1",.12],[.88,2.85,0,"spear",-.05]]
const STILLS=[1.,3.,5.,6.3,7.8,9.5,11.,12.5,14.5,16.5,18.5,21.,23.5]
static func run(c):
	var w=c.w
	B.poses(c)
	var vent:Vector2=w.VENT
	var p:Vector2=c.meadow(vent+Vector2(2,-12.5),2.8,6.)
	var ahead=K.bear(c,p,vent)
	var side=K.left(ahead)
	S.Ground.spot(c,p,4.)
	B.hold(c,p,11.)
	c.clear(vent,3.5)
	var gate=B.lift_gate(c,p,14.)
	c.light("night",0,{"night":.66,"sunset":.62,"vent":.2,"exposure":1.08})
	c.music("m_still_dread",.6,.4)
	c.fill(.5)
	# Two arcs of people who have nothing left but this. Air between the points: closer
	# together, two spears became one long rail from man to man.
	var ring=[]
	c.poses["guard1"]={"ra":Vector3(.42,-.55,.6),"rf":Vector3(-.02,.3,1.),"head":-.04}
	c.poses["guard2"]={"ra":Vector3(.3,-.6,.62),"rf":Vector3(-.3,.42,.9),"la":Vector3(.2,-.92,.3),"lf":Vector3(-.55,-.1,.8),"spine":.03}
	c.poses["guard3"]={"ra":Vector3(.2,-.42,.85),"rf":Vector3(-.2,.3,.95),"la":Vector3(.2,-.5,.8),"lf":Vector3(-.3,.25,.95),"spine":.25,"head":.08}
	var spears=[]
	for i in 18:
		var r=RANK[i]
		var hand=-1. if i<9 else 1.
		var free0:bool=r[3]==""
		var ex={"face":(side*-hand).rotated(.24*sin(i*2.7)),"pose":["fold","hips","stand"][i%3] if free0 else r[3]}
		var coat=[[null,B.GREEN,Color(.05,.17,.20)],[null,B.GOLD,Color(.20,.10,.05)]][0 if i<9 else 1]
		if r[2]==3:ex.cloth=Color(.27,.25,.20)
		elif coat[r[2]]!=null:ex.cloth=coat[r[2]]
		ring.append(c.actor("villager" if free0 else "guardian",0 if i<9 else 1,p+side.rotated(r[0])*hand*r[1],ex))
		spears.append(null if free0 else lean(c,B.spear(c,ring[i]),ring[i],r[4],r[3]=="guard1"))
	S.stars(c)
	S.drive(c,c.stage,func():
		for i in ring.size():
			if spears[i]:spears[i].visible=!ring[i].hidden)
	for k in 4:B.embers(c,p+Vector2.from_angle(k*PI*.5+.8)*4.1,.6,.9)
	var flakes=B.ash(c,p,700,9.,.0)
	flakes.set_shader_parameter("high",5.)
	# 1. Down out of the dusk towards one ring of light.
	c.focus(null,0,.03)
	M.after(c,1.3,func():B.cue(c,"drum_near1",null,.6))
	M.after(c,2.75,func():B.cue(c,"drum_near2",null,.6))
	await c.cam(M.line(c,M.off(c,p,side,7.,ahead,-13.),8.5,p,.2,{"fov":36}),M.line(c,M.off(c,p,side,-3.2,ahead,-9.6),2.6,p,.7,{"fov":35}),5.,"soft")
	# 2. Nothing. And every bird of the mountain leaves its tree.
	M.show(ring,false)
	var wood=grove(c,vent,ahead)
	var away=K.bear(c,vent,wood).rotated(.9)
	var h=K.hands(c)
	# Every bird on a way of its own, a wingspan and more apart, with its own beat:
	# in flocks of three they flew through one another.
	for i in 15:
		var f=func(k:float)->float:return fposmod(i*k+.21,1.)
		var from0=M.off(c,wood,K.left(away),lerpf(-4.6,2.,f.call(.618)),away,lerpf(-1.7,1.7,f.call(.755)))
		leave(c,h,from0,away.rotated(lerpf(-.2,.2,f.call(.618))),lerpf(.25,1.2,f.call(.41)),lerpf(6.2,8.,f.call(.83)),lerpf(2.8,5.7,f.call(.57)),1,.83*i+.2,lerpf(.8,.98,f.call(.37)))
	c.focus(null,0,.02)
	var from=K.bear(c,vent,wood).rotated(-.5)
	await c.cam(M.line(c,M.off(c,wood,K.left(from),2.4,from,8.6),1.5,wood,1.2,{"fov":36}),M.line(c,M.off(c,wood,K.left(from),.6,from,9.8),2.6,K.go(c,wood,away,2.4),3.5,{"fov":38}),3.3,"linear")
	M.show(ring,true)
	# 3. All of them look the same way, and for one breath there is no sound at all.
	# The low tone stays until the first spear falls: one breath, not a hole.
	M.after(c,1.65,func():c.hush(.35))
	for i in ring.size():turn(c,ring[i],vent,.1+.04*((i*7)%19))
	for i in spears.size():
		if spears[i]:M.after(c,.07*((i*5)%13),func():spears[i].set_meta("up",1.))
	drop(c,spears[13],ring[13],1.5)
	M.after(c,1.7,func():B.cue(c,"spear_drop1",p,.5))
	c.hand(.5)
	c.focus(null,0,.03)
	await c.cam(M.line(c,M.off(c,p,side,-8.8,ahead,-2.),3.,p,.6,{"fov":34}),M.line(c,M.off(c,p,side,-8.2,ahead,-6.4),4.4,K.go(c,p,ahead,1.),.7,{"fov":36}),2.7,"linear")
	# 4. It opens from the top down.
	c.music("m_mid_split",1.,.4)
	B.cue(c,"mountain_split1",null,1.1)
	c.light("ash",3.4,{"night":.42,"sunset":.75,"vent":1.,"exposure":.97})
	c.hand(1.1)
	var red=B.seam(c,vent-ahead*1.,p,8.,2.4)
	S.ramp(c,red,"grown",.0,1.05,3.6)
	c.glow(vent-ahead*4.,5.,Color("ff4a16"),3.,14.,1.5)
	# Fine sharp embers, as in the opening: the crater's own ones are made for the
	# view of the battle and hang before this lens like lanterns.
	var balls=c.g.climate.ash
	if is_instance_valid(balls):
		c.hidden_units.append([balls,balls.visible])
		balls.visible=false
	O.solid(S.sparks(c,vent-ahead*1.5,800,9.,1.9),true).set_shader_parameter("size",.9)
	S.smoke(c,vent,13.,3.4,1.2)
	S.ramp(c,flakes,"grown",.0,1.,5.)
	for i in spears.size():
		if i!=13 and spears[i]:drop(c,spears[i],ring[i],.7 if i in [0,4] else 1.3+.27*((i*5)%11))
	stir(c,ring,p,side,ahead,vent)
	c.focus(null,0,.0)
	await c.cam(M.line(c,M.off(c,p,side,.6,ahead,-7.2),3.,K.go(c,vent,-ahead,2.),2.,{"fov":38}),M.line(c,M.off(c,p,side,4.6,ahead,-13.),5.6,K.go(c,p,ahead,5.),1.4,{"fov":42}),5.6,"soft")
	# 5. From the sea it is a red line in the dark, and it is written on the water too.
	c.hand(.3)
	M.show(ring,false)
	var out=M.from_sea(c,vent,23.,-ahead)
	var second=B.seam(c,vent+out*1.,K.go(c,vent,out,10.),9.,1.4)
	second.set_shader_parameter("grown",.5)
	S.ramp(c,second,"grown",.5,1.05,3.5)
	c.glow(vent+out*4.,4.,Color("ff4a16"),2.6,13.,.1)
	var shore=B.ash(c,K.go(c,vent,out,18.),800,9.,.9)
	shore.set_shader_parameter("high",6.)
	c.fill(.2)
	red_water(c,vent,out)
	B.cue(c,"mountain_split2",null,.5)
	M.after(c,1.1,func():c.say("s10_1"))
	# What it asks of us, on the picture of what it does.
	c.task("v10r",false)
	# Sharp from the water on.
	c.focus(K.go(c,vent,out,11.5),0,.0)
	M.after(c,.1,func():c.focus(K.go(c,vent,out,17.),4.8))
	await c.cam(M.line(c,M.off(c,vent,K.left(out),-2.,out,19.),1.1,vent,2.2,{"fov":36}),M.line(c,M.off(c,vent,K.left(out),4.,out,27.),4.6,vent,2.4,{"fov":36}),5.1,"linear")

# Three birds out of the crowns and up, on their way since `lead` seconds. In threes: the
# last ones of a big flock hang far out to the side, and there the mountain is higher.
# `own`: seconds this group is ahead in its wing beat.
static func leave(c,h,p:Vector2,dir:Vector2,lead:float,long:float,high:float,n:int,own:float,size:float=.9):
	var way=func(k:float)->Vector2:return K.go(c,p,dir.rotated(.45*k),long*(k*.75+k*k*.5)+.01)
	# The highest ground so far and just ahead: they never sink into a slope.
	var tops=[]
	for i in 31:
		var q:Vector2=way.call(i*.04)
		var top=.0 if tops.is_empty() else tops[-1]
		for x in [-1.3,.0,1.3]:
			for y in [.0,1.2]:top=maxf(top,c.w.altitude(M.off(c,q,K.left(dir),x,dir,y)))
		tops.append(top)
	for turn in 3:
		var was=tops.duplicate()
		for i in range(1,30):tops[i]=maxf(was[i],(was[i-1]+was[i]*2.+was[i+1])*.25)
	var t0:float=c.t
	var f=K.flock(c,h,func(t:float)->Vector3:
		var k=maxf(.0,t-own+lead)/5.
		var x=minf(k/.04,29.99)
		var top=lerpf(tops[int(x)],tops[int(x)+1],x-int(x))
		return c.w.up(way.call(k))*(c.w.R+top+.5+high*smoothstep(-.12,1.1,k)+.12*sin(t*1.2+t0+lead*9.)),n,size)
	f.t0-=own
	return f

# The thickest trees on the slopes of the mountain, on the side away from the ring.
static func grove(c,vent:Vector2,ahead:Vector2)->Vector2:
	var best=-INF
	var out=K.go(c,vent,ahead,8.)
	for q in c.w.props:
		if q.small or q.get("cleared",false):continue
		var d=K.gap(c,q.p,vent)
		if d<5. or d>15. or c.w.altitude(q.p)<.3 or K.built(c,q.p,2.5):continue
		var score=.05*K.bear(c,vent,q.p).dot(ahead)-.05*d
		for z in c.props_near(q.p,3.2):
			if !z.small and (z.kind==c.w.trees or z.kind==c.w.oak):score+=.2
		var out0=K.bear(c,vent,q.p)
		for i in [3.,6.,9.]:score-=.5*maxf(.0,c.w.altitude(K.go(c,q.p,out0,i))-c.w.altitude(q.p)-.3)
		if score>best:
			best=score
			out=q.p
	print("SCENE grove ",out," score ",snappedf(best,.01))
	return out

# A spear that leans its own way, in both hands or only in the right one.
static func lean(c,o,who,tilt:float,one:bool):
	S.drive(c,o,func():
		if !o.get_meta("held") or !is_instance_valid(who.node):return
		var up:Vector3=who.node.basis.y.normalized()
		var k=clampf(o.basis.z.normalized().dot(up),.0,1.)
		var b:Basis=who.node.basis.orthonormalized()
		var turn0=Basis(b.z,tilt*k)*Basis(b.x,tilt*.6*k)
		var hand:Vector3=who.hand_point()
		var grip=hand
		if one:grip=who.rig.global_transform*who.rig.get_bone_global_pose(who.rig.find_bone("mixamorig_RightHand")).origin
		o.transform=Transform3D(turn0*o.basis,grip+turn0*(o.position-hand)))
	return o

# What eighteen people do when the ground opens: not one of them the same.
static func stir(c,ring:Array,p:Vector2,side:Vector2,ahead:Vector2,vent:Vector2):
	var far:Vector3=c.w.spot(vent,4.)
	M.after(c,.9,func():c.pose(ring[3],"point",.5))
	M.after(c,.5,func():B.backwards(c,ring[8],K.go(c,ring[8].p,-ahead,.9),.55))
	M.after(c,1.5,func():B.backwards(c,ring[0],K.go(c,ring[0].p,-ahead,.6),.45))
	M.after(c,2.7,func():B.backwards(c,ring[10],K.go(c,ring[10].p,-ahead,.7),.5))
	# He puts a hand on the one beside him.
	M.after(c,1.4,func():
		c.face(ring[15],ring[16])
		c.look(ring[15],ring[16])
		c.pose(ring[15],"comfort",.7))
	M.after(c,3.4,func():c.look(ring[16],ring[15]))
	M.after(c,2.6,func():c.pose(ring[7],"shade",.7))
	M.after(c,3.6,func():c.look(ring[5],ring[4]))
	# Two of them walk over to the other side, and nobody minds.
	for row in [[4,1.3,-.34],[13,1.9,.34]]:cross(c,ring[row[0]],M.off(c,p,side,row[2],ahead,.5),row[1],ring[13 if row[0]==4 else 4],far)

static func cross(c,a,to:Vector2,late:float,other,far:Vector3):
	await c.wait(late)
	if c.dead:return
	c.look(a,other)
	await c.walk(a,to,false,.72)
	if c.dead or !is_instance_valid(other.node):return
	c.face(a,other)
	await c.wait(.7)
	if !c.dead:c.look(a,far)

# The second seam ends in the sea. Its light lies on the water, broken by the waves,
# and always runs toward whoever looks.
static func red_water(c,vent:Vector2,out:Vector2):
	var top=vent+out*1.
	var dir=(K.go(c,vent,out,10.)-top).normalized()
	var foot=top
	for i in range(20,101):
		var k=i*.01
		foot=top+dir*9.*k+Vector2(-dir.y,dir.x)*(sin(k*7.+1.)*.5+sin(k*17.)*.22)
		if c.w.altitude(foot)<-.02:break
	print("SCENE lava foot ",foot," h ",snappedf(c.w.altitude(foot),.01))
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 61:
		for i in 9:
			st.set_uv(Vector2(i/8.,j/60.))
			st.add_vertex(c.w.spot(foot))
	for j in 60:
		for i in 8:
			var n=j*9+i
			for v in [n,n+1,n+10,n,n+10,n+9]:st.add_index(v)
	var m=ShaderMaterial.new()
	m.shader=Shader.new()
	m.shader.code=WATER
	m.render_priority=2
	m.set_shader_parameter("foot",c.w.up(foot))
	m.set_shader_parameter("globe",c.w.R)
	m.set_shader_parameter("gain",.0)
	var o=MeshInstance3D.new()
	o.mesh=st.commit()
	o.material_override=m
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.custom_aabb=AABB(-Vector3.ONE*(c.w.R+30.),Vector3.ONE*(c.w.R+30.)*2.)
	c.stage.add_child(o)
	# Not before the lava is nearly there.
	M.after(c,1.5,func():
		c.glow(foot,2.2,Color("ff4a16"),.7,7.,1.2)
		S.ramp(c,m,"gain",.0,1.,1.5))

const WATER="""shader_type spatial;
render_mode unshaded,blend_mix,cull_disabled,depth_draw_never,depth_test_disabled,shadows_disabled,fog_disabled;
uniform vec3 foot;
uniform float globe=40.;
uniform float gain=1.;
uniform float reach=14.;
uniform float wide=2.7;
float hash(vec2 p){vec3 z=fract(vec3(p.xyx)*vec3(.1031,.1030,.0973));z+=dot(z,z.yzx+33.33);return fract((z.x+z.y)*z.z);}
float noise(vec2 q){vec2 i=floor(q);vec2 f=fract(q);f=f*f*(3.-2.*f);
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);}
void vertex(){
	vec3 a=normalize(foot);
	vec3 e=normalize(CAMERA_POSITION_WORLD);
	vec3 d=normalize(e-a*dot(e,a));
	float w=(UV.y*reach-.25)/globe;
	vec3 n=a*cos(w)+d*sin(w);
	vec3 s=normalize(cross(n,d));
	vec3 q=n*(globe+.09)+s*(UV.x-.5)*wide*(.7+1.3*UV.y);
	VERTEX=(inverse(MODEL_MATRIX)*vec4(q,1.)).xyz;
}
void fragment(){
	float m=UV.y*reach;
	float side=abs(UV.x*2.-1.);
	float swell=noise(vec2(UV.x*2.5+m*.3,m*3.2-TIME*.55))*.6+noise(vec2(UV.x*6.-m*.5,m*8.5-TIME*1.1)+9.)*.4;
	float bend=(noise(vec2(m*1.6-TIME*.4,3.))-.5)*.55;
	float line=1.-smoothstep(.0,.42,abs(UV.x*2.-1.+bend));
	float lit=smoothstep(.32,.58,swell);
	float along=smoothstep(.0,.02,UV.y)*pow(1.-UV.y,.6);
	float soft=exp(-side*side*4.)*(1.-smoothstep(.7,1.,side));
	ALBEDO=mix(vec3(1.05,.15,.03),vec3(2.1,.72,.15),line*lit);
	ALPHA=clamp(line*lit+soft*(.42+.50*lit),0.,.96)*along*gain;
}"""

static func drop(c,o,who,late:float):
	await c.wait(late)
	if is_instance_valid(o):o.set_meta("held",false)
	if !c.dead and is_instance_valid(who.node):c.pose(who,"easy",.8)

static func turn(c,a,to,late:float):
	await c.wait(late)
	c.look(a,c.w.spot(to,3.))
	c.face(a,to)
