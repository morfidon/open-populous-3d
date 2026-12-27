extends RefCounted
# The worked example. It uses every main helper once, in the order a real
# scene would: place, light, cast, move, touch, let go, look up.
static func run(c):
	var g=c.g
	var bay=c.shore(g.BASE)
	var land=-bay.sea
	var beside=bay.side
	c.clear(bay.p,11.)
	c.light("dusk",0)
	c.music("score5",.8)
	# The people. Faces first, extras behind them.
	var elder=c.actor("brother",0,bay.p+land*.2,{"face":bay.sea,"pose":"shade"})
	var crowd=c.crowd(16,bay.p+land*1.4+beside*2.6,1.7,{"face":bay.sea,"lantern":.45})
	var boat=c.boat(bay.p+bay.sea*11.+beside*3.,land,{"sail":1.})
	var younger=c.actor("younger",0,boat.p)
	var kid=c.actor("child",0,boat.p)
	c.board(younger,boat,0,"row")
	c.board(kid,boat,1)
	c.fire(bay.p+land*1.+beside*1.5)
	# 1. A lone figure, then the sail they are waiting for.
	c.title("The Third Lantern","A sample scene",5.)
	c.cam({"p":elder,"yaw":bay.yaw+.5,"pitch":7,"d":2.6,"h":.42,"fov":30,"side":-.3},{"yaw":bay.yaw+.2,"d":3.4,"side":-.34},8.,"soft")
	c.focus(elder,0,.09)
	boat.lamp.size=.5
	c.sail(boat,bay.berth-beside*1.1,13.,"out")
	await c.wait(3.4)
	c.focus(boat,2.2)
	await c.say("wonv1")
	# 2. They recognise each other.
	c.pose(elder,"stand",.5)
	c.look(elder,boat)
	c.cam({"p":boat,"yaw":bay.yaw+PI*.68,"pitch":9,"d":6.4,"h":.5,"fov":30,"side":.2},{"d":4.8,"yaw":bay.yaw+PI*.55},5.,"inout")
	await c.wait(3.)
	c.ashore(younger,bay.edge-beside*.5)
	c.face(younger,elder,true)
	c.cam({"p":bay.p+bay.sea*.4,"yaw":bay.yaw+PI*.5,"pitch":6,"d":4.6,"h":.4,"fov":30,"side":.0},{"d":3.1,"yaw":bay.yaw+PI*.42},7.,"soft")
	c.focus(elder,.6,.08)
	await c.embrace(elder,younger)
	c.face(crowd,elder)
	c.gather(crowd,bay.p+land*.9,2.2,false,0,TAU)
	await c.wait(2.6)
	# 3. Night. Everyone brings a light, the brothers kneel by theirs.
	c.fade(1,.7)
	await c.wait(.8)
	c.light("night",0)
	c.pose([elder,younger],"stand",.1)
	elder.p=bay.p+beside*.24
	younger.p=bay.p-beside*.24
	c.face([elder,younger],bay.sea,true)
	c.dismiss(kid)
	c.give(elder,.6)
	c.pose([elder,younger],"kneel_offer",.1)
	for i in crowd.size():
		if i%2==0:c.give(crowd[i])
		crowd[i].p=bay.p+land*(1.3+.5*(i%3))+beside*((i-7.5)*.42)
		c.face(crowd[i],bay.sea,true)
	c.fade(0,1.)
	c.cam({"p":bay.p,"yaw":bay.yaw+PI-.5,"pitch":5,"d":3.2,"h":.36,"fov":28,"side":.12},{"yaw":bay.yaw+PI-.15,"d":4.4},8.,"soft")
	c.focus(elder,0,.08)
	await c.wait(4.)
	c.release(elder)
	c.pose(younger,"look_up",1.6)
	await c.wait(1.4)
	c.release(crowd.filter(func(a):return a.serial%2==0))
	c.lanterns(420,{"p":bay.p+bay.sea*3.,"r":17.,"over":16.})
	await c.wait(2.4)
	c.say("wonv10")
	# 4. The camera goes with the lights.
	c.pose(crowd,"look_up",1.5)
	await c.cam({"p":bay.p,"yaw":bay.yaw,"pitch":9,"d":5.5,"h":.6,"fov":36,"side":.1},{"pitch":13,"d":15,"h":3.2,"fov":44,"side":.3},14.,"soft")
