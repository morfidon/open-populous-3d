extends RefCounted
# "Not yet". Up a mast, through sparks, through cloud, to one stone.
#   1  0.0  over the black water to the one fire on the beach
#   2  5.4  from above: the mast, the people, the tide. "Not yet."
#   3 10.6  against the moon they stand it up
#   4 16.5  along the wood, past its tip, with the sparks into the sky
#   5 22.0  the other side of the cloud, two birds on the way
#   6 26.6  a rock, a stone, a light that answers: there we have to go
const S=preload("res://stagecraft.gd")
const B=preload("res://broll.gd")
const X=preload("res://broll_sd.gd")
const DUSK=Color(.016,.026,.075)
const STILLS=[1.5,5.,6.5,10.2,12.,16.,18.,21.5,24.,26.4,28.5,32.,35.]
static func run(c):
	S.M.ready(c,["crag"])
	var g=c.g
	var saved=str(S.memory(c,"saved5","mast"))
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("saved5="):saved=arg.substr(7)
	var burnt=saved=="men"
	var bay=S.stage_shore(c,g.BASE)
	var sea:Vector2=bay.sea
	var side:Vector2=bay.side
	S.clear(c,bay.p,11.)
	c.clear(bay.p,24.,false)
	X.no_towers(c,bay.p,16.)
	c.light("night",0,{"night":.95,"sunset":.1,"exposure":1.08})
	S.place(c,"amb_shore_night",.16)
	c.music("m_still_hope",.5,.8)
	c.fill(.9)
	var p=bay.p-sea*.95
	# The mast on two trestles, its hollow end toward her eye.
	var along=side
	var foot=p-along*1.35
	var yaw=c.dir_yaw(along)
	var stick=S.mast(c,3.,burnt)
	# One pair of logs right under the thick end, the other near the top.
	var props=[foot+along*.42,p+along*.95]
	var lies=.37+stick.get_meta("lift",.0)
	var flat0=pose_mast(c,foot,along,lies,.0)
	stick.transform=flat0
	var rests=[]
	for q in props:
		var under=(flat0*Vector3(0,(q-foot).dot(along),0)-c.w.spot(q)).dot(c.w.up(q))
		var fat=S.M.stout(S.M.find(c,"hollow_mast"),(q-foot).dot(along),.07) if !S.M.find(c,"hollow_mast").is_empty() else .078
		rests.append([S.trestle(c,q,yaw,maxf(.12,under),fat),S.shadow(c,q,yaw,Vector2(.5,.95),.5)])
	var fire=p-sea*2.15+along*2.2
	c.fire(fire,.55)
	# Pim's lamp. He brought it back.
	S.flatten(c,p-along*.52+sea*.34,yaw,Vector2(.5,.5))
	var lamp=c.lamp(p-along*.52+sea*.34,.015,.36)
	# Turned low, or its paper burns out white this close to the lens.
	lamp.lit=.5
	lamp.flame=.5
	c.glow(p-along*.52+sea*.36,.6,Color("ffb066"),.6,3.)
	var pim=c.actor("child",0,foot-along*.3,{"cloth":Color(.62,.58,.47),"size":.178,"face":along})
	pim.set_pose("lean",.1)
	var joss=c.actor("brother",0,p-along*.35-sea*.3,{"face":sea})
	var nav=c.actor("navigator",0,p+along*.5-sea*.62,{"face":-along})
	var osk=c.actor("person",0,p-along*1.05-sea*.72,{"cloth":Color(.19,.20,.05),"face":along})
	var men=[]
	for i in 3:men.append(c.actor("person",0,fire+Vector2.from_angle(atan2(-sea.y,-sea.x)+(i-1)*.8)*1.,{"face":fire,"pose":"sit"}))
	c.look(pim,flat0*Vector3(0,.4,0))
	c.look([nav,osk],joss)
	c.look(joss,flat0*Vector3(0,.9,0))
	joss.set_pose("offer",.1)
	var where=func(q):return (q.p-foot).dot(along)
	S.grip(c,joss,stick,func():return where.call(joss),.066,.05,.09)
	S.stars(c)
	# 1. In from the dark sea to the one fire on the beach.
	c.hand(.2)
	c.cam({"p":p+sea*2.6-along*.4,"yaw":bay.yaw+PI-.52,"pitch":7,"d":10.5,"h":.5,"fov":35,"side":.12},{"p":p-along*.1,"yaw":bay.yaw+PI-.10,"pitch":16,"d":9.,"h":.4,"side":.0},5.4,"linear")
	c.focus(null,0,.03)
	await c.wait(1.3)
	c.say("e5_1")
	await c.wait(1.7)
	c.pose(pim,"stand",.8)
	c.look(pim,joss)
	c.walk(nav,joss.p+along*.35-sea*.16)
	await c.wait(2.4)
	# 2. From above: a mast, a fire, a handful of people, and the tide beside them.
	c.look(nav,joss)
	c.cam({"p":p.lerp(fire,.72),"yaw":bay.yaw+.75,"pitch":56,"d":13.,"h":.2,"fov":34},{"p":p,"yaw":bay.yaw+.05,"pitch":26,"d":10.8,"h":.4},5.4,"linear")
	c.walk(osk,foot+along*.6-sea*.46)
	await c.wait(.5)
	c.say("e5_2")
	await c.wait(2.3)
	c.say("e5_3")
	await c.wait(1.)
	# 3. Which way does it point? Two of them stand it up.
	c.music("m_end_m05",.9,1.2)
	c.pose(joss,"stand",.8)
	joss.let_go(.45)
	var held=false
	await c.wait(.4)
	c.walk(joss,foot+along*1.35-sea*.17)
	# One foots the mast, the other walks it up.
	c.walk(osk,foot-sea*.16)
	c.walk(pim,foot-along*.75+sea*.25)
	c.walk(nav,foot+along*1.1-sea*.7)
	await c.wait(1.2)
	var moon0=B.hands(c)
	var low={"p":foot+along*.3,"yaw":bay.yaw+.62,"pitch":8,"d":11.,"h":1.,"fov":36,"side":.14}
	if B.dark(c):B.moon(c,moon0,p-sea*8.,1.8,sea.rotated(-.30),13.,1.1)
	c.cam(low,{"p":foot+along*.1,"yaw":bay.yaw-.12,"pitch":4,"d":9.8,"h":1.5,"side":.0},5.4,"linear")
	c.focus(null,0,.03)
	await c.wait(.3)
	c.sound("mast_lift",foot,.45)
	# Hands under it, then they walk it up: the closer to the foot, the steeper.
	c.face(joss,foot)
	c.face(nav,foot)
	c.face(osk,foot+along*.08)
	c.pose(joss,"offer",.6)
	# Their palms stay on the wood all the way up.
	var tilt0=[.0]
	S.grip(c,joss,stick,func():
		var far0:float=maxf(.02,joss.p.distance_to(foot))
		return minf(far0/maxf(.08,cos(tilt0[0])),.52/maxf(.05,sin(tilt0[0]))),.062,.45,.055)
	await c.wait(.5)
	c.pose(joss,"raise",1.)
	c.walk(joss,foot+along*.21-sea*.05,false,.44)
	var t0=c.t
	var turn=.0
	var sees=false
	# Osk foots it: his hands are on the thick end from the first. He goes down on
	# one knee with it, and gets up along the wood when it is nearly upright.
	c.poses["foot"]={"spine":.62,"head":-.45}
	var hug=func(x:float):
		if !is_instance_valid(stick) or !is_instance_valid(osk.node):return null
		var axis:Vector3=stick.transform.basis.y.normalized()
		var at:Vector3=stick.transform.origin
		var arm:Vector3=osk.spot(lerpf(.25,.36,smoothstep(1.2,1.5,tilt0[0])))
		at+=axis*clampf((arm-at).dot(axis),.08,.40)
		return at+(arm-at).slide(axis).normalized()*.07+osk.node.basis.x.normalized()*x
	osk.reach(hug.bind(.05),hug.bind(-.05),.5)
	c.pose(osk,"kneel",.9)
	c.also(osk,"foot",.9)
	while c.running() and c.t<t0+3.9:
		var dt=c.lapse
		# He walked away from it: as he arrives he turns round to the mast.
		if !sees and !pim.moving:
			sees=true
			c.face(pim,foot)
			c.look(pim,joss)
		var reach=joss.p.distance_to(foot)
		var goal=atan2(.5,reach) if c.t<t0+2.7 else PI*.5
		turn=lerpf(turn,goal,1.-exp(-dt*4.2*smoothstep(.0,1.2,c.t-t0)))
		tilt0[0]=turn
		if turn>1.15 and !held:
			held=true
			c.pose(osk,"offer",.7)
		stick.transform=pose_mast(c,foot,along,lerpf(lies,.02,smoothstep(.0,.35,turn)),turn)
		# The thick end comes down where its logs stood: a foot sends them over.
		var gone=smoothstep(.0,.42,c.t-t0)
		rests[0][1].visible=gone<.3
		rests[0][0].transform=S.at(c,props[0]+sea*.8*gone-along*.05*gone,yaw,.035*gone)*Transform3D(Basis(Vector3.BACK,1.50*gone*gone),Vector3.ZERO)
		await c.beat
	stick.transform=pose_mast(c,foot,along,.02,PI*.5)
	tilt0[0]=PI*.5
	c.face([joss,osk,pim,nav],foot)
	c.look([joss,osk,pim,nav],stick.transform*Vector3(0,3.,0))
	# Up along the wood, where the arrow points.
	c.poses["tip"]={"ra":Vector3(.10,.86,.60),"rf":Vector3(.0,.88,.62),"head":-.40,"spine":-.08}
	c.pose(pim,"tip",.8)
	c.say("e5_burnt" if burnt else "wonv5")
	S.sparks(c,foot-sea*.55,90,7.,.5)
	await c.wait(.7)
	# 4. Up it, past the tip, into the night: nobody is in this picture any more.
	var up:Vector3=c.w.up(foot)
	var base:Vector3=c.w.spot(foot)
	# The empty trestle stood right before the fire, as if that burned on it.
	if rests.size()>1:
		for o in rests[1]:o.visible=false
	c.cam({"p":base+up*1.15,"h":.0,"yaw":bay.yaw+PI+.40,"pitch":5,"d":8.2,"fov":36},{"p":base+up*5.4,"h":.0,"yaw":bay.yaw+PI-.25,"pitch":-30,"d":7.2},6.,"in")
	await c.wait(4.3)
	# From sky to sky, with a breath of dark between: no picture without anything in it.
	c.fade(.55,1.2,DUSK)
	await c.wait(1.3)
	# 5. The other side of the cloud. A rock, a stone on it, and the moon.
	var high=24.
	var q=p+sea*10.
	var world:Vector3=c.w.up(q)
	var level:Vector3=world*(c.w.R+high)
	var yaw2=bay.yaw
	var fb:Basis=c.w.frame(q).rotated(world,yaw2)
	var moon=fb.z*-.55+fb.x*.5+fb.y*.62
	S.crag(c,Transform3D(fb,level-world*1.1),Vector3(2.1,3.5,1.8),11,Color(.23,.24,.29) if S.M.find(c,"crag").is_empty() else Color(.29,.28,.26),.72)
	# The model is not as deep as it is wide: broader, so its foot stays in the cloud.
	var far=1.3 if S.M.find(c,"crag").is_empty() else 1.75
	# The nearest one tall enough to show its broad foot, or it seems to float, and
	# never behind the stone head.
	for k in 3:S.crag(c,Transform3D(fb,level+fb.x*[-2.5,7.,3.5][k]-fb.z*[9.,11.,16.][k]-world*[1.05,.15,-.25][k]),Vector3(far,[2.95,2.4,2.9][k],1.2),20+k,Color(.17,.19,.25) if far<1.5 else Color(.25,.24,.25),.8,1.9+2.1*k)
	# Cloud with an inside: it runs round their feet, and their glow falls into it.
	var set0=Transform3D(fb,level)
	var stand=[[level,far*.6]]
	for k in 3:stand.append([level+fb.x*[-2.5,7.,3.5][k]-fb.z*[9.,11.,16.][k],far*.5])
	var mist=S.cloud_sea(c,q,high,set0.basis.transposed()*moon,807.,stand,{},yaw2)
	var stone=c.prop("oracle" if ResourceLoader.exists("res://models/oracle.glb") else "tidestone",q,1.,.0)
	var box=bounds(stone)
	var tall=1.25/maxf(.01,box.size.y)
	stone.transform=Transform3D(fb.scaled_local(Vector3.ONE*tall),level+world*(1.42-box.position.y*tall))
	var key=DirectionalLight3D.new()
	key.light_color=Color(.62,.74,1.)
	key.light_energy=.9
	key.shadow_enabled=false
	c.stage.add_child(key)
	key.look_at_from_position(level+moon*10.,level,world)
	c.fill(.2)
	c.light("night",0,{"night":1.,"exposure":1.02})
	# Low over the cloud with a pair of night birds, then round to the one rock that
	# stands higher than all the others.
	var night0=B.hands(c)
	B.flock(c,night0,func(t):return level+world*(4.1+.25*sin(t*.6))-fb.z*(1.*t-3.)*.9+fb.x*(1.8-.5*t+.6*sin(t*.5)),2,.9)
	c.cam({"p":level+world*.9-fb.z*3.,"h":.0,"yaw":yaw2+1.05,"pitch":9,"d":24.,"fov":38,"side":.0},{"p":level+world*1.2,"yaw":yaw2+.58,"pitch":13,"d":18.8,"side":.08},4.6,"linear")
	c.fade(.0,1.,DUSK)
	await c.wait(4.6)
	# 6. A stone somebody has reached before them.
	c.cam({"p":level+world*2.2,"h":.0,"yaw":yaw2-.62,"pitch":30,"d":18.,"fov":36,"side":.12},{"p":level+world*1.5,"h":.0,"yaw":yaw2+.12,"pitch":9,"d":12.5,"side":.3},9.8,"out")
	await c.wait(.7)
	c.next("next_5")
	var sign0=c.glow(level+world*2.3+fb.z*.9,1.3,Color("ffd08a"),.0,2.6,3.)
	if sign0:S.drive(c,sign0.node,func():S.Cloud.lamp(mist,set0,level+world*1.2+fb.z*1.1,Color("ff9d3c"),2.7*sqrt(maxf(.02,sign0.now/1.3)),sign0.now*1.05))
	await c.wait(2.)
	# As long as the words last, and one breath.
	await c.until(func():return c.voice_until<c.t,8.)
	await c.wait(1.2)
	c.card("He was here. He left word." if !burnt else "Three fishermen are eating our supper.",["Pim's lamp, brought back as promised"])

# angle 0 lies along `dir`, PI/2 stands.
static func pose_mast(c,foot:Vector2,dir:Vector2,h:float,angle:float)->Transform3D:
	var b:Basis=c.w.frame(foot).rotated(c.w.up(foot),c.dir_yaw(dir))
	var y=(b.z*cos(angle)+b.y*sin(angle)).normalized()
	var x=b.x
	return Transform3D(Basis(x,y,x.cross(y)),c.w.spot(foot,h))

static func bounds(o:Node3D)->AABB:
	var box=AABB()
	var first=true
	for m in o.find_children("*","MeshInstance3D",true,false):
		var one=o.global_transform.affine_inverse()*m.global_transform*m.get_aabb()
		box=one if first else box.merge(one)
		first=false
	return box
