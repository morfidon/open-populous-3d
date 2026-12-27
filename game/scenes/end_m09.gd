extends RefCounted
# "Last one in washes up". Tam goes home. The lens stays with the wrong brother,
# and goes farther and farther away from him, until somebody comes back.
const S=preload("res://stagecraft.gd")
const Frame=preload("res://stage_frame.gd")
const K=preload("res://stagecraft_b.gd")
const B=preload("res://broll.gd")
const V=preload("res://shots_sf.gd")
const H=preload("res://stage_home.gd")
const Lamps=preload("res://scenes/mid_m09_lamps.gd")
const STILLS=[1.5,4.,6.,8.,10.,12.,14.,17.,19.5,22.,24.,26.,28.,30.,33.,36.]
static func run(c):
	var w=c.w
	K.poses(c)
	# A road along the open sea, on the side where the sun goes down.
	var road=V.strand(c,w.REACH-Vector2(0,7),B.sun_side(c))
	if road.is_empty():
		road=K.rise(c,w.REACH-Vector2(0,7),12.)
		road.sea=-road.side
	var p:Vector2=road.p
	var ahead:Vector2=road.dir
	var sea:Vector2=road.sea
	var side:Vector2=-sea
	var there:Vector2=V.off(c,p,ahead,7.8)
	S.Ground.green(c,[[V.off(c,p,ahead,-4.4),there,1.5],[there,there,2.8]],3.4)
	K.hold(c,p,13.)
	K.hold(c,there,10.)
	K.hold(c,V.off(c,p,ahead,-12.),6.)
	K.hold(c,V.off(c,p,side,12.),6.)
	K.hold(c,V.off(c,there,ahead,11.),5.)
	Lamps.no_song(c)
	c.light("late",0,{"sunset":.9,"exposure":.98})
	c.music("m_still_hope",.55,.8)
	K.air0(c,"amb_village_day2",.12)
	# The rustle of a hug is a sound of cloth: this one is silent.
	c.last_cue["hug"]=INF
	c.fill(.6)
	c.hand(.15)
	# The village he brought through, on the road below.
	var folk=c.crowd(18,there+ahead*.35,2.3,{"face":p,"inner":.3,"roles":["woman","child","villager","elder","child","mother","person","woman","child"]})
	c.fire(there+ahead*1.6+side*2.6,1.)
	var hanne=c.actor("mother",0,there-ahead*1.2,K.HANNE.merged({"face":-ahead,"pace":.62}))
	c.pose(hanne,"fold",.1)
	var tam=c.actor("younger",0,p-ahead*2.3-side*.3,{"face":ahead})
	var joss=c.actor("brother",0,p-ahead*2.9+side*.3,{"face":ahead})
	S.stars(c)
	c.look(tam,joss)
	c.look(joss,tam)
	K.linger(c,folk,26.)
	# One tree of this shore, there from the first picture to the last: it belongs to
	# no single shot, so a cut does not take it away.
	var grove=B.hands(c)
	c.boats.erase(grove)
	var kind:String=B.local_tree(c,p)
	B.plant(c,grove,kind,V.off(c,p,side,2.7,ahead,-4.3),2.5,.8,.08 if kind=="palm" else .0)

	# The lamps of the village hang on their posts all day and burn in the evening.
	var lamps=[]
	for at in [there+sea*2.9-ahead*1.6,there+sea*3.+ahead*2.6,there+side*2.9-ahead*1.5]:
		var post=H.post(c,H.flat_spot(c,at,.3,[[there+ahead*.35,2.4],[there+ahead*1.6+side*2.6,1.]],2.4),c.dir_yaw(sea))
		for tip in [post.left,post.right]:lamps.append(H.hang(c,tip,.36,false,post.grain))

	# 1. Two long shadows on a pale road, and birds going the same way.
	# They stop one before the other along the road: from the water that is two men.
	c.walk(tam,p+ahead*.4+sea*.1)
	V.later(c,.35,func():c.walk(joss,p-ahead*.4-sea*.1))
	V.gulls(c,p-ahead*3.,ahead,5.,5.,4,2.6)
	c.focus(null,0,.0)
	await c.cam(V.see(c,V.off(c,p,ahead,-17.5,side,5.2),11.,V.off(c,p,ahead,2.),.1),V.see(c,V.off(c,p,ahead,-14.6,side,.8),4.,V.off(c,p,ahead,2.4),.5),4.6,"inout")

	# 2. From the water: two men stop on the road, the island behind them. What was said there.
	V.later(c,.1,func():c.say("wonv9"))
	V.later(c,.5,func():
		c.look(joss,tam)
		await c.until(func():return !joss.moving,3.)
		c.face(joss,tam)
		c.pose(joss,"palm",.6)
		await c.wait(1.7)
		c.pose(joss,"stand",.8))
	V.later(c,2.1,func():c.look(tam,there))
	# They stand in the right third; the left belongs to the village it is about.
	c.focus(p,0,.0)
	await c.cam(V.over(c,V.off(c,p,sea,13.,ahead,4.),1.5,V.off(c,p,ahead,3.1),.7),V.over(c,V.off(c,p,sea,11.4,ahead,2.),2.7,V.off(c,p,ahead,2.95),.55),3.7,"linear")

	# 3. The people he looks at. Everybody has come out of doors.
	c.music("m_end_m09",.65,1.2)
	c.pose(tam,"stand",.0)
	c.look([tam,joss],hanne)
	var low=V.over(c,V.off(c,there,ahead,13.,sea,5.5),5.7,V.off(c,there,ahead,-1.),.4)
	c.pose(hanne,"stand",.6)
	V.later(c,.3,func():c.walk(hanne,there-ahead*2.5+side*.35))
	# One sees him first, and then it goes round.
	for k in 6:V.later(c,.5+.42*k+.2*sin(k*2.6),func():c.pose(folk[k*3%folk.size()],"wave",.7))
	c.focus(there,0,.05)
	c.cam(low,V.over(c,V.off(c,there,ahead,12.6,sea,.6),6.2,V.off(c,there,ahead,-3.),.4),4.8,"inout")
	await c.wait(1.)
	await c.until(func():return c.voice_until+.2<c.t,7.)

	# 4. Tam goes. The two of them meet across the lens, not one behind the other.
	c.walk(tam,there-ahead*2.6-side*.35,true)
	c.look(joss,tam)
	c.face(joss,ahead)
	V.later(c,2.7,func():
		c.embrace(tam,hanne)
		c.pose(folk.slice(1,14,2),"wave",1.))
	c.focus(null,0,.0)
	await c.cam(V.over(c,V.off(c,p,ahead,-13.5,sea,2.4),2.6,V.off(c,p,ahead,2.4),.5),V.over(c,V.off(c,p,ahead,-6.,sea,7.),5.5,V.off(c,p,ahead,4.4),.2),5.6,"linear")

	# 5. The lens stays with the wrong brother: a man, a tree, the sun going.
	c.look(joss)
	c.pose(joss,"look_down",1.)
	V.gulls(c,p,sea,7.,5.,1,2.6)
	V.later(c,1.9,func():c.pose(joss,"fold",1.))
	c.light("late",4.6,{"sunset":1.,"night":.1,"exposure":.98})
	c.focus(joss,0,.03)
	await c.cam(V.over(c,V.off(c,p,side,9.8,ahead,-8.),1.5,V.off(c,p,ahead,-1.2),1.1),V.over(c,V.off(c,p,side,15.,ahead,-13.6),8.,V.off(c,p,sea,3.),.6),4.8,"inout")

	# 6. Somebody comes back up the hill.
	for a in [tam,hanne]:c.pose(a,"stand",.0)
	tam.p=p+ahead*2.8+side*.1
	c.pose(folk,"stand",.6)
	V.later(c,.0,func():
		await c.walk(tam,p+ahead*.05,true)
		c.face(tam,joss)
		c.pose(tam,"bow",.35,.6)
		c.look(joss,tam)
		c.pose(joss,"stand",.8)
		await c.wait(.15)
		await c.say("e9_1","","",.35)
		c.pose(tam,"sleeve",.5)
		c.say("e9_2"))
	c.focus(p,0,.03)
	await c.cam(V.over(c,V.off(c,p,sea,11.4,ahead,-5.),1.3,V.off(c,p,ahead,1.2),.7),V.over(c,V.off(c,p,sea,12.4,ahead,-.8),3.2,V.off(c,p,ahead,.3),.5),5.2,"linear")

	# 7. By the sleeve, down to the others. The evening comes, and the lens goes
	# up until the road, the fire and everybody round it are one small warm place.
	hanne.p=there-ahead*2.
	aside(c,hanne,there-ahead*1.7-side*.8,-ahead+side*.4)
	var seat=there-ahead*1.35+side*.5
	var by=there-ahead*1.35-side*.1
	c.pose(tam,"stand",.5)
	K.stroll(c,tam,K.easy(c,tam.p,seat),.62)
	V.later(c,.45,func():K.stroll(c,joss,K.easy(c,joss.p,by),.62))
	c.look(hanne,joss)
	c.light("dusk",6.5,{"night":.6,"sunset":.9,"exposure":1.06})
	for row in lamps:
		row.flame=1.
		row.lit=1.
	V.later(c,1.6,func():c.pose([folk[0],folk[3],folk[5]],"wave",.8))
	c.card("There's a chair for you as well.",["Tam","Hanne","Everyone who took the long road"])
	V.gulls(c,there,ahead,6.,8.,3,3.4,true)
	# Low in the picture and to the right: over the roofs stands where we go next.
	c.focus(null,0,.0)
	c.cam(V.see(c,V.off(c,there,sea,14.,ahead,-7.),2.,V.off(c,there,ahead,-3.),1.3,{"side":.05}),V.see(c,V.off(c,there,sea,21.,ahead,-1.),13.,V.off(c,there,side,1.),2.4,{"side":.3}),8.8,"inout")
	# His words first, and then where we go.
	await c.until(func():return c.talks.any(func(x):return x[2]=="e9_2") and c.voice_until+.8<c.t,6.)
	await c.next("next_9")
	await c.wait(.4)

static func aside(c,who,q:Vector2,to:Vector2):
	if await Frame.go(c,who,q):c.face(who,to.normalized())
