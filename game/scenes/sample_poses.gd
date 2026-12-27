extends RefCounted
# Every pose in two rows, seen close. For checking a new pose or role.
static func run(c):
	var bay=c.shore(c.g.BASE)
	var p=c.meadow(c.g.BASE,2.8,22.)
	c.clear(p,10.)
	c.light("day",0)
	var ids=c.Cast.POSES.keys()
	var yaw=c.open_yaw(p,.3,6.)
	var right=Vector2(cos(yaw),-sin(yaw))
	var toward=Vector2(sin(yaw),cos(yaw))
	for page in 3:
		var folk=[]
		for i in 9:
			var k=page*9+i
			if k>=ids.size():break
			var a=c.actor("villager",0,p+right*(i-4.)*.5,{"face":(toward+right*.7).normalized(),"pose":ids[k]})
			folk.append(a)
			if ids[k] in ["hold","offer","raise","kneel_offer"]:
				c.give(a,.36,ids[k]!="offer")
				if ids[k]=="offer":c.kindle(a,1.5)
		if page==2:
			var a=c.actor("brother",0,p+right*1.6,{"face":right})
			var b=c.actor("younger",0,p+right*2.1,{"face":-right})
			var walker=c.actor("elder",0,p+right*2.9-toward*.7)
			var runner=c.actor("child",0,p+right*3.2-toward*1.2)
			folk+=[a,b,walker,runner]
			c.embrace(a,b)
			c.walk(walker,p-right*2.4+toward*.7)
			c.walk(runner,p-right*3.-toward*1.2,true)
		c.cut({"p":p,"yaw":yaw,"pitch":7,"d":4.7,"h":.3,"fov":34})
		await c.wait(3.)
		for a in folk:c.dismiss(a)
