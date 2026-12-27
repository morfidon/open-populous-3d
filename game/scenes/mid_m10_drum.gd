extends RefCounted
# A strip of beach with the sea on three sides, and the old woman who never
# stopped. We come to her over the water, the way her sons should have come.
const S=preload("res://stagecraft.gd")
const B=preload("res://stagecraft_b.gd")
const K=preload("res://broll.gd")
const M=preload("res://stage_m10.gd")
const STILLS=[1.5,4.,6.,9.,11.5,15.,18.,21.,23.,26.,29.,31.]
static func run(c):
	var g=c.g
	B.poses(c)
	c.poses.spent={"spine":.42,"head":.55}
	var boy=bool(B.recall(c,"boy7",true))
	var bay=S.stage_shore(c,g.RED,3.5)
	var sea:Vector2=bay.sea
	var side:Vector2=bay.side
	var p:Vector2=M.off(c,bay.p,sea,.1)
	B.hold(c,bay.p,12.)
	# Every lamp of the map: a roof fire far off would hang over the edge of the sea.
	B.snuff(c,bay.p,400.)
	c.light("night",0,{"night":.84,"sunset":.5,"vent":.3,"exposure":1.1})
	c.music("m_mid_drum",.65,.4)
	c.fill(.5)
	c.hand(.25)
	var drum=B.drum(c,K.go(c,p,sea,.2),c.dir_yaw(sea))
	var under=S.shadow(c,K.go(c,p,sea,.2),.0,Vector2(.95,.95),.62)
	var gran=c.actor("old_woman",1,K.go(c,p,-sea,.055),{"face":sea,"size":.262,"stoop":.46,"pose":"drum_down","cloth":Color(.42,.40,.41)})
	c.glow(M.off(c,p,side,-.6,sea,.4),1.1,Color("ff8a4a"),.9,4.4,.1)
	var folk=c.crowd(20,M.off(c,p,sea,-1.9),2.6,{"team":1,"face":p,"inner":1.1,"gap":.5,"roles":["woman","child","person","elder","mother","child","person","villager"]})
	folk=B.level_only(c,folk)
	for a in folk.duplicate():
		if a.p.distance_to(gran.p)<1.3:
			folk.erase(a)
			c.dismiss(a)
	for i in folk.size():
		if i%3==0:c.pose(folk[i],"sit",.1)
		elif i%5==1:c.pose(folk[i],"cradle",.1)
	for q in [[-3.1,-1.2],[2.9,-1.9]]:B.embers(c,M.off(c,p,side,q[0],sea,q[1]),.55,.9)
	var lad=c.actor("child",1,M.off(c,p,side,-1.7,sea,-.7),{"face":drum.node.position,"size":.2,"cloth":Color(.4,.03,.02)}) if boy else null
	var joss=c.actor("brother",0,M.off(c,p,side,7.6,sea,-.1),{"face":-side})
	var tam=c.actor("younger",0,M.off(c,p,side,8.3,sea,-.5),{"face":-side})
	c.give(joss,.36)
	c.give(tam,.36)
	c.look(folk,drum.node.position)
	B.hands_on(c,gran,drum,.01)
	var beat0=[true]
	pulse(c,gran,drum,beat0)
	S.stars(c)
	# 1. Over the water, low and fast, after a sound.
	var h=K.hands(c)
	K.moon(c,h,K.go(c,p,sea,17.),1.4,-sea.rotated(.24),11.)
	M.gulls(c,h,M.off(c,p,side,5.,sea,12.),(-side-sea*.4).normalized(),11.,7.,2.2,2)
	c.focus(null,0,.02)
	await c.cam(M.line(c,M.off(c,p,side,-6.,sea,23.),.8,p,.9,{"fov":36}),M.line(c,M.off(c,p,side,-1.5,sea,11.),2.1,p,.4,{"fov":35}),4.4,"out")
	# 2. All that is left of a people, round one drum. Two lamps come along the sand.
	c.walk(joss,M.off(c,p,side,2.05,sea,.05),false,1.)
	c.walk(tam,M.off(c,p,side,2.65,sea,-.2),false,1.)
	M.after(c,1.1,func():
		c.look(folk,joss)
		c.say("dr_1"))
	M.after(c,3.8,func():c.say("dr_2"))
	c.focus(null,0,.02)
	await c.cam(M.line(c,M.off(c,p,side,-5.2,sea,-9.),6.6,M.off(c,p,sea,.6),.2,{"fov":34}),M.line(c,M.off(c,p,side,-8.8,sea,-3.6),3.4,M.off(c,p,side,.8,sea,.2),.5,{"fov":35}),5.6,"linear")
	# 3. "Our boats." The beach they went out from, and nothing on it.
	var all=folk+[gran,joss,tam]+([lad] if lad else [])
	M.show(all,false)
	drum.node.visible=false
	if under:under.visible=false
	M.after(c,.4,func():c.say("dr_3"))
	# Two gulls, one well behind and under the other: side by side they were one bird
	# with four wings, for the lens looks along their way.
	var coast=K.begin(c,{"near":K.go(c,g.RED,side,15.),"light":"night","tint":{"night":.84,"sunset":.5,"exposure":1.1},"wreck":false,"birds":0,"secs":5.1,"seed":2},"dusk")
	coast.place=K.strand(c,coast)
	h=K.hands(c)
	two_gulls(c,h,coast)
	await K.surf(c,coast)
	M.show(all,true)
	drum.node.visible=true
	if under:under.visible=true
	# 4. "Some came in." Three sails with a light each, out of the dark, towards us.
	c.look([joss,tam],K.go(c,p,sea,10.))
	# They come in slantwise, so that one looks into every boat and sees who sits there.
	h=K.hands(c)
	var lane:Vector2=M.off(c,p,sea,17.)
	# From left to right or the other way round: where the sea is open behind them.
	var over:Vector2=side if land_in(c,lane,side,sea)<=land_in(c,lane,-side,sea) else -side
	for i in 3:
		var q=M.off(c,lane,over,[-3.9,.5,3.8][i],sea,[.4,4.9,1.7][i])
		var way:Vector2=(-sea+over*[.95,1.1,.85][i]).normalized()
		var b=c.boat(q,way,{"sail":1.,"red":i!=1})
		h.own(b)
		var who=c.actor(["person","villager","woman"][i],1 if i!=1 else 0,q)
		c.board(who,b,1)
		h.own(who)
		var two=c.actor(["mother","elder","child"][i],1 if i!=1 else 0,q)
		c.board(two,b,0)
		h.own(two)
		c.sail(b,K.go(c,q,way,4.2),11.,"linear")
	K.moon(c,h,K.go(c,lane,-sea,8.),1.6,sea.rotated(.2),9.)
	M.after(c,.4,func():c.say("dr_4"))
	c.focus(lane,0,.03)
	# Her drum is still heard here; the next stroke is the one we see.
	M.after(c,4.7,func():beat0[0]=false)
	await c.cam(M.line(c,M.off(c,lane,over,-1.2,sea,-10.6),2.4,M.off(c,lane,over,.5,sea,1.4),.7,{"fov":35}),M.line(c,M.off(c,lane,over,-3.3,sea,-10.2),3.3,M.off(c,lane,over,1.4,sea,.4),.6,{"fov":35}),6.,"linear")
	# 5. She may stop. From her side of the drum: one last stroke, the hand goes up
	# once more, comes down without a sound, and both arms sink. Then only the sea, and
	# along it one small lamp after another: so that they still see which way.
	c.look(gran,joss)
	c.look([joss,tam],gran)
	var pts=[]
	for i in 11:
		var x=(i+1)/2*.95*(1. if i%2 else -1.)
		pts.append(M.off(c,K.edge_of(c,M.off(c,p,side,x-.3),sea,.10),sea,-.1))
	c.task("v10t",false)
	M.after(c,.35,func():B.stroke(c,gran,drum,true,.8))
	M.after(c,2.1,func():c.say("dr_5"))
	M.after(c,2.6,func():
		gran.set_pose("drum_up",.6)
		B.swing(c,drum,.13,.6))
	M.after(c,3.4,func():
		gran.set_pose("drum_down",.8)
		B.swing(c,drum,.0,.8))
	M.after(c,4.3,func():
		gran.let_go(1.3)
		gran.set_pose("spent",1.6)
		c.look(gran))
	M.after(c,4.9,func():c.look(folk+[joss,tam],K.go(c,p,sea,12.)))
	M.row_of_lamps(c,pts,.32,3.2,.22)
	if lad:M.after(c,4.6,func():c.walk(lad,M.off(c,gran.p,side,-.3,sea,-.1)))
	c.focus(null,0,.0)
	var near=M.line(c,M.off(c,p,side,-6.1,sea,3.5),1.7,M.off(c,p,sea,.1),.35,{"fov":33})
	var by=M.line(c,M.off(c,p,side,-5.4,sea,4.7),1.8,M.off(c,p,sea,.1),.35,{"fov":33})
	await c.cam(near,by,4.7,"linear")
	await c.cam(null,M.line(c,M.off(c,p,side,-.6,sea,15.5),5.6,p,.3,{"fov":36}),2.9,"in")

static func pulse(c,gran,drum,on:Array):
	while c.running() and on[0]:
		await B.stroke(c,gran,drum,true,.8)
		var t0=c.t
		while c.running() and on[0] and c.t<t0+1.5:await c.beat

# One after the other on the same way, the second lower and to the seaward side.
static func two_gulls(c,h,o:Dictionary):
	var s=o.place
	var a=K.edge_of(c,K.go(c,s.p,s.side,-3.6),s.sea,.02)
	var look=K.bear(c,a,K.edge_of(c,K.go(c,s.p,s.side,5.6),s.sea,.02)).lerp(s.sea,.10).normalized()
	var mid=K.go(c,s.p,look,7.)
	var side:Vector2=-K.left(look)
	for i in 2:
		var late=i*1.15
		var high=1.3-.42*i
		K.flock(c,h,func(t:float)->Vector3:
			var k=(t-late)/5.1-.42
			var q=K.go(c,K.go(c,mid,side,k*8.75),look,1.6*sin(k*2.2)+.5*late)
			return c.w.up(q)*(c.w.R+maxf(.0,c.w.altitude(q))*.4+high+.45*sin(k*3.+1.)),1,.85)

# How much land lies under and behind three boats that cross over to `over`.
static func land_in(c,lane:Vector2,over:Vector2,sea:Vector2)->float:
	var sum=.0
	for x in range(-7,9):
		for y in range(-5,15):sum+=maxf(.0,c.w.altitude(M.off(c,lane,over,x,sea,y))+.25)*(3. if y<8 else 1.)
	print("SCENE land behind the boats ",snappedf(sum,.1))
	return sum
