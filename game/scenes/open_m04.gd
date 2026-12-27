extends RefCounted
# "Three smokes". One flight along three fires, each weaker than the one before.
# Red sails on the same evening. And then lights in the wood that are not ours.
#   1  0.0  over the snow from smoke to smoke, towards the last light of the day
#   2  7.2  the red fleet runs in through the snowfall
#   3 12.6  between the trees: a fire that is going out, somebody small beside it
#   4 16.7  up from the ember, until the red lanterns come out of the wood
#   5 21.5  home: smoke, lamps beside the doors, not one bed too many. The order.
const S=preload("res://stagecraft.gd")
const B=preload("res://broll.gd")
const X=preload("res://broll_sd.gd")
const STILLS=[1.5,6.9,12.,16.,18.,21.,23.,27.,30.5]
const DUSK={"night":.38,"sunset":.62,"rain":.45,"exposure":.96}
static func run(c):
	var g=c.g
	var spots=[]
	for q in c.w.profile.get("camps",[]):spots.append(q if q is Vector2 else q.get("p",g.BASE))
	if spots.size()<3:spots=[g.gates[0].p+Vector2(3,2),g.gates[1].p+Vector2(-3,2),c.w.CROWN+Vector2(2,3)]
	c.light("snow",0,DUSK)
	B.lit(c)
	# Held notes: the struck ones of m_open_cold died away between the words.
	c.music("m_still_cold" if c.clip_of("m_still_cold") else "m_open_cold",.78,.8)
	S.place(c,"amb_snow_hush",.16)
	c.fill(.4)
	var last=c.meadow(spots[2],1.1,6.)
	var on=X.over_land(c,last,15.)
	var side=B.left(on)
	var row=[X.lawn(c,B.go(c,B.go(c,last,on,-12.5),side,1.4),4.5),X.lawn(c,B.go(c,B.go(c,last,on,-6.4),side,-1.2),3.2,1.6),last]
	for q in row:
		S.clear(c,q,3.4)
		c.clear(q,17.,false)
		S.dim_braziers(c,q,9.)
		X.bare(c,q,12.)
		S.Ground.spot(c,q,1.3,3.)
	# The lens comes in over the wood: nothing stands between it and the third fire.
	for k in 5:S.clear(c,row[1].lerp(last,.3+.14*k),2.1)
	var fires=[]
	var threads=[]
	var shines=[]
	for i in 3:
		fires.append(c.fire(row[i],[1.1,.8,.5][i]))
		threads.append(S.smoke(c,row[i],8.,.8,[.85,.7,.5][i]))
		threads[i].set_shader_parameter("tint",Vector3(.27,.28,.33))
		shines.append(c.glow(row[i],[.8,.6,.45][i],Color("ff8a3c"),.4,2.8,.1))
	var kin=[]
	# Two families sit close to their fires. At the third there is only a child.
	for i in 2:
		for j in 3:
			var a=on.angle()+[1.2,-.9,2.6][j]+i*.8
			kin.append(c.actor([["woman","elder","child"],["person","mother","villager"]][i][j],0,row[i]+Vector2.from_angle(a)*.98,{"face":row[i],"pose":"sit"}))
	var pim=c.actor("child",0,B.go(c,B.go(c,last,on,.3),side,-.66),{"cloth":Color(.36,.045,.035),"face":last,"pose":"kneel_low"})
	S.stars(c)
	# 1. From smoke to smoke.
	var yaw=c.behind(on)
	c.hand(.15)
	c.focus(null,0,.03)
	c.cam({"p":B.go(c,row[0],on,-.6),"yaw":yaw+.42,"pitch":27,"d":17.,"h":.6,"fov":36},{"p":B.go(c,last,on,-1.),"yaw":yaw-.06,"pitch":26,"d":17.,"h":.7},7.2,"linear")
	await c.wait(.8)
	c.say("o4_1")
	S.ramp(c,threads[2],"dens",.5,.12,8.)
	await c.wait(6.4)
	# 2. "The red fleet had seen our flag."
	# From here on it is about the third fire. Seen from there the other two would hang
	# aslant on the round of the land, so they go with this cut, long before shot 3.
	for a in kin:a.set_visible(false)
	for i in 2:
		c.fires.erase(fires[i])
		fires[i].holder.queue_free()
		threads[i].set_shader_parameter("dens",.0)
		if shines[i]:shines[i].node.visible=false
	var h=B.hands(c)
	var o=X.wish(c,g.BASE,{"seed":1})
	var p=B.water(c,o,14.,2.4)
	var across=B.left(o.dir)
	var mid=B.go(c,p,o.dir,9.6)
	var ships=X.fleet(c,h,B.go(c,mid,across,2.2),across.rotated(-.32),4,5.4,{"red":true,"gap":3.1,"wide":1.5,"speed":.85,"crew":["guardian"]})
	# A lamp is about knee high, not as big as the man who rows. A small one hangs
	# higher, or there is air between it and the rope at the bow.
	for b in ships:b.lamp.size=.36
	B.hands(c).tick(func(_dt):
		for b in ships:b.lamp.at=b.node.transform*Vector3(1.47,.80,.0))
	c.sound("drum_far",null,.5)
	c.focus(mid,.0,.03)
	c.cam(B.horizon(c,B.go(c,p,across,-1.4),.95,o.dir.rotated(.10),{"far":11.,"lift":1.5,"fov":34.}),B.horizon(c,B.go(c,B.go(c,p,across,1.7),o.dir,-1.),2.6,o.dir.rotated(-.06),{"far":11.,"lift":-1.,"fov":34.}),5.4,"linear")
	await c.wait(5.4)
	# 3. Past snowed-in trees, to a fire with nothing left to burn.
	var ember=fires[2]
	fade_fire(c,ember,.36,.13,4.)
	var from=S.open_side(c,last,.6,yaw+1.15,8.)
	var a={"p":B.go(c,last,on,-.2),"yaw":from+.30,"pitch":8,"d":11.,"h":.5,"fov":34,"side":.40}
	var z={"yaw":from-.12,"pitch":12,"d":10.,"side":.36}
	var woods=B.hands(c)
	B.foreground(c,"palm",-.75,{"shot":a,"dist":2.6,"angle":.44,"tall":2.3,"hands":woods,"spin":.4})
	B.foreground(c,"oak",.8,{"shot":a,"dist":3.4,"angle":.40,"tall":1.7,"hands":woods,"spin":2.4})
	c.focus(pim,.0,.06)
	c.cam(a,z,4.1,"linear")
	await c.wait(.9)
	c.say("o4_2")
	c.pose(pim,"offer",1.2)
	c.also(pim,"kneel_low",.6)
	await c.wait(3.2)
	# 4. How small that is. And who else has seen the smoke.
	var out=from+PI*.5
	# The wood they come from is level ground, and not where the families sit.
	var hill=B.stand(c,last,9.,2.4,out,func(turn):
		var way=-Vector2(sin(turn),cos(turn))
		var cost=6.*maxf(.0,.35-way.dot(on))
		for d in [6.,8.,10.,12.]:
			var q=B.go(c,last,way,d)
			cost+=(1.2 if c.w.altitude(q)<.2 else .0)+maxf(.0,B.steepness(c,q,1.2)-.25)
		return cost)
	var back=Vector2(sin(hill),cos(hill))
	var wood=B.go(c,last,back,-9.5)
	var men=[]
	for i in 6:
		var q=B.go(c,B.go(c,wood,back,-1.1*(i%3)),B.left(back),(i-2.5)*1.25)
		if c.w.altitude(q)<.12:continue
		var who=c.actor("guardian",1,q,{"face":last})
		var lamp=c.give(who,.20,false)
		lamp.red=true
		# One red point in a dark hand: at full strength the whole man glows.
		lamp.goal=.5
		men.append(who)
		X.light_up(c,who,.4+.37*((i*5)%6),.6)
		c.walk(who,B.go(c,q,(last-q).normalized(),5.),false,.39+.02*((i*5)%4))
	c.focus(last,.0,.02)
	c.cam({"p":last,"yaw":hill-.34,"pitch":15,"d":10.5,"h":.5,"fov":35,"side":.0},{"p":B.go(c,last,back,-3.2),"yaw":hill+.10,"pitch":23,"d":14.6,"h":.6},4.8,"linear")
	fade_fire(c,ember,.13,.07,4.)
	await c.wait(4.8)
	# 5. And where shall they all sleep? The village at supper time, seen from the side
	# the player has it from a moment later: these are the lodges to click.
	c.task("v4u")
	B.village_evening(c,{"light":"","to":"","secs":9.9,"folk":0,"yaw":c.kept.yaw})
	homeward(c,g.BASE)
	# Further off and lower than it looks by itself: the roofs stay under the words.
	c.cam({"p":g.BASE,"h":2.,"yaw":c.kept.yaw-.34,"pitch":17,"d":24.,"fov":35,"side":.0,"rise":.0},{"yaw":c.kept.yaw+.14,"pitch":20,"d":21.},10.4,"linear")
	await c.wait(9.9)

# Who is still out, all of them higher in the picture than the words: over the open
# snow beside the lodge and through the gap behind the front hut. Each way was laid
# round the fences of climate.gd (setup), none of them crosses one.
static func homeward(c,base:Vector2):
	for row in [
		["villager",[Vector2(5.4,.3),Vector2(2.4,1.35),Vector2(1.35,1.75)],.42,true,.0],
		["child",[Vector2(6.1,.75),Vector2(2.7,1.75),Vector2(1.75,2.05)],.45,false,.3],
		["woman",[Vector2(4.2,3.0),Vector2(3.1,2.2),Vector2(1.9,2.45)],.36,true,.7],
		["elder",[Vector2(-1.6,2.75),Vector2(-.45,2.1),Vector2(.35,1.65)],.30,false,1.2]]:
		var way=row[1].map(func(q):return base+q)
		var who=c.actor(row[0],0,way[0],{"face":way[1],"lantern":row[3]})
		stroll(c,who,way.slice(1),row[2],row[4])
		if S.S_TESTS:
			for i in way.size()-1:
				for k in 9:
					var q=way[i].lerp(way[i+1],k/8.)
					for o in c.g.climate.woods:
						if is_instance_valid(o.node) and o.node.visible and o.p.distance_to(q)<.55:print("SCENE way of ",row[0]," meets ",o.kind," at ",(q-base).snappedf(.1))

static func stroll(c,a,way:Array,pace:float,late:float):
	await c.wait(late)
	for i in way.size():await c.walk(a,way[i],false,pace,i<way.size()-1)

static func fade_fire(c,row,from:float,to:float,secs:float):
	var t0=c.t
	while c.running() and c.t<t0+secs:
		row.power=lerpf(from,to,(c.t-t0)/secs)
		await c.beat
	row.power=to
