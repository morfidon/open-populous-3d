extends RefCounted
# "Under the wind". A bare pole on a hill in the last sun. A girl scrapes three boats
# into the soil, and seen from the sky they turn into three real ones, and red. Then
# a drum, somewhere under the wind, and one after another the village puts its lamps out.
#   1 the bare pole      2 straight down on the drawing     3 straight down on the fleet
#   4 three on the brow listen    5 the lamps go out    6 night, red lamps on the sea:
#     the order of the mission
const S=preload("res://stagecraft.gd")
const B=preload("res://broll.gd")
const E=preload("res://early_shots.gd")
const D=preload("res://stage_drawing.gd")
const Home=preload("res://stage_home.gd")
const STILLS=[1.,2.4,4.6,6.4,8.6,12.,13.6,17.6,19.4,23.,24.8,28.6,30.4,33.,36.,38.]
# A boat under sail, three times, each smaller than the last.
static func one(q:Vector2,s:float)->Array:
	return [{"pts":[q+Vector2(-.27,.05)*s,q+Vector2(-.16,.18)*s,q+Vector2(.15,.18)*s,q+Vector2(.28,.05)*s,q+Vector2(-.27,.05)*s]},
		{"pts":[q+Vector2(.0,.05)*s,q+Vector2(.0,-.36)*s,q+Vector2(.23,-.03)*s,q+Vector2(.02,-.03)*s]}]
static func run(c):
	var top:Vector2=c.w.CROWN
	# The shrine stays behind the lens: in front there is only sea.
	var place=S.brow(c,top)
	var p:Vector2=place.p
	var view:Vector2=place.view
	var side=Vector2(-view.y,view.x)
	Home.clear(c,p,12.)
	c.light("gold",0,{"sunset":.80,"exposure":.94})
	c.music("mu_open_dread",.55,1.)
	S.place(c,"amb_summit",.16)
	var staff:Vector2=p+view*1.7+side*2.5
	S.pole(c,staff,1.9)
	var yaw=c.behind(view)
	var spot=p+view*.12
	# A place scraped bare in the grass, and furrows in the soil.
	var art=D.lay(c,spot,yaw,one(Vector2(-.74,.10),1.5)+one(Vector2(.10,-.04),1.24)+one(Vector2(.78,-.14),.98),{"hot":false,"width":.05,"half":Vector2(1.32,.66),"seed":5.})
	S.flatten(c,spot,yaw,Vector2(2.9,1.6))
	var girl=c.actor("child",0,D.at(art,Vector2(-.66,-.86)),{"cloth":Color(.80,.70,.42),"face":-view})
	D.take(c,art,girl,-1.,Vector2(-.10,.34),.58)
	var nav=c.actor("navigator",0,p+side*1.75+view*.35,{"face":p})
	var joss=c.actor("brother",0,p-side*1.75-view*.35,{"face":p})
	c.look([nav,joss,girl],p)
	S.stars(c)
	# Made now, behind the black, and not on the cut that needs it.
	var panes=windows(c,c.g.climate.lamps.filter(func(a):return is_instance_valid(a.node) and a.p.distance_to(c.g.BASE)<9.))
	E.show([girl,nav,joss],false)
	c.hand(.25)
	# 1. A pole with nothing on it, the grass and the sun. Gulls go up from the slope.
	var h=B.hands(c)
	E.startle(c,h,p+view*4.2-side*2.2,(view+side*.7).normalized(),7,1.,9.,3.4)
	var a1=E.from_to(c,E.off(c,staff,side,-3.0,view,-8.6),.75,E.off(c,staff,side,-1.9,view,1.),1.15,{"fov":34})
	B.foreground(c,"",-.9,{"shot":a1,"dist":2.7,"angle":.42,"hands":h})
	c.focus(staff,0,.05)
	c.cam(a1,E.from_to(c,E.off(c,staff,side,-1.6,view,-10.2),3.6,E.off(c,staff,side,-1.6,view,1.),1.0,{"fov":34}),6.4,"inout")
	await c.wait(.8)
	c.say("o3_1")
	await c.wait(5.6)
	# 2. Down from the sky on a girl, her shadow, and three boats.
	h=B.hands(c)
	E.show([girl,nav,joss],true)
	draw(c,art,girl)
	c.focus(p,0,.02)
	await c.cam({"p":p+view*.1,"yaw":yaw+.62,"pitch":46.,"d":12.,"h":.1,"fov":33,"side":.0,"rise":.0},{"yaw":yaw+.02,"pitch":80.,"d":7.2},5.6,"inout")
	# 3. The same picture from the same height, and it is the sea. The lens dives to
	# the water and goes along with them.
	h=B.hands(c)
	var row=B.begin(c,{"near":p,"light":""},"")
	var q0:Vector2=B.water(c,row,14.,3.4)
	var run0=B.bear(c,q0,B.go(c,q0,row.dir,6.))
	var wide=B.left(run0)
	var fleet=[]
	for i in 3:
		var q=E.off(c,q0,wide,[-2.7,.3,2.9][i],run0,[2.6,4.4,5.8][i])
		var o=c.boat(q,run0,{"size":[1.25,1.1,.95][i],"red":true,"lantern":true})
		if o.lamp:o.lamp.red=true
		# One man at the oar and one before the mast, in the red of that tribe.
		for seat in [2,0]:
			var who=c.actor("guardian",1,q)
			c.board(who,o,seat)
			h.own(who)
		fleet.append(o)
		h.own(o)
		E.voyage(c,o,q,B.go(c,q,run0,6.),9.)
	c.focus(fleet[1],0,.03)
	var ry=c.behind(run0)
	c.cam({"p":fleet[1],"h":.3,"yaw":ry+.02,"pitch":80.,"d":18.5,"fov":33,"side":.0,"rise":.0},{"yaw":ry-.75,"pitch":7.,"d":15.,"side":.16,"rise":-.10},5.8,"inout")
	await c.wait(3.8)
	c.sound("drum_far",null,.7)
	await c.wait(2.)
	# 4. The brow from the side: three small people, the pole, and the whole evening.
	h=B.hands(c)
	c.light("dusk",0,{"night":.16,"sunset":.95,"exposure":.95})
	E.set_at(c,nav,p+view*1.5+side*.55,p+view*4.)
	E.set_at(c,joss,p+view*.9-side*.35,p+view*.3)
	E.set_at(c,girl,p+view*.35+side*.3,p+view*.9,"kneel")
	# From whichever side there is a clear view past the hill to the sea.
	var flanks=[]
	for q in [Vector2(9.6,-3.2),Vector2(-9.6,-3.2),Vector2(9.2,.8),Vector2(-9.2,.8),Vector2(8.4,-5.2),Vector2(-8.4,-5.2)]:flanks.append(E.off(c,p,side,q.x,view,q.y))
	var from4=E.free_of_roofs(c,flanks,p+view*1.5,2.6)
	var flank=side*signf((from4-p).dot(side))
	c.focus(nav,0,.03)
	c.cam(E.from_to(c,from4,2.6,E.off(c,p,view,3.1,flank,-.6),.9,{"fov":33,"side":.10}),E.from_to(c,E.off(c,from4,view,1.8,flank,.6),4.4,E.off(c,p,view,3.0,flank,-.6),.8,{"fov":33,"side":.04}),5.4,"linear")
	await c.wait(.4)
	c.sound("drum_far",null,.8)
	await c.wait(.7)
	c.face(joss,p+view*5.)
	c.look(joss)
	c.say("o3_2")
	await c.wait(1.)
	c.pose(girl,"stand",.8)
	c.look(girl,nav)
	await c.wait(1.4)
	c.sound("drum_far",null,.8)
	await c.wait(1.9)
	# 5. The village under the hill hears it too.
	h=B.hands(c)
	c.light("blue",0,{"night":.52,"sunset":.62,"exposure":1.02})
	c.light("blue",6.,{"night":.72,"sunset":.3,"exposure":.85})
	c.clear(c.g.BASE,17.,false)
	var lamps=doors(c,h,c.g.BASE)
	var vy=c.behind(B.sun_side(c))+.5
	c.focus(c.g.BASE,0,.03)
	c.cam({"p":c.g.BASE,"h":.4,"yaw":vy-.42,"pitch":33.,"d":15.5,"fov":34,"side":.0,"rise":.0},{"yaw":vy+.34,"pitch":21.,"d":12.6},5.4,"linear")
	hush_lamps(c,h,lamps,2.9,panes)
	await c.wait(.6)
	c.say("o3_3")
	await c.wait(1.5)
	c.sound("drum_far",null,.8)
	await c.wait(3.3)
	# 6. Night on the hill. The lens is high enough to see over the brow from the start:
	# the red sails are there before the words say so. It stands beside the pole, so that
	# pole and people keep to one side and the water with the fleet is free.
	h=B.hands(c)
	c.light("night",0,{"night":.74,"sunset":.30,"exposure":1.06})
	E.set_at(c,nav,p+view*1.5+side*.55,p+view*6.)
	E.set_at(c,joss,p+view*1.35-side*.15,p+view*6.)
	E.set_at(c,girl,p+view*1.1-side*.65,p+view*6.)
	var out=S.vista(c,p-view*5.,4.,view,5.)
	var red=[]
	# Water between every bow and the next stern, and a gap where the pole stands.
	for i in 5:
		var x=[-6.4,-.7,2.,4.7,7.4][i]
		var q=out.p+out.side*x+out.dir*.7*(i%2)
		if c.w.altitude(q)>-.2:continue
		var o=c.boat(q,-out.side,{"size":.54,"red":true,"lantern":true})
		o.lamp.red=true
		o.lamp.size=.58
		o.lamp.power=.12
		# As small as their boats: they are far away.
		for seat in [2,0]:c.board(c.actor("guardian",1,q,{"size":.165}),o,seat)
		red.append(o)
		E.voyage(c,o,q,q-out.side*3.4,22.)
	beat_lamps(c,red,h)
	c.focus(null,0,.0)
	c.cam(E.from_to(c,E.off(c,staff,side,2.9,view,-8.6),5.6,E.off(c,staff,side,1.2,view,4.),.6,{"fov":34}),E.from_to(c,E.off(c,staff,side,3.7,view,-10.6),9.6,E.off(c,staff,side,1.,view,7.5),.0,{"fov":34}),9.6,"out")
	await c.wait(.3)
	await c.task("v3a")
	await c.wait(.9)

# Lamps that swell on every stroke of the drum and nearly die between two.
static func beat_lamps(c,list:Array,h):
	var t0:float=c.t
	h.tick(func(_dt):
		var k:float=fmod(c.t-t0+1.9,2.4)
		var glow=.16+1.05*smoothstep(.0,.12,k)*exp(-maxf(.0,k-.12)*1.5)
		for o in list:
			if o.lamp:
				o.lamp.power=glow
				o.lamp.goal=glow)
	for i in 4:
		await c.wait(.5 if i==0 else 2.4)
		if c.dead or c.fast or c.id!="open_m03":return
		c.sound("drum_far",null,.6)

# A lit lamp at each door of the village.
static func doors(c,h,home:Vector2)->Array:
	var out=[]
	if c.g.climate.homes:
		for row in c.g.climate.homes.roster():
			if row[2]!=0 or B.gap(c,row[3],home)>15.:continue
			var b:Basis=c.w.frame(row[3])
			var z:Vector3=row[5].global_transform.basis.z
			var way=Vector2(z.dot(b.x),z.dot(b.z)).normalized()
			var q=B.go(c,B.go(c,row[3],way,S.radius_of(c,row[3])+.14),B.left(way),.34)
			var lamp=h.own(c.lamp(q,.04,.46,true))
			lamp.power=1.
			out.append([lamp,c.glow({"now":c.w.spot(q,.5)},.5,Color("ffae58"),.0,2.4,.1)])
	return out

# Everything that burns in the village: the bowls before the big hut, the flame in
# its roof, the two towers last. They burn again when the scene has gone.
static func fires(c,home:Vector2)->Array:
	var out=c.g.climate.lamps.filter(func(a):return is_instance_valid(a.node) and a.p.distance_to(home)<9. and !a.get("doused",false))
	var rank=func(a):return (20. if a.has("tower") else .0 if a.burn else 10.)+a.p.distance_to(home)
	out.sort_custom(func(a,b):return rank.call(a)<rank.call(b))
	var was=out.map(func(a):return a.fade)
	S.node(c,Transform3D.IDENTITY).tree_exiting.connect(func():
		for i in out.size():
			out[i].doused=false
			out[i].fade=was[i])
	return out

# The big round windows of the lookouts shine with the night of the island and not
# with their own fire. For this scene they can be put out too.
static func windows(c,list:Array)->Array:
	var out=[]
	for a in list:
		if !a.has("tower"):continue
		var m=c.g.climate.materials.get("lantern"+str(a.red))
		if m==null or out.has(m):continue
		var was=m.shader
		var s=Shader.new()
		s.code=was.code.replace("uniform int detail=0;","uniform int detail=0;\nuniform float panes=1.;").replace("float daylight=1.-climate.x;","float daylight=1.-climate.x*panes;").replace("*(.49+b),panel*climate.x);","*(.49+b),panel*climate.x*panes);").replace("*panel*climate.x*(.72","*panel*climate.x*panes*(.72")
		if s.code.count("*panes")!=3:
			push_error("open_m03: the windows of the lookouts are painted differently now")
			continue
		m.shader=s
		m.set_shader_parameter("panes",1.)
		out.append(m)
		S.node(c,Transform3D.IDENTITY).tree_exiting.connect(func():m.shader=was)
	return out

static func shut(c,list:Array):
	var t0:float=c.t
	while !c.dead and !list.is_empty():
		var k=minf(1.,(c.t-t0)/.4)
		# Two lookouts, one paint: the second finds them dark already.
		for m in list:m.set_shader_parameter("panes",minf(m.get_shader_parameter("panes"),1.-k))
		if k>=1.:
			print("SCENE tower windows dark at ",snappedf(c.t,.1)," ",list.map(func(m):return m.get_shader_parameter("panes")))
			return
		await c.beat

static func hush_lamps(c,h,lamps:Array,secs:float,panes:Array):
	var big=fires(c,c.g.BASE)
	var all=lamps+big
	print("SCENE lamps at doors ",lamps.size(),", fires ",big.map(func(a):return "tower" if a.has("tower") else "bowl" if a.burn else "roof"))
	await c.wait(1.1)
	# The windows go dark with the first of them.
	h.tick(func(_dt):
		for o in c.g.climate.homes.homes.values() if c.g.climate.homes else []:
			if o.p.distance_to(c.g.BASE)<15.:o.full=.0)
	for i in all.size():
		if c.dead or c.fast or c.id!="open_m03":return
		if i<lamps.size():
			c.douse(all[i][0],.5)
			if all[i][1]:
				all[i][1].rate=2.
				all[i][1].energy=.0
		else:
			# climate.gd lets it sink in about .4 s, light and flame together.
			all[i].doused=true
			if all[i].has("tower"):shut(c,panes)
			c.effect("lamp_out",all[i].p,.5,.2)
		await c.wait(secs/maxf(1.,all.size()))
	print("SCENE dark at ",snappedf(c.t,.1)," what still burns ",big.map(func(a):return snappedf(a.fade,.01)))

# Three boats, then she kneels by the smallest.
static func draw(c,art,girl):
	await D.trace(c,art,0,6,4.7)
	await c.wait(.2)
	D.leave(c,art)
	c.pose(girl,"kneel",.6)
