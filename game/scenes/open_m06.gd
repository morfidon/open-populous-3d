extends RefCounted
# "Two seats". A wall of rock with its head in the cloud. A very small basket. And
# then what no path leads to: the island above the clouds.
const S=preload("res://stagecraft.gd")
const B=preload("res://stagecraft_b.gd")
const W=preload("res://broll.gd")
const X=preload("res://broll_se.gd")
const STILLS=[.8,4.,7.4,9.5,12.5,15.,18.,21.,24.,26.,29.,32.]
const WHITE=Color(.90,.84,.84)
static func run(c):
	var w=c.w
	var g=c.g
	var top:Vector2=w.CROWN
	B.poses(c)
	c.light("first",0,{"night":.26,"sunset":.85,"exposure":.9})
	c.music("m_open_dread",.5,1.)
	B.air0(c,"amb_summit1",.22)
	c.hand(.25)
	c.fill(.5)
	# 1. A small sail runs along the foot of the wall, and the lens climbs: up, up,
	# into the cloud. There is no path.
	var wall=B.cliff(c,top)
	var out:Vector2=wall.dir
	var along=Vector2(-out.y,out.x)
	B.hold(c,top+out*(wall.d+2.),6.)
	# Nobody has ever built anything up there.
	S.vacate(c,Vector2(999,999),top,9.)
	bare(c,top,17.)
	var level=w.altitude(top)-.75
	var far=top+out*(wall.d+7.)
	var sun:Vector3=w.frame(top).inverse()*W.sun_vec(c,top)
	var cloud=B.mist(c,top,level,Color(.98,.86,.84),1.8,{"shade":Color(.62,.54,.68),"sun":sun,"lump":1.,"knit":.01,"tall":1.3,"hang":.9,"reach":15.,"clear":5.},248.)
	var foot=top+out*(wall.d+1.9)
	var raft=c.boat(foot-along*5.,along,{"sail":1.,"lantern":false,"size":.9})
	var crew=[c.actor("villager",0,foot),c.actor("person",0,foot)]
	c.board(crew[0],raft,0,"row")
	c.board(crew[1],raft,2,"bench")
	c.sail(raft,foot-along*.2,10.,"linear")
	S.stars(c)
	var h=W.hands(c)
	X.ring(c,h,w.up(foot)*(w.R+2.1),2.3,3,.42,.6,.7)
	c.focus(null,0,.0)
	# People fit into this boat; the lens stands back as far as it is bigger, and
	# keeps it on the right third: the wall is what the picture is about.
	var shore=far+out*3.
	c.cam(W.lens(c,w.spot(shore-along*1.6,.62),w.spot(foot-along*1.2,.55),{"fov":36}),
		W.lens(c,w.spot(shore+out*.6+along*1.4,2.5),w.up(top+out*(wall.d-1.4))*(w.R+level-.9),{"fov":45}),8.7,"inout")
	await c.wait(.1)
	c.say("o6_1")
	# The words are over before the picture is white.
	await c.wait(7.3)
	c.fade(1.,1.1,WHITE)
	await c.wait(1.2)
	# 2. What there is to do it with.
	raft.node.visible=false
	X.off(crew)
	X.sheet_of(c,"ValleyMist",false)
	c.light("first",0,{"night":.10,"sunset":.6,"exposure":.96})
	var p:Vector2=c.meadow(g.BASE+Vector2(4,3),2.2,9.)
	B.hold(c,p,7.)
	var yaw=c.open_yaw(p,.3,7.)
	var right=S.right_of(yaw)
	var into=S.into(yaw)
	S.Ground.green(c,[[p+into*.6,p-into*4.8,1.8]])
	var ground:float=maxf(.0,w.altitude(p))
	var stay=func(_t):return w.spot(p)
	var air=X.balloon(c,stay)
	air.heading=yaw+.4
	var joss=c.actor("brother",0,p-right*1.7-into*.7,{"face":right})
	var nav=c.actor("navigator",0,p-right*2.3-into*.4,{"face":right})
	var folk=[]
	for i in 5:folk.append(c.actor(["person","woman","child","villager","elder"][i],0,p+right*[1.5,2.1,1.7,-1.0,2.7][i]+into*[.9,.3,-.2,1.6,1.1][i],{"face":p}))
	S.stars(c)
	c.look([joss,nav]+folk,air)
	c.walk(joss,p-right*.42-into*.32)
	c.walk(nav,p-right*.80-into*.14)
	c.fade(.0,.9,WHITE)
	var a2=W.lens(c,w.spot(p-into*7.2-right*2.1,.7),w.spot(p,1.0),{"fov":36})
	c.cam(a2,W.lens(c,w.spot(p-into*7.6+right*1.5,2.7),w.spot(p,1.25),{"fov":36}),5.4,"inout")
	await c.wait(3.)
	await c.say("o6_2","","",.1)
	await c.wait(.7)
	# Gulls going out to sea, as long as it takes two people to climb into a basket.
	await W.bird(c,{"light":"","near":p,"to":W.go(c,p,-into,17.),"dir0":-into,"secs":1.6,"birds":3,"d":4.6})
	# 3. They sit in it, and it leaves the grass. The lens rises with them, and the village sinks away.
	joss.token+=1
	joss.moving=false
	joss.go("idle")
	nav.token+=1
	nav.moving=false
	nav.go("idle")
	air.riders=[joss,nav]
	c.face(joss,-into,true)
	c.face(nav,(right-into).normalized(),true)
	c.look([joss,nav],top)
	var lift=X.way(c,[[p,ground+.0],[p+into*.2,ground+1.5],[p+into*1.0+right*.4,ground+3.1],[p+into*2.+right*.8,ground+5.4]],7.2,"in")
	air.fly(func(t:float)->Vector3:return lift.call(maxf(.0,t-.3)))
	# One after the other sees that it really flies.
	for i in folk.size():wave(c,folk[i],[.2,1.5,.7,2.3,3.1][i])
	c.cam({"p":air,"h":1.15,"yaw":yaw+.9,"pitch":-1.,"d":8.6,"fov":36,"side":.10},{"yaw":yaw-.22,"pitch":27.,"d":9.6,"h":1.0,"side":-.06},6.2,"linear")
	c.focus(air,0,.02)
	await c.wait(.9)
	c.say("o6_3")
	await c.wait(5.3)
	# 4. How small two seats are, and how big the rock.
	X.off(folk)
	X.sheet_of(c,"ValleyMist",true)
	c.light("first",0,{"night":.16,"sunset":.9,"exposure":.92})
	# The cloud keeps to the rock, the balloon stays before it and solid.
	S.Cloud.put(cloud,"reach",9.7)
	var near=top+out*(wall.d+3.5)
	air.fly(X.way(c,[[near-along*3.4,2.1],[near-along*1.5,2.3],[near-along*.2,level-.4],[near+along*.8,level+.6]],6.4))
	c.cam(W.lens(c,w.spot(far+out*11.5+along*3.4,1.1),w.spot(near-along*.9,1.3),{"fov":38}),
		W.lens(c,w.spot(far+out*10.5-along*.6,3.2),w.up(near)*(w.R+level-.1),{"fov":38}),5.,"linear")
	c.focus(null,0,.0)
	await c.wait(4.)
	c.fade(1.,.9,WHITE)
	await c.wait(1.)
	# 5. Through it. Above it is another sea, and one island in it: there they have to go.
	X.sheet_of(c,"ValleyMist",false)
	B.hold(c,top,8.5)
	c.light("dawn",0,{"night":.06,"sunset":.8,"exposure":.95})
	var peak:Vector2=B.hilltop(c,top,5.)
	var high:float=w.altitude(peak)-.75
	var ray:Vector3=w.frame(peak).inverse()*W.sun_vec(c,peak)
	S.cloud_sea(c,peak,high,ray,40.,[],{"shine":Vector3(1.20,.92,.74),"body":Vector3(.60,.46,.56),"deep":Vector3(.30,.24,.38),"haze":Vector3(.72,.52,.52),"breath":.3})
	var s:Vector2=W.sun_side(c)
	var q=W.left(s)
	# The balloon comes up out of the white between the lens and the island, and stays
	# under the order that stands in the sky.
	var from=func(d:float,x:float,up:float)->Vector3:return X.flat(c,peak,(s*d+q*x).normalized(),Vector2(d,x).length(),high+up)
	# On the right of the gate from the first moment to the last: the gate is what the words are about.
	var climb=[from.call(-8.5,.4,-2.2),from.call(-8.,-.1,-.4),from.call(-7.3,-.8,1.0),from.call(-6.2,-1.6,1.7),from.call(-5.,-2.3,2.0)]
	air.fly(func(t:float)->Vector3:
		var x=clampf(t/9.4,.0,1.)*3.999
		var i=int(x)
		return climb[i].cubic_interpolate(climb[i+1],climb[i-1] if i else climb[0]*2.-climb[1],climb[i+2] if i<3 else climb[4]*2.-climb[3],x-i))
	var h5=W.hands(c)
	# In the free sky, clear of the balloon and of the gate.
	X.ring(c,h5,from.call(3.,-10.,4.2),2.6,4,.3,2.2)
	c.fade(.0,1.,WHITE)
	c.cam(W.lens(c,from.call(-27.,6.,1.6),from.call(-4.,.6,1.4),{"fov":30}),W.lens(c,from.call(-24.5,-2.4,5.0),from.call(-3.,.6,2.9),{"fov":31}),9.,"linear")
	await c.wait(.7)
	await c.task("v6a")
	await c.wait(.8)

# A sheer wall: nothing grows on it, only on the flat shore and on the top.
static func bare(c,top:Vector2,r:float):
	var steep=[]
	var all=c.w.props+c.g.climate.woods
	if is_instance_valid(c.w.groves):all+=c.w.groves.brush
	for o in all:
		if o.p.distance_to(top)<r and W.steepness(c,o.p,.5)>.3:steep.append(o.p)
	for q in steep:S.clear(c,q,.05)
	print("SCENE open_m06 bare wall ",steep.size())

static func wave(c,a,after:float):
	await c.wait(after)
	if !c.dead:c.pose(a,"wave",.8)
