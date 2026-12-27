extends RefCounted
# "The second verse". A sail with three lamps in a winter sea, a gorge full of
# mist, a voice in it. He is gone before she has finished being sensible.
const S=preload("res://stagecraft.gd")
const K=preload("res://stagecraft_b.gd")
const B=preload("res://broll.gd")
const V=preload("res://shots_sf.gd")
const STILLS=[1.5,5.,7.,11.,12.5,15.,17.,19.5,21.5,25.,28.,30.5]
const MUSIC=.55
static func run(c):
	var g=c.g
	var w=c.w
	K.poses(c)
	var west:Vector2=g.gates[0].p
	var p:Vector2=c.meadow(west+Vector2(1,6),1.5,5.)
	K.hold(c,p,4.)
	# The mission begins in deep winter, and so does this.
	c.light("winter",0,{"night":.42,"sunset":.4,"rain":.3,"exposure":1.02})
	c.music("m_open_cold",MUSIC,.8)
	K.air0(c,"amb_gorge1",.2)
	c.fill(.5)
	# Into the hills: the direction with the highest walls on both sides.
	var out=Vector2(0,1)
	var best=-INF
	for k in 24:
		var d=Vector2.from_angle(k*TAU/24.)
		var s=Vector2(-d.y,d.x)
		var score=.0
		for x in [5.,8.,11.]:
			score+=minf(w.altitude(p+d*x+s*4.),w.altitude(p+d*x-s*4.))*1.2-maxf(.0,w.altitude(p+d*x))*.5
		for x in [2.,4.,6.]:score-=absf(w.altitude(p-d*x)-w.altitude(p))*1.
		if score>best:
			best=score
			out=d
	var side=Vector2(-out.y,out.x)
	# The light over the gate is a sign of the game: his lamp is the one warm dot here.
	for gate in g.gates:
		if is_instance_valid(gate.orb) and gate.orb.visible:
			c.hidden_units.append([gate.orb,true])
			gate.orb.visible=false
	S.Ground.green(c,[[p-out*.4,p+out*1.,1.2],[p,p+out*6.5-side*.1,.7]],3.)

	# 1. Our three lamps on a stranger's sail, out of the snow and past us.
	var dir:Vector2=B.sun_side(c)
	var q:Vector2=B.water(c,{"near":west,"dir":dir,"seed":0},11.)
	var left=B.left(dir)
	var one
	for i in 3:
		var b=c.boat(V.off(c,q,dir,[2.,5.6,8.6][i],left,[.0,2.6,-1.5][i]),dir,{"sail":1.,"lantern":i==0})
		K.open_sail(b,K.painted(c,b),1.)
		beside(c,b,Vector2.from_angle(PI*.5-c.behind(dir)-1.15),.8)
		c.board(c.actor(["villager","person","woman"][i],0,b.p),b,0)
		c.sail(b,V.off(c,b.p,dir,5.5),9.,"linear")
		if i==0:one=b
	K.mist(c,q,.3,Color(.74,.80,.90),.2)
	# The islet ahead of them: the relic that floats over its temple hung there like a loose
	# ball of fire, and its tower burnt beside it.
	var relic=g.climate.relic
	if is_instance_valid(relic) and relic.visible:
		c.hidden_units.append([relic,true])
		relic.visible=false
	for l in g.climate.lamps:
		if B.gap(c,q,l.p)<46. and absf(dir.angle_to(B.bear(c,q,l.p)))<1.3:K.snuff(c,l.p,.6)
	V.later(c,.7,func():c.say("o9_1"))
	B.track(c,one,{"way":dir,"d":11.5,"d_to":15.,"pitch":6.,"pitch_to":14.,"turn":.75,"at":.40,"secs":5.6})
	await c.wait(5.6)

	# 2. Over the rim and down into the gorge, a bird in front of us.
	# A far fire on the ridge would hang there like a lamp without its post, here and at the end.
	K.snuff(c,p,p.distance_to(west)+7.,true)
	var near_mist=K.mist(c,p+out*6.,w.altitude(p)+.3,Color(.74,.80,.90),.15)
	var far_mist=K.mist(c,p+out*14.,w.altitude(p)+.5,Color(.74,.80,.90),.24)
	K.hold(c,p+out*3.+side*3.9,2.6)
	K.hold(c,p+out*6.7+side*5.2,3.2)
	V.gulls(c,V.off(c,p,out,1.),out,4.,5.6,1,2.9)
	# The voice in the gorge waits until he has finished speaking, and the music steps
	# back for it.
	V.later(c,2.,func():sing(c,p+out*8.))
	# The lens still held the boat of the first shot.
	c.focus(p+out*6.,0,.0)
	await c.cam(V.see(c,V.off(c,p,out,-9.,side,3.),7.5,V.off(c,p,out,7.),1.),V.see(c,V.off(c,p,out,-2.5,side,.4),2.8,V.off(c,p,out,11.),1.),5.8,"inout")

	# 3. Two people at the bottom of it, no bigger than the stones. She is still being
	# sensible when he goes.
	# No tree between the lens and his lamp, nor on the way he goes.
	K.hold(c,p+out*5.+side*.5,2.6)
	# Thin here, or it washes the colour out of her while we look.
	S.Cloud.put(near_mist,"thick",.03)
	S.Cloud.put(far_mist,"thick",.07)
	var joss=c.actor("brother",0,p-side*.42,{"face":out})
	var nav=c.actor("navigator",0,p+side*.5+out*.1,{"face":out})
	c.give(joss,.34)
	S.stars(c)
	c.look([joss,nav],p+out*12.)
	V.later(c,1.5,func():
		c.look(nav,joss)
		await c.say("o9_2")
		c.walk(joss,p+out*5.6-side*2.6,false,.74)
		await c.say("o9_3"))
	c.cam(V.see(c,V.off(c,p,out,9.6,side,4.2),4.4,V.off(c,p,out,.6),.4),V.see(c,V.off(c,p,out,9.4,side,-1.4),3.4,V.off(c,p,out,.8),.4),8.2,"linear")
	c.focus(p,0,.05)
	await c.until(func():return c.talks.any(func(x):return x[2]=="o9_3") and c.voice_until+.1<c.t,9.)

	# 4. "That song." The order begins on the two of them, and the picture goes where it
	# sends us: the lens goes up until there is only the gorge, the snow and one warm dot.
	c.song_goal=.58
	await c.wait(.65)
	c.task("v9a")
	await c.wait(.75)
	for d in [-5.,-8.,-11.,-14.]:K.hold(c,V.off(c,p,out,d,side,1.5),3.2)
	c.light("winter",7.5,{"night":.66,"sunset":.5,"rain":.3,"exposure":1.08})
	# Seen from behind he has the lamp at his side: before his chest it burnt through his back.
	at_his_side(c,joss)
	# Nothing white between the lens and the two of them.
	S.Cloud.put(near_mist,"thick",.0)
	S.Cloud.put(far_mist,"thick",.24)
	c.glow(joss,.8,Color("ffa850"),1.6,3.4,.12)
	V.later(c,1.6,func():c.walk(nav,p+out*1.4+side*.5,false,.5))
	c.cam(V.see(c,V.off(c,p,out,-8.5,side,4.6),2.6,V.off(c,p,out,3.),.6,{"side":-.24}),V.see(c,V.off(c,p,out,-12.4,side,.6),8.2,V.off(c,p,out,8.),.6,{"side":-.24}),10.4,"linear")
	c.focus(null,0,.0)
	await c.until(func():return c.voice_until+.25<c.t,14.)

# A voice in the gorge. It counts as somebody speaking: nobody talks over it, and the
# music steps back.
static func sing(c,at:Vector2):
	await c.until(func():return c.voice_until+.2<c.t,6.)
	if !c.running():return
	c.song_goal=.25
	c.sound("song_2a",at,.6)
	c.voice_until=c.t+3.45
	V.later(c,3.4,func():c.song_goal=maxf(c.song_goal,.8))

# The warm light of a sail stands beside the boat. Inside the hull it touched the
# canvas and burnt a white spot into it. to: the way from the boat to the lens.
static func beside(c,b,to:Vector2,energy:float,secs:float=.1):
	var x=1.15*signf(b.node.basis.z.dot(c.w.spot(b.p+to.normalized())-c.w.spot(b.p)))
	var at={"at":b.node.transform*Vector3(.1,.75,x)}
	S.drive(c,b.node,func():at.at=b.node.transform*Vector3(.1,.75,x))
	var row=c.glow(at,energy,Color("ffb35c"),.0,3.2,secs)
	# No sparks of it on the water.
	if row:row.node.light_specular=.0
	return row

# One arm out, the lamp hanging from that hand.
static func at_his_side(c,who):
	c.poses["lamp_side"]={"ra":Vector3(.55,-.8,.2),"rf":Vector3(.45,-.45,.55)}
	c.drop_lamp(who)
	who.set_pose("lamp_side",.0)
	who.snap_pose()
	var row=c.lamp(who.p,.0,.29)
	row.power=1.
	var hand:int=who.rig.find_bone("mixamorig_RightHand")
	var put=func():
		var up:Vector3=who.node.basis.y.normalized()
		row.at=who.rig.global_transform*who.rig.get_bone_global_pose(hand).origin-up*(.27*row.size)
	put.call()
	S.drive(c,who.node,put)
