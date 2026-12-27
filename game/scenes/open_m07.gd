extends RefCounted
# "How many are you?" Snow on a dusk sea, one lit house, and more boats than anyone
# can count.
const S=preload("res://stagecraft.gd")
const B=preload("res://stagecraft_b.gd")
const W=preload("res://broll.gd")
const X=preload("res://broll_se.gd")
const E=preload("res://scenes/end_m07.gd")
const STILLS=[.8,4.,6.4,8.,11.,13.,15.5,18.,20.5,23.,25.5,28.]
static func run(c):
	B.warm(c)
	var g=c.g
	var w=c.w
	B.poses(c)
	var bay=S.stage_shore(c,g.BASE)
	# Nobody of the battle shines through the lent ground of the beach.
	c.clear(bay.p,24.,false)
	var sea:Vector2=bay.sea
	var side:Vector2=bay.side
	B.hold(c,bay.p,8.,false)
	c.light("snow",0,{"night":.50,"sunset":.6,"rain":.62,"exposure":1.05})
	c.music("m_still_cold",.65,1.)
	B.air0(c,"amb_snow_hush1",.16)
	c.place("amb_shore_night",.24,.6)
	# Home is the only lit house: the temple on the islet and its fire stay out.
	B.snuff(c,w.ISLET,3.)
	for o in g.climate.get_children()+[g.climate.relic]:
		if o is Node3D and o.visible and (o==g.climate.relic or o.name.begins_with("sanctum") and w.coords(o.position).distance_to(w.ISLET)<1.):
			c.hidden_units.append([o,true])
			o.visible=false
	c.fill(.7)
	c.hand(.35)
	var home:Vector2=g.BASE
	for q in g.dwellings:
		if q.team!=0:continue
		home=q.p
		c.glow(q.p,1.1,Color("ffad5c"),1.,4.5,.1)
	E.windows(c,home,26.,1.)
	# Towers and fences step aside where the lens goes.
	B.hold(c,home,7.)
	var sight:Vector2=W.bear(c,home,bay.berth+sea*6.)
	X.towers(c,home,17.)
	for d in [8.,11.,13.5]:S.vacate(c,home,W.go(c,home,sight.rotated(.3),d),3.4)
	for d in [-2.4,-4.4]:S.vacate(c,home,bay.p-sea*8.+side*d,3.2)
	S.vacate(c,home,bay.p-sea*5.+side*1.,3.)
	S.vacate(c,home,bay.p+side*8.,3.)
	# Eight boats on eight lanes, all of them bound for the one light.
	var boats=[]
	for i in 8:
		var lane=[.2,-2.6,2.7,-4.9,5.1,-5.2,.4,-1.8][i]
		var far=[5.4,8.0,9.2,10.8,12.2,6.8,10.2,13.0][i]
		var b=c.boat(bay.berth+sea*(far+2.6)+side*lane*1.25,-sea,{"sail":[.6,.7,.5,.55,.65,.5,.7,.6][i]})
		# A paper lamp is knee high, on a bow as on the beach.
		b.lamp.size=.40
		var crew=[["person","mother","child"],["woman","child"],["elder","woman","child"],["mother","child"],["villager","elder"],["woman","child","child"],["person","mother"],["elder","woman"]][i]
		for k in crew.size():c.board(c.actor(crew[k],0,b.p),b,k,"row" if k==0 else "bench")
		c.sail(b,bay.berth+sea*(.9+.62*far-2.)+side*lane,27.+i*.6,"linear")
		boats.append(b)
	S.stars(c)
	# 1. Down out of the snow onto a sea full of small lights.
	c.focus(null,0,.02)
	c.cam(W.lens(c,w.spot(bay.berth+sea*31.-side*7.,9.5),w.spot(bay.berth+sea*9.,.2),{"fov":37}),
		W.lens(c,w.spot(bay.berth+sea*29.4+side*1.6,4.6),w.spot(bay.berth+sea*6.,.6),{"fov":36}),6.8,"inout")
	await c.wait(.8)
	c.say("o7_1")
	await c.wait(6.)
	# 2. Beside one of them. They sleep sitting up.
	var y=c.behind(-sea)
	c.focus(boats[2],0,.05)
	c.cam({"p":boats[2],"h":.35,"yaw":y-1.35,"pitch":9.,"d":7.2,"fov":36,"side":.14},{"yaw":y-.62,"pitch":17.,"d":8.6,"side":-.02},4.8,"linear")
	await c.wait(4.8)
	# 3. The one lit house. Somebody has seen them and comes out with a light.
	var joss=c.actor("brother",0,home.move_toward(bay.p,1.5)+side*1.9,{"face":sea})
	c.give(joss,.46)
	joss.star=true
	# Past the open side of the front hut: nothing stands between him and the lens.
	c.walk(joss,home.move_toward(bay.p,4.8)+side*4.5)
	S.smoke(c,home,3.6,.6,.55)
	c.stage.get_child(c.stage.get_child_count()-1).position+=w.up(home)*1.05
	var look0:Vector2=W.bear(c,home,bay.berth+sea*6.)
	var y3=c.behind(-look0)
	c.focus(home,0,.03)
	await c.cam({"p":home,"h":.7,"yaw":y3-1.05,"pitch":8.,"d":10.5,"fov":36,"side":.30},{"yaw":y3-1.45,"pitch":15.,"d":12.4,"h":.5,"side":.06},4.8,"inout")
	# 4. He goes to meet them in the water. A question, and the only answer there is.
	joss.token+=1
	joss.moving=false
	joss.p=bay.p-sea*.5-side*.9
	c.face(joss,sea,true)
	B.embers(c,bay.p-sea*1.7-side*2.4,.6,.9)
	var three=[]
	# Nobody between the lens and the fire, or he stands in the flames.
	for i in 3:
		three.append(c.actor(["woman","villager","navigator"][i],0,bay.p-sea*[1.0,.45,2.4][i]-side*[1.9,3.2,1.2][i],{"face":sea}))
		three[i].star=true
	for i in 3:c.lamp(bay.p-side*[3.6,2.7,4.6][i]-sea*[.5,.2,.9][i],.0,.4)
	boats[0].token+=1
	boats[0].p=bay.berth+sea*4.8+side*.1
	c.sail(boats[0],bay.berth+sea*1.5+side*.1,8.5,"out")
	B.wade(c,joss,bay.berth-sea*.1-side*.75)
	c.look(joss,boats[0])
	c.focus(boats[0],0,.03)
	c.cam(W.lens(c,w.spot(bay.p+side*8.6-sea*1.2,1.1),w.spot(bay.berth+sea*1.4-side*1.,.45),{"fov":36}),W.lens(c,w.spot(bay.p+side*7.4+sea*1.6,2.3),w.spot(bay.berth+sea*1.-side*1.4,.4),{"fov":36}),6.3,"linear")
	await c.wait(.4)
	await c.say("o7_2","","",.2)
	await c.say("o7_3","","",.3)
	await c.wait(.35)
	# 5. How many? The lens goes up and sees it before he does, and what has to be done.
	# The nearer ones are boats one can see, on the empty water to the left.
	# They show their side, and three people sit in each. Behind them, over the edge of the
	# round sea, come more: every lamp out there stands on a bow, under its sail.
	var crews=[["person","woman","child"],["elder","mother","child"],["villager","woman","child"],["person","mother","elder"]]
	var fleet=[[3.6,-8.4],[.6,-10.2],[-1.6,-13.],[-2.6,-9.4],[11.5,-7.2],[13.,-3.4],[14.2,.6],[12.6,4.6],[10.6,8.2],[15.4,-5.6],[15.8,2.8]]
	for i in fleet.size():
		var q=fleet[i]
		var at:Vector2=W.go(c,W.go(c,bay.berth,sea,q[0]),side,q[1])
		if w.altitude(at)>-.3:continue
		var way=(side*[1.,.8,1.1,.9][i%4]-sea*.55).normalized()
		var b=c.boat(at,way,{"sail":[.55,.65,.5,.6][i%4]})
		b.lamp.size=.40
		var crew=crews[i%4] if i<4 else crews[i%4].slice(0,2)
		for k in crew.size():
			var a=c.actor(crew[k],0,at)
			c.board(a,b,[3,1,2][k],"row" if k==0 else "bench")
			if k!=1:continue
			# On the lens side of the front bench, clear of the mast and the foot of the sail.
			a.seat.z=.14*b.span/1.94
			a.perch.at.z=a.seat.z
			a.laid={}
			a.set_pose("bench",.0)
			a.snap_pose()
		c.sail(b,W.go(c,at,way,[2.1,1.7,2.3,1.9][i%4]),9.4,"linear")
	c.look(joss,bay.berth+sea*16.)
	# The others stand between their fire and the water, and go nearer one by one.
	for i in 3:
		three[i].token+=1
		three[i].moving=false
		three[i].p=bay.p-sea*[.75,.65,1.0][i]-side*[2.1,3.15,.75][i]
		c.face(three[i],sea,true)
		c.look(three[i],bay.berth+sea*12.-side*[6.,8.,3.][i])
		later(c,three[i],three[i].p+sea*[.55,.45,.7][i],[.3,1.5,2.4][i],[.30,.34,.27][i])
	c.focus(null,0,.0)
	c.cam(W.lens(c,w.spot(bay.p-sea*8.2-side*3.4,2.4),w.spot(bay.berth+sea*2.4-side*6.8,.4),{"fov":42}),W.lens(c,w.spot(bay.p-sea*9.4-side*4.4,7.2),w.spot(bay.berth+sea*8.5-side*7.6,.2),{"fov":42}),8.6,"inout")
	await c.wait(.4)
	await c.task("v7a")
	await c.wait(.7)

# Nobody sets off in step with the one beside them.
static func later(c,a,to:Vector2,after:float,speed:float):
	await c.wait(after)
	if !c.dead:c.walk(a,to,false,speed)
