extends RefCounted
# The ending of any match that has no scene of its own yet. It uses the narrator's
# recorded last line of the chapter, in one of three tellings chosen by chapter or
# world, so two wins in a row never look the same.
#   lamps    a boat comes home at dusk, the beach lights up, the whole island glows
#   circle   moonlight on a quiet sea, a fire with everybody round it, sparks to stars
#   morning  the empty water before dawn, sails out of the mist, the sun over the island
const S=preload("res://stagecraft.gd")
const B=preload("res://broll.gd")
const E=preload("res://early_shots.gd")
const Home=preload("res://stage_home.gd")
const STILLS=[1.,4.,6.6,9.,12.,15.,18.,21.,24.,27.]
static func run(c):
	var g=c.g
	var story=g.stage_index>=0
	var pick=(g.stage_index if story else g.map_seed)%3
	var line="wonv%d"%(g.stage_index+1) if story else ("wontide" if g.expedition else "wontwin")
	c.clear(g.BASE,16.)
	c.music("m_end_m%02d"%(g.stage_index+1) if story else "m_end_any",.8,.3)
	c.hand(.25)
	match pick:
		0:await lamps(c,line)
		1:await circle(c,line)
		_:await morning(c,line)

# The last words belong to the last picture: they start so that a breath of two seconds is
# left behind them, however long this chapter's line is.
static func words(c,line:String,left:float):
	var clip=c.clip_of(line,true)
	var long:float=clip.get_length() if clip else 4.
	await c.wait(maxf(.3,left-2.4-long))
	c.say(line)

# A small boat late in the evening, and a beach that was waiting for it.
static func lamps(c,line):
	var bay=S.stage_shore(c,c.g.BASE)
	var sea:Vector2=bay.sea
	var side:Vector2=bay.side
	Home.clear(c,bay.p,13.)
	c.light("dusk",0,{"night":.16})
	S.place(c,"amb_shore_night",.14)
	# 1. High over the water: one sail, one long wake, going home.
	var h=B.hands(c)
	var b=c.boat(E.off(c,bay.berth,side,.0,sea,12.5),-sea,{"lantern":true})
	c.board(c.actor("villager",0,b.p),b,2)
	c.board(c.actor("child",0,b.p),b,1)
	E.voyage(c,b,E.off(c,bay.berth,side,.0,sea,12.5),E.off(c,bay.berth,side,.0,sea,5.4),9.)
	E.gulls(c,h,E.off(c,bay.berth,side,-6.,sea,9.),side,13.,7.,2.8,3)
	var home=c.behind(B.bear(c,E.off(c,bay.berth,side,.0,sea,9.),bay.edge))
	c.focus(b,0,.03)
	c.cam({"p":b,"h":.3,"yaw":home+1.25,"pitch":52.,"d":20.,"fov":35,"side":.0,"rise":.0},{"yaw":home+.30,"pitch":13.,"d":11.6,"side":.30,"rise":-.08},6.6,"inout")
	await c.wait(6.6)
	# 2. Along the beach. One lamp after another is lit for it.
	h=B.hands(c)
	c.light("blue",6.,{"night":.60,"sunset":.55,"exposure":1.02})
	var folk=[]
	for i in 7:
		var a=c.actor(["elder","child","woman","villager","mother","child","villager"][i],0,E.sand(c,bay,-3.9+1.3*i,.12+.05*(i%2)),{"face":sea})
		c.give(a,.42,false)
		folk.append(a)
	S.stars(c,folk)
	c.look(folk,b)
	E.voyage(c,b,E.off(c,bay.berth,side,1.6,sea,6.4),E.off(c,bay.berth,side,.4,sea,1.8),7.5,"out")
	c.focus(folk[3],0,.03)
	c.cam(E.from_to(c,E.off(c,bay.edge,side,-9.4,sea,-1.4),1.2,E.off(c,bay.edge,side,-1.4,sea,1.2),.5,{"fov":34}),E.from_to(c,E.off(c,bay.edge,side,-8.4,sea,-5.),2.7,E.off(c,bay.edge,side,.6,sea,.8),.4,{"fov":34}),6.8,"linear")
	for a in folk:
		await c.wait(.62)
		c.kindle(a,.5)
	c.pose(folk[1],"wave",.6)
	await c.wait(2.4)
	# 3. One goes up, and everybody lets go.
	words(c,line,14.4)
	var free=B.free_sky(c,bay.p)
	await B.follow_light(c,{"at":free,"yaw":E.clear_yaw(c,free,8.,2.4,c.behind(sea),.5,true),"light":"blue","tint":{"night":.72,"sunset":.35},"secs":6.6,"more":14})
	E.voyage(c,b,E.off(c,bay.berth,side,2.9,sea,.7),E.off(c,bay.berth,side,2.9,sea,.3),4.,"out")
	# 4. All of it, small and lit, in the dark.
	c.lanterns(220,{"p":bay.p,"r":17.,"over":9.,"size":.6})
	await B.island_out(c,bay.p,{"light":"night","tint":{"night":.80,"sunset":.2},"secs":7.8,"far":3.,"side":.22,"ease":"inout"})

# A quiet sea in moonlight, and a fire over it.
static func circle(c,line):
	var p=c.meadow(c.g.BASE+Vector2(3,2),2.6)
	c.Ground.green(c,[[p,p,2.4],[p,p+Vector2.from_angle(.9)*5.5,.9]])
	Home.clear(c,p,9.)
	c.light("night",0,{"night":.76,"sunset":.2,"exposure":1.04})
	S.place(c,"amb_fire_small",.18)
	c.fire(p,1.15)
	c.glow(p,1.1,Color("ff9b4a"),1.1,5.)
	# 1. The sea lies quiet in the moonlight, nobody has to look at it tonight. (Every wood
	# near a base had a rock or the foot of a gate right before the glass.)
	await B.surf(c,{"near":p,"light":"","secs":5.6,"birds":1,"fov":36.})
	# 2. Over the bushes the fire, and somebody who is late.
	var h=B.hands(c)
	var yaw=c.open_yaw(p,.2,9.)
	var ring=c.ring(10,p,1.7,PI*.5-yaw-.4+.6,PI*.5-yaw-.4+TAU-.6)
	var folk=[]
	var kinds=["elder","woman","child","villager","mother","child","villager","woman"]
	for i in ring.size():folk.append(c.actor(kinds[i%8],0,ring[i],{"face":p,"pose":"sit" if i%3 else "stand"}))
	var ways=[1.95,-1.95].map(func(x):return Vector2(sin(yaw+.6+x),cos(yaw+.6+x)))
	var climb=ways.map(func(d):return absf(c.w.altitude(p+d*5.)-c.w.altitude(p))+absf(c.w.altitude(p+d*3.2)-c.w.altitude(p)))
	var way:Vector2=ways[0] if climb[0]<=climb[1] else ways[1]
	var late=c.actor("younger",0,p+way*5.6,{"face":p})
	c.give(late,.4)
	S.stars(c)
	c.walk(late,p+way*1.95)
	var a2={"p":p,"yaw":yaw+.85,"pitch":9.,"d":14.,"h":.4,"fov":33,"side":.38,"rise":.0}
	B.foreground(c,"shrub",-.9,{"shot":a2,"dist":2.1,"angle":.42,"hands":h})
	c.focus(p,0,.04)
	c.cam(a2,{"yaw":yaw+.15,"pitch":24.,"d":16.,"side":.38},7.2,"inout")
	words(c,line,20.8)
	await c.wait(5.6)
	c.look(folk,late)
	c.pose(folk.filter(func(a):return a.serial%3==0),"wave",.8)
	await c.wait(1.6)
	# 3. The village behind them, door by door.
	await B.village_evening(c,{"light":"","to":"","secs":5.8,"folk":5})
	# 4. Straight up over the fire: a ring of people, sparks, and then lamps past the lens.
	h=B.hands(c)
	c.look(folk)
	for a in folk+[late]:
		c.pose(a,"look_up",1.6)
	S.sparks(c,p,70,5.)
	c.lanterns(150,{"p":p,"r":11.,"over":10.,"from":"land","size":.55})
	c.focus(p,0,.0)
	await c.cam({"p":p,"yaw":yaw-.5,"pitch":32.,"d":12.,"h":.2,"fov":34,"side":.30,"rise":.0},{"yaw":yaw+.55,"pitch":70.,"d":27.,"side":.30},7.8,"inout")

# The night is over. Sails come out of the mist, and nobody has to count them twice.
static func morning(c,line):
	var bay=S.stage_shore(c,c.g.BASE)
	var sea:Vector2=bay.sea
	var side:Vector2=bay.side
	Home.clear(c,bay.p,13.)
	c.light("blue",0,{"night":.56,"sunset":.5,"exposure":1.})
	S.place(c,"amb_shore_night",.12)
	# 1. The empty water before the first light, gulls that wake. (A tree on a hill, all of it
	# out of focus and the sails already behind it, told nobody anything.)
	await B.surf(c,{"place":bay,"light":"","secs":5.6,"birds":3,"fov":36.,"bed":false})
	# 2. Three boats out of the grey, low over the water.
	var h=B.hands(c)
	c.light("dawn",10.,{"night":.10,"sunset":.75,"exposure":.96})
	var boats=[]
	for i in 3:
		var from=E.off(c,bay.berth,side,2.6*i-2.6,sea,12.6+3.*i)
		var b=c.boat(from,-sea,{"lantern":true})
		c.board(c.actor("villager",0,b.p),b,2)
		c.board(c.actor("child" if i%2 else "woman",0,b.p),b,1)
		boats.append(b)
		E.voyage(c,b,from,E.off(c,bay.berth,side,2.2*i-2.2,sea,6.8+2.8*i),8.)
	var home=c.behind(B.bear(c,E.off(c,bay.berth,side,.0,sea,10.),bay.edge))
	c.focus(boats[1],0,.03)
	await c.cam({"p":boats[1],"h":.3,"yaw":home+PI-.75,"pitch":5.,"d":15.,"fov":34,"side":.14,"rise":-.10},{"yaw":home+PI-1.45,"pitch":18.,"d":18.},6.6,"linear")
	# 3. The beach: they see them, they run down.
	h=B.hands(c)
	var folk=[]
	for i in 6:
		var a=c.actor(["mother","child","villager","woman","child","elder"][i],0,E.off(c,bay.p,side,-3.4+1.35*i,sea,-2.2-.5*(i%2)),{"face":sea})
		folk.append(a)
	S.stars(c,folk)
	for i in 3:E.voyage(c,boats[i],E.off(c,bay.berth,side,2.2*i-2.2,sea,6.4+(i%2)),E.off(c,bay.berth,side,2.*i-2.,sea,.5+.5*(i%2)),8.4,"out")
	var stands=[]
	for q in [Vector2(-5.6,-10.5),Vector2(5.6,-10.5),Vector2(-7.6,-8.6),Vector2(7.6,-8.6),Vector2(.0,-11.5)]:stands.append(E.off(c,bay.edge,side,q.x,sea,q.y))
	var stand=E.free_of_roofs(c,stands,bay.edge)
	var a3=E.from_to(c,stand,1.9,E.off(c,bay.edge,side,.0,sea,1.6),.4,{"fov":35})
	B.foreground(c,"shrub",-.95,{"shot":a3,"dist":2.4,"angle":.46,"hands":h})
	c.focus(folk[2],0,.03)
	for i in 6:c.walk(folk[i],E.sand(c,bay,-3.2+1.28*i,.1),i in [1,4,2])
	c.cam(a3,E.from_to(c,stand,5.2,E.off(c,bay.edge,side,.0,sea,2.6),.3,{"fov":35}),7.4,"inout")
	words(c,line,15.2)
	await c.wait(4.2)
	c.pose(folk,"wave",.8)
	await c.wait(3.2)
	# 4. The sun has the whole island.
	h=B.hands(c)
	E.gulls(c,h,E.off(c,bay.edge,side,-8.,sea,3.),(side+sea*.2).normalized(),20.,9.,3.6,6)
	c.focus(null,0,.0)
	await c.cam(E.from_to(c,E.off(c,bay.edge,side,8.4,sea,12.),2.8,bay.edge,.3,{"fov":35,"side":.18}),E.from_to(c,E.off(c,bay.edge,side,11.,sea,17.),13.,bay.p,.0,{"fov":36,"side":.24}),7.8,"inout")
