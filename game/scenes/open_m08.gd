extends RefCounted
# "Eleven". A bay of empty moorings in a red dawn. What belongs there lies dark
# under red lamps at the other end of the water. One woman has counted.
const S=preload("res://stagecraft.gd")
const K=preload("res://stagecraft_b.gd")
const B=preload("res://broll.gd")
const V=preload("res://shots_sf.gd")
const STILLS=[1.5,5.,7.5,11.,12.5,15.,16.5,18.5,21.,24.]
static func run(c):
	K.warm(c)
	K.poses(c)
	var bay=S.stage_shore(c,c.g.BASE)
	var sea:Vector2=bay.sea
	var side:Vector2=bay.side
	# The far end of the moorings is where the light comes from.
	if side.dot(B.sun_side(c))<.0:side=-side
	K.hold(c,bay.p,11.)
	c.light("dawn",0,{"night":.26,"sunset":1.,"spring":.0,"exposure":1.})
	c.music("m_open_dread",.55,1.)
	c.fill(.5)
	c.hand(.25)
	# Twelve posts along the water's edge, rope round each, nobody tied to them.
	var posts=[]
	for i in 12:
		var q=B.edge_of(c,B.go(c,bay.edge,side,(i-5.5)*.98),sea,.02)
		q=B.go(c,q,sea,.35+.3*(i%2))
		posts.append(q)
		K.post(c,q,c.dir_yaw(sea),.62+.07*(i%3))
	var hanne=c.actor("mother",0,V.off(c,bay.p,sea,.2,side,.98),K.HANNE.merged({"face":sea,"pose":"fold"}))
	var joss=c.actor("brother",0,V.off(c,bay.p,sea,-2.6,side,3.4),{"face":-side})
	for a in [hanne,joss]:a.set_visible(false)
	S.stars(c)
	c.place("amb_shore_night",.12)

	# 1. Along the empty moorings into the red. Aimed at the far posts: the watchtower
	# on the right stays out of this picture.
	V.gulls(c,posts[8],side,4.,6.4,3,1.5)
	c.cam(V.see(c,V.off(c,posts[0],sea,3.4,side,-4.6),1.,posts[9],.5),V.see(c,V.off(c,posts[2],sea,4.6,side,-1.2),2.3,posts[9],.35),6.4,"inout")
	c.focus(posts[4],0,.04)
	await c.wait(.9)
	c.say("o8_1")
	await c.wait(5.5)

	# 2. Where the boats are: twelve dark hulls under red lamps.
	var far=S.stage_shore(c,c.w.REACH,5.,26.,false)
	var out:Vector2=far.sea
	var along:Vector2=far.side
	K.hold(c,far.p,10.)
	c.light("dawn",0,{"night":.5,"sunset":.78,"spring":.0,"exposure":1.04})
	# Clear of the cliff on the right: a bow in the rock leaves its head in the air.
	V.dark_fleet(c,V.off(c,far.berth,out,1.4,along,1.1),out,along)
	for i in 3:
		var q=V.off(c,far.p,out,-.3-.5*(i%2),along,(i-1)*2.7)
		var who=c.actor("guardian",1,q,{"face":out})
		var lamp=c.give(who,.20)
		lamp.red=true
		lamp.goal=.5
		if i==1:c.walk(who,V.off(c,q,along,3.),false,.4)
	c.fire(V.off(c,far.p,out,-1.7,along,-1.2),.9)
	K.mist(c,far.berth,.24,Color(.86,.62,.56),.22)
	c.cam(V.see(c,V.off(c,far.berth,out,11.,along,-7.5),1.6,V.off(c,far.berth,out,1.6),.3),V.see(c,V.off(c,far.berth,out,11.5,along,3.5),4.6,V.off(c,far.berth,out,1.2),.2),4.7,"linear")
	# On the sterns nearest to us: this is the one picture of what we go for, and the
	# lens keeps everything behind its point sharp much longer than what lies before it.
	c.focus(V.off(c,far.berth,out,7.6,along,1.1),0,.0)
	await c.wait(4.6)

	# 3. One small woman at the end of a long row of posts. She has counted.
	c.light("dawn",0,{"night":.2,"sunset":1.,"spring":.05,"exposure":1.})
	for a in [hanne,joss]:a.set_visible(true)
	c.walk(joss,V.off(c,bay.p,sea,-.2,side,1.5))
	c.look(hanne,posts[10])
	c.cam(V.see(c,V.off(c,bay.edge,sea,12.5,side,4.6),1.3,V.off(c,bay.p,sea,.3,side,1.2),.6),V.see(c,V.off(c,bay.edge,sea,9.6,side,-1.2),2.,V.off(c,bay.p,sea,.3,side,.4),.5),4.4,"linear")
	c.focus(hanne,0,.04)
	await c.wait(.5)
	c.say("o8_2")
	await c.wait(3.7)

	# 4. Two boats without a light, straight into the morning. What we promised, and
	# what to do about it.
	c.light("dawn",0,{"night":.18,"sunset":1.,"spring":.0,"exposure":.92})
	var dir:Vector2=B.sun_side(c)
	var p:Vector2=B.water(c,{"near":c.g.BASE,"dir":dir,"seed":0},14.)
	var left=B.left(dir)
	for i in 2:
		var b=c.boat(V.off(c,p,dir,9.5+2.7*i,left,.5-1.9*i),dir,{"sail":1.,"lantern":false})
		c.board(c.actor("person",0,b.p),b,0,"row")
		c.board(c.actor("villager",0,b.p),b,1,"row")
		c.sail(b,V.off(c,b.p,dir,6.5),14.,"linear")
	# No birds here: they flew through the words of the order.
	K.cue(c,"oars_quiet1",null,.9)
	# The sails stay under the words of the order.
	c.cam(B.horizon(c,V.off(c,p,dir,.0,left,2.2),.95,dir.rotated(-.03),{"sun":7.,"lift":5.,"fov":34.}),B.horizon(c,V.off(c,p,dir,1.5,left,-1.6),3.9,dir.rotated(.04),{"sun":5.5,"lift":3.6,"fov":36.}),9.4,"inout")
	c.focus(null,0,.03)
	await c.wait(.4)
	await c.task("v8a")
	await c.wait(.7)
