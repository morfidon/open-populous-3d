extends RefCounted
# The same post, the same two lamps, one brother. This time the other one is
# the one who goes. The picture gets wider with every shot, until two sparks on a
# dark shore are all that is left of him.
# Every boat here has its sail up and somebody in it. One that is waiting for
# somebody is not in the picture.
const S=preload("res://stagecraft.gd")
const B=preload("res://stagecraft_b.gd")
const K=preload("res://broll.gd")
const M=preload("res://stage_m10.gd")
const STILLS=[1.,4.8,6.5,9.,11.,14.,17.,19.,21.,23.,26.]
static func run(c):
	var w=c.w
	B.poses(c)
	c.poses["lamps_up"]={"la":Vector3(.7,.2,.5),"lf":Vector3(.1,.9,.5),"ra":Vector3(.7,.2,.5),"rf":Vector3(.1,.9,.5),"head":-.1,"spine":-.05}
	var bay=S.stage_shore(c,w.REACH)
	var sea:Vector2=bay.sea
	var side:Vector2=bay.side
	var p:Vector2=bay.p
	B.hold(c,p,12.)
	B.lift_gate(c,p,18.)
	B.snuff(c,p,14.)
	var fall=B.ash(c,K.go(c,p,sea,3.),900,11.)
	fall.set_shader_parameter("high",6.)
	c.light("ash",0,{"night":.76,"sunset":.62,"vent":.85,"exposure":1.08})
	c.music("m_mid_boat",.65,.4)
	c.place("amb_shore_night",.4)
	c.fill(.5)
	# The sky over the land burns.
	c.glow(K.go(c,p,-sea,7.),4.,Color("ff5a24"),2.,14.,.1)
	# 1. Everybody into anything that floats. The lens runs along the breakers.
	var fleet=[]
	var crew=[]
	for i in 5:
		var q=M.off(c,bay.berth,side,-5.+2.5*i,sea,[1.2,3.6,.4,4.6,1.9][i])
		var b=c.boat(q,(sea+side*.25).normalized(),{"sail":1.,"red":i==3})
		var team=1 if i==3 else 0
		for k in 2:
			crew.append(c.actor(["mother","child","person","elder","woman","child","person","woman","villager","child"][i*2+k],team,b.p))
			c.board(crew.back(),b,k,"bench")
		c.sail(b,M.off(c,q,side,1.6,sea,7.5),13.,"linear")
		fleet.append(b)
	var folk=[]
	for i in 7:
		var q=M.off(c,p,side,-3.8+1.25*i,sea,-.9-.5*(i%3))
		var a=c.actor(["villager","woman","child","person","mother","elder","child"][i],1 if i%3==2 else 0,q,{"face":sea,"lantern":i%3==0})
		folk.append(a)
		c.walk(a,M.off(c,q,side,.4,sea,1.3),i%2==1)
	M.after(c,.5,func():c.say("bt_1"))
	c.focus(null,0,.03)
	await c.cam(M.line(c,M.off(c,bay.berth,side,-9.5,sea,5.),1.1,M.off(c,p,side,-1.),.7,{"fov":38}),M.line(c,M.off(c,bay.berth,side,2.5,sea,10.5),3.1,p,.5,{"fov":37}),5.4,"linear")
	# 2. "I told her to wait." One small boat, and all that sea.
	M.show(folk+crew,false)
	var far=M.off(c,bay.berth,side,1.,sea,17.)
	var drift=c.boat(far,(side+sea*.3).normalized(),{"sail":1.,"size":.72})
	# In the red of the opening, clear of the mast, and with the lamp we are sent to find.
	var pim=c.actor("child",0,far,B.PIM.merged({"cloth":Color(.50,.06,.04)},true))
	c.board(pim,drift,0,"bench")
	c.sail(drift,M.off(c,far,side,1.4,sea,1.2),40.,"linear")
	c.glow(pim,.9,Color("cfdcff"),.75,1.8,.1)
	M.gone(c,fleet)
	fall=B.ash(c,far,700,10.)
	fall.set_shader_parameter("high",6.)
	c.focus(null,0,.02)
	# Never toward the sun: its glint burnt a white hole under the words.
	var yaw:float=no_glint(c,far,c.behind(sea.rotated(-.5)),.27)
	await c.cam({"p":drift,"h":.3,"yaw":yaw,"pitch":5.,"d":7.5,"fov":34,"side":-.18},{"yaw":yaw+.55,"pitch":19.,"d":17.,"side":.0},4.2,"in")
	M.show([pim],false)
	M.gone(c,[drift])
	# 3. The post we have seen before. Two lamps, and only one of them can go.
	B.gallows(c,M.off(c,p,side,-1.1,sea,.2),sea,1.1)
	var joss=c.actor("brother",0,M.off(c,p,side,-.1,sea,.1),{"face":-side,"pose":"hold"})
	var tam=c.actor("younger",0,M.off(c,p,side,-.75,sea,.05),{"face":side})
	var jory=c.actor("child",0,M.off(c,p,side,.5,sea,-1.1),B.JORY.merged({"face":sea}))
	var pair=M.two(c,joss,.42)
	c.look(joss,tam)
	c.look(tam,joss)
	c.glow(M.off(c,p,side,-.5,sea,.9),1.,Color("ffb066"),.8,3.6,.1)
	M.after(c,.5,func():c.say("bt_2"))
	M.after(c,1.1,func():
		pair.to(tam)
		c.pose(tam,"hold",.6)
		c.pose(joss,"stand",.7))
	M.after(c,1.8,func():c.say("bt_3"))
	M.after(c,3.1,func():
		c.say("bt_4")
		c.follow(joss,[M.off(c,p,side,.8,sea,.3),M.off(c,bay.edge,side,1.5,sea,.1)]))
	M.after(c,4.,func():
		c.face(tam,sea)
		c.look(jory,joss))
	var a=M.line(c,M.off(c,p,side,-4.6,sea,-7.6),1.4,M.off(c,p,side,-.2,sea,.6),.8,{"fov":35,"side":-.37})
	K.foreground(c,"rock",.8,{"shot":a,"dist":2.2,"angle":.40,"tall":.9})
	S.stars(c)
	c.focus(tam,0,.05)
	await c.cam(a,M.line(c,M.off(c,p,side,.8,sea,-9.4),3.7,M.off(c,p,side,.5,sea,2.6),.6,{"fov":35,"side":-.37}),7.4,"soft")
	# 4. Away from the land, the third lamp dark in the bow.
	M.show([jory],false)
	var skiff=c.boat(M.off(c,bay.berth,side,1.8,sea,4.6),sea,{"sail":1.,"lantern":false})
	helm(c,joss,skiff)
	c.look(joss,tam)
	c.effect("oars_quiet1",skiff,.4)
	var third=c.lamp(skiff.p,.0,.42,false)
	third.power=1.
	S.drive(c,skiff.node,func():third.at=skiff.node.transform*Vector3(.97,.30,.0))
	c.sail(skiff,M.off(c,bay.berth,side,2.6,sea,16.),17.,"linear")
	c.pose(tam,"lamps_up",.1)
	c.face(tam,sea,true)
	M.after(c,1.,func():c.say("bt_5"))
	c.focus(skiff,0,.03)
	var out:float=c.behind(-sea)
	await c.cam({"p":skiff,"h":.4,"yaw":out-.95,"pitch":6.,"d":9.4,"fov":35,"side":.47},{"yaw":out-.25,"pitch":12.,"d":13.,"side":.42},4.2,"linear")
	# 5. The boat goes out past the lens, and the lens goes out after it. He stays, and gets smaller, and does not put them out.
	c.light("ash",7.,{"night":.88,"sunset":.5,"vent":.8,"exposure":1.08})
	pair.a.size=.5
	pair.b.size=.5
	M.after(c,2.2,func():c.say("bt_6"))
	c.task("v10s",false)
	c.fill(.2)
	c.focus(skiff,0,.0)
	await c.cam(M.line(c,M.off(c,p,side,-3.,sea,16.2),2.9,M.off(c,p,side,.3,sea,2.),.6,{"fov":34,"side":-.05}),M.line(c,M.off(c,p,side,-1.2,sea,23.),6.4,M.off(c,p,side,.6,sea,5.),.3,{"fov":35,"side":-.22}),5.7,"soft")

# He sits in the stern with one hand on the steering oar and looks back at the land.
static func helm(c,who,b):
	# The end of the oar's shaft that comes in over the stern.
	var foot=Vector3(-1.40,.305,-.02)
	var tip=Vector3(-.97,.42,.05)
	var bar=Node3D.new()
	b.node.add_child(bar)
	var y=(tip-foot).normalized()
	var x=y.cross(Vector3.BACK).normalized()
	bar.transform=Transform3D(Basis(x,y,x.cross(y)),(foot+tip)*.5)
	S.part(bar,S.rod(.021,.017,foot.distance_to(tip)),S.paint(Color(.30,.19,.10),.9),Vector3.ZERO)
	c.board(who,b,2,"bench")
	who.yaw=PI
	var hold=func():return b.node.global_transform*(tip-(tip-foot)*.10) if is_instance_valid(b.node) else null
	who.reach(null,hold,.02)

# The view nearest to the wanted one that keeps the sun and the land out of it.
static func no_glint(c,p:Vector2,want:float,half:float)->float:
	var best=INF
	var out=want
	for k in 42:
		var yaw:float=want+(k-21)*.15
		var dir=-Vector2(sin(yaw+half),cos(yaw+half))
		var cost=.05*absf(yaw-want)+1.6*maxf(.0,dir.dot(K.sun_side(c))+.15)
		for x in [-.45,-.2,.0,.2,.45]:
			for d in [4.,7.,10.,14.]:
				if c.w.altitude(K.go(c,p,dir.rotated(x),d))>-.05:cost+=.06
		if cost<best:
			best=cost
			out=yaw
	print("SCENE no glint off ",snappedf(out-want,.01)," cost ",snappedf(best,.01))
	return out
