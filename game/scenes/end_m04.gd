extends RefCounted
# "The boy who told us which way to run". Three fires become one, a child draws a
# coast in what is left of them, and the picture opens into the coast itself.
#   1  0.0  over the snow: three fires far apart, three sparks set out
#   2  6.4  past a snowed-in tree, the sparks meet and the big fire stands up
#   3 10.6  straight down: glowing lines, a beach, a rock like a tooth, a boat
#   4 17.0  the same rock in the moonlight. "I know that bay."
#   5 19.2  "Who's that, in the boat?" The boat of that night, two more behind its lamp
#   6 25.0  back over the embers and up, the fire above her coast: where we go next
const S=preload("res://stagecraft.gd")
const R=preload("res://broll.gd")
const X=preload("res://broll_sd.gd")
const B=preload("res://stagecraft_b.gd")
const Frame=preload("res://stage_frame.gd")
const Terrace=preload("res://terrace.gd")
const D=preload("res://stage_drawing.gd")
const Touch=preload("res://stage_touch.gd")
const STILLS=[1.5,6.,7.,10.2,11.,14.,17.2,18.5,21.5,22.5,26.5,28.,31.,34.]
# Metres, y towards us. Home above the beach, the beach itself, the rock like a
# tooth, the boat, the sea, and the boy who points the way. In the order in
# which one small person with a stick gets round without treading on any of it.
const HOME=[
	{"pts":[Vector2(-1.01,-.41),Vector2(-1.0,-.17),Vector2(-.60,-.17),Vector2(-.59,-.41)],"off":Vector2(-.22,.44),"near":-.05,"east":-.88},
	{"pts":[Vector2(-1.13,-.38),Vector2(-.80,-.62),Vector2(-.47,-.38),Vector2(-1.13,-.38)],"off":Vector2(-.08,.44),"near":-.085,"east":-.84},
	{"pts":[Vector2(-.87,-.17),Vector2(-.86,-.30),Vector2(-.74,-.30),Vector2(-.73,-.17)],"w":.72,"near":-.05,"east":-.92}]
const BEACH=[{"pts":[Vector2(-1.42,.13),Vector2(-1.15,.05),Vector2(-.85,.04),Vector2(-.55,.10),Vector2(-.25,.13)],"off":Vector2(-.10,.44)}]
const TOOTH=[{"pts":[Vector2(-.21,.13),Vector2(-.17,-.08),Vector2(-.14,-.32),Vector2(-.03,-.35),Vector2(.09,-.32),Vector2(.11,-.14),Vector2(.16,-.11),Vector2(.20,.02)],"near":.19,"off":Vector2(.0,.44)}]
const SHORE=[{"pts":[Vector2(-.25,.13),Vector2(.08,.08),Vector2(.38,-.08),Vector2(.66,-.22),Vector2(.98,-.29),Vector2(1.20,-.38),Vector2(1.40,-.52)],"off":Vector2(-.14,.42)}]
const BOAT=[
	{"pts":[Vector2(.84,.31),Vector2(.84,-.13),Vector2(1.17,.21),Vector2(.86,.21)],"near":.40,"off":Vector2(.0,.42)},
	{"pts":[Vector2(.40,.31),Vector2(.56,.51),Vector2(1.06,.51),Vector2(1.25,.31),Vector2(.40,.31)],"near":.68,"off":Vector2(-.04,.42)}]
const SEA=[{"pts":[Vector2(-.04,.43),Vector2(-.16,.39),Vector2(-.28,.43),Vector2(-.40,.39),Vector2(-.52,.43)],"w":.72,"off":Vector2(.12,.38)},
	{"pts":[Vector2(-.36,.66),Vector2(-.24,.62),Vector2(-.12,.66),Vector2(.0,.62),Vector2(.12,.66)],"w":.72,"off":Vector2(-.10,.34)}]
const BOY=[
	{"pts":[Vector2(.64,.29),Vector2(.64,.13)],"w":.62,"stand":Vector2(.36,.48)},
	{"pts":[Vector2(.63,.20),Vector2(.48,.10)],"w":.48,"stand":Vector2(.36,.48)},
	{"pts":[Vector2(.64,.11),Vector2(.672,.092),Vector2(.680,.055),Vector2(.655,.025),Vector2(.622,.027),Vector2(.600,.055),Vector2(.608,.092),Vector2(.64,.11)],"w":.48,"stand":Vector2(.36,.48)}]
static func run(c):
	var g=c.g
	var bay=c.shore(g.gates[3].p if g.gates.size()>3 else g.BASE)
	var p=c.meadow(bay.p-bay.sea*3.2,2.6,8.)
	S.clear(c,p,11.)
	c.clear(p,24.,false)
	X.no_towers(c,p,18.)
	X.bare(c,p,5.)
	# The gate stands where the lens has to stand.
	B.lift_gate(c,p,12.)
	S.dim_braziers(c,p,14.)
	c.light("snow_night",0,{"night":.9,"rain":.55,"exposure":1.06})
	c.light("night",26.,{"dry":.0,"frost":1.,"rain":.0,"exposure":1.08})
	# The piece begins with few notes. It is played louder until it has grown.
	c.music("m_end_m04",1.,.8)
	settle(c,9.5,.6)
	S.place(c,"amb_fire_small",.2)
	c.fill(.7)
	var yaw=c.open_yaw(p,c.behind(bay.sea),8.,20.)
	# No roof under the lens of the first flight. The houses further off stay.
	X.no_huts(c,R.go(c,p,Vector2(sin(yaw+.55),cos(yaw+.55)),12.),9.)
	var into=S.into(yaw)
	var right=S.right_of(yaw)
	# One floor for all of it: three lawns, each on a height of its own, are banks
	# for whoever walks from one to the other.
	var rows=[[p-right*2.7-into*.2,p+right*3.05-into*.3,1.9],[p-into*1.7,p+into*2.9+right*.5,1.8],[p-into*2.1-right*2.3,p-into*2.1+right*2.8,1.6]]
	var heights=[]
	for q in rows:
		for k in 7:heights.append(c.w.altitude(q[0].lerp(q[1],k/6.)))
	heights.sort()
	# Low rather than high: the sea is near, and a bank up from it would tilt the floor.
	S.Ground.level(c,rows,clampf(heights[heights.size()/2],.5,.62),2.)
	var heart=p+into*.62
	# Three households, three small fires, too far apart to talk.
	var homes=[p-right*2.7-into*.2,p+right*3.05-into*.3,p+into*2.9+right*.5].map(func(q):return Terrace.lawn(c,q,.95,1.2,[],1.4))
	var order=[0,1,2]
	var late=int(S.memory(c,"cold4",2))
	if late>=0 and late<3:
		order.erase(late)
		order.append(late)
	# Between them the old meeting place: stones and logs on dark earth, cold.
	var hub={"fire":c.fire(heart,.0),"got":0}
	var fires=[]
	var folk=[]
	var kinds=[["person","woman","child"],["woman","person","elder"],["child","child","mother"]]
	for i in 3:
		fires.append(c.fire(homes[i],.38))
		var row=[]
		for j in 3:
			var a=yaw+i*1.3+j*TAU/3.
			var extra={"face":homes[i],"pose":"sit" if j else "stand"}
			if i==2 and j==0:extra.cloth=Color(.36,.045,.035)
			if i==2 and j==1:extra.merge({"size":.232,"cloth":Color(.16,.2,.09)})
			row.append(c.actor(kinds[i][j],0,homes[i]+Vector2.from_angle(a)*.78,extra))
		folk.append(row)
	var pim=folk[2][0]
	var joss=c.actor("brother",0,heart-into*1.35-right*.25,{"face":heart})
	S.stars(c)
	kneeling(c)
	Touch.seat(c)
	for i in 3:
		for j in 3:arms(c,folk[i][j],i+j,.1)
	# An old fire place, swept clean: damp earth and ash. All she draws is laid out
	# there already, still cold.
	var paper=heart-into*2.72+right*.02
	var art=D.lay(c,paper,yaw,HOME+SHORE+BEACH+TOOTH+BOAT+SEA+BOY,{"half":Vector2(1.68,1.10),"seed":3.})
	art.gain=1.1
	art.tip=HOME[0].pts[0]
	# Until she draws it is a black hole in the snow: it comes with the cut to it.
	art.node.visible=false
	# No sparks out of cold stones: they come with the first branch, in bring().
	hub.up=S.sparks(c,heart,70,5.,.4)
	hub.up.set_shader_parameter("gain",.0)
	# 1. High over the snow. What moves down there is fire, carried by hand.
	c.hand(.1)
	c.focus(null,0,.02)
	c.cam({"p":p+into*.4,"yaw":yaw+.80,"pitch":14,"d":22.5,"h":.5,"fov":36},{"p":p+into*.2,"yaw":yaw+.22,"pitch":32,"d":20.,"h":.2},6.4,"linear")
	for n in 3:bring_late(c,.05+.75*n+.2*(n%2),hub,order[n],folk,fires,homes,heart,pim)
	await c.wait(.6)
	c.say("wonv4")
	await c.wait(5.8)
	# 2. From the edge of the wood.
	var wood=S.open_side(c,heart,.8,yaw-1.25,8.)
	var a0={"p":heart,"yaw":wood-.34,"pitch":8,"d":19.5,"h":.6,"fov":34,"side":.2}
	var firs=R.hands(c)
	R.foreground(c,"oak",-.8,{"shot":a0,"dist":2.9,"angle":.40,"tall":2.6,"hands":firs,"spin":.8})
	if R.dark(c):R.moon(c,firs,heart,1.8,-S.into(wood+PI).rotated(.20),12.)
	c.focus(heart,0,.05)
	c.cam(a0,{"yaw":wood+.12,"pitch":13,"d":18.6,"side":-.02},4.2,"linear")
	await c.wait(4.2)
	# 3. Straight down. A stick, a groove, coals.
	var big=hub.fire
	grow(c,big,maxf(big.power,.7),1.,.6)
	seated_all(c,folk,heart,pim,order)
	# Three who want to see it stand round the picture, small as they are.
	stand_by(c,joss,D.at(art,Vector2(-1.62,-.30)),paper)
	stand_by(c,folk[0][0],D.at(art,Vector2(1.72,-.45)),paper)
	stand_by(c,folk[1][0],D.at(art,Vector2(2.15,-.05)),paper)
	art.node.visible=true
	art.tip=BEACH[0].pts[-1]
	# Home, the shore and the beach are done. The rock and the boat she draws now: both
	# with hull and sail before the picture opens, and she walks no faster than she can.
	D.mark(art,(art.rows[4].b+.6)/float(art.pts.size()))
	stand_by(c,pim,D.at(art,Vector2(-.35,.57)),paper)
	D.take(c,art,pim,1.,Vector2(-.10,.44))
	c.focus(null,0,.0)
	c.cam({"p":D.at(art,Vector2(.0,-.35)),"yaw":yaw+.62,"pitch":80,"d":16.,"h":.0,"fov":34},{"p":D.at(art,Vector2(.0,.62)),"yaw":yaw+.05,"pitch":64,"d":10.2},7.,"linear")
	# She names what is there while it grows under her stick: beach, rock, boat.
	c.say("e4_1")
	draw_on(c,art)
	await c.until(func():return c.t>17.05,8.)
	# 4. Not in the ashes now. There it stands.
	c.light("night",0,{"night":.92,"exposure":1.12})
	S.place(c,"amb_shore_night",.2)
	var o=X.wish(c,g.BASE,{"seed":1})
	var w=R.water(c,o,17.,2.2)
	var over=R.left(o.dir)
	X.tooth(c,R.go(c,R.go(c,w,o.dir,10.5),over,-1.7),1.05,2.5)
	var night0=R.hands(c)
	far_moon(c,night0,w,1.4,o.dir.rotated(.07),8.,1.15)
	c.focus(null,0,.02)
	c.cam(R.horizon(c,R.go(c,w,o.dir,-3.4),.7,o.dir.rotated(-.10),{"far":12.,"lift":3.,"fov":34.}),R.horizon(c,R.go(c,R.go(c,w,o.dir,-.6),over,.5),1.5,o.dir.rotated(-.02),{"far":12.,"lift":3.,"fov":34.}),2.9,"linear")
	c.sound("tide1",null,.4)
	await c.wait(.35)
	c.say("e4_2")
	await c.wait(1.8)
	# 5. One lamp in front, and everybody who was afraid behind it.
	var sea=R.hands(c)
	far_moon(c,sea,w,1.4,o.dir.rotated(-.12),10.,1.15)
	var way=over.rotated(-.55)
	var start=R.go(c,R.go(c,w,o.dir,5.2),over,-1.)
	var lead=X.fleet(c,sea,start,way,1,6.8,{"crew":[],"speed":.66})
	X.fleet(c,sea,R.go(c,R.go(c,start,way,-3.6),o.dir,1.3),way,2,6.8,{"crew":["mother","elder"],"lantern":false,"sail":.75,"speed":.62,"gap":3.0})
	bow_lamp(c,sea,lead[0],.26)
	var boy=c.actor("younger",0,start)
	c.board(boy,lead[0],0)
	sea.own(boy)
	boy.star=true
	c.pose(boy,"point",.1)
	c.focus(lead[0],0,.03)
	c.cam({"p":lead[0],"yaw":c.behind(o.dir)+.42,"pitch":6,"d":12.,"h":.6,"fov":34,"side":-.38},{"yaw":c.behind(o.dir)-.16,"pitch":12,"d":15.5,"side":-.25},5.8,"linear")
	await c.wait(.2)
	c.say("e4_3")
	await c.wait(2.7)
	c.say("e4_4")
	await c.wait(2.9)
	# 6. The people go dim. The shoreline stays, and beside it lies the sea.
	c.light("night",0,{"dry":.0,"frost":1.,"rain":.0,"night":.93,"exposure":1.08})
	# The sheet lies on the snow in the first frame already, not under it for one.
	c.g.climate.state.z=1.
	D.tend(c,art)
	S.place(c,"amb_fire_small",.2)
	c.fill(.12)
	# While we were out at sea she put the waves in, and him.
	art.rest=Vector2(-.10,.90)
	D.leave(c,art)
	D.mark(art,1.06)
	stand_by(c,pim,D.at(art,Vector2(1.55,.75)),paper)
	c.pose(pim,"knees_a",.1)
	c.pose(joss,"knees_heart",.1)
	grow(c,big,big.power,.6,6.)
	S.ramp_value(c,5.,func(k):art.gain=lerpf(1.1,1.7,k))
	c.focus(null,0,.0)
	c.cam({"p":D.at(art,Vector2(.0,-.95)),"yaw":yaw+.30,"d":14.5,"pitch":62,"h":.0,"side":.16,"fov":34},{"p":D.at(art,Vector2(.0,-1.3)),"yaw":yaw-.05,"d":18.,"pitch":68,"side":.30},10.8,"linear")
	await c.wait(.6)
	await c.next("next_4")
	await c.wait(.8)
	c.card("Everyone is at the fire.",["The carpenter","The net maker and Per","Pim, who draws, and Jory"])

# A lamp as high as a knee, on the same plank: the boat's own is as tall as the boy.
static func bow_lamp(c,hands,boat,size:float):
	c.lamps.erase(boat.lamp)
	boat.lamp=null
	var row=hands.own(c.lamp(boat.p,.0,size))
	row.power=1.
	var foot=Vector3(1.47,.62-.233*(.42-size),.0)*boat.span/1.94
	S.drive(c,boat.node,func():row.at=boat.node.transform*foot)

static func bring_late(c,late:float,hub:Dictionary,i:int,folk:Array,fires:Array,homes:Array,heart:Vector2,pim):
	await c.wait(late)
	bring(c,hub,i,folk,fires,homes,heart,pim)

# On a cut: whoever is still on the way has arrived.
static func stand_by(c,a,q:Vector2,to:Vector2):
	a.token+=1
	a.moving=false
	a.anim.speed_scale=1.
	a.go("idle")
	a.set_meta("called",true)
	a.p=q
	c.face(a,to,true)
	c.pose(a,"stand",.0)
	a.snap_pose()
	a.place()

# Three households round one fire, the last of them on the side they came from.
static func seated_all(c,folk:Array,heart:Vector2,pim,order:Array):
	var k=0
	for i in order:
		for j in 3:
			var a=folk[i][j]
			if a==pim or j==0 and i<2:continue
			stand_by(c,a,heart+Vector2.from_angle(k*TAU/7.+.4)*(1.05+.1*(k%2)),heart)
			c.pose(a,"sit",.0)
			arms(c,a,k,.0)
			a.snap_pose()
			k+=1

# One household: somebody carries a branch over, their people follow the light.
static func bring(c,hub:Dictionary,i:int,folk:Array,fires:Array,homes:Array,heart:Vector2,pim):
	var who=folk[i][0] if i!=2 else folk[2][2]
	c.pose(who,"stand",.5)
	var brand=c.lamp(who.p,.0,.11)
	S.drive(c,who.node,func():
		if brand.has("at"):brand.at=who.hand_point())
	c.also(who,"hold",.6)
	await c.wait(.6)
	var from=(homes[i]-heart).normalized()
	await Frame.go(c,who,heart+from*.72,false,.0,folk[i])
	c.pose(who,"bow",.5)
	await c.wait(.5)
	if hub.got==0:
		c.effect("torch_set",heart,.5,.4)
		S.ramp(c,hub.up,"gain",.0,1.,1.)
	grow(c,hub.fire,hub.fire.power,[.45,.75,1.05][mini(hub.got,2)],1.2)
	c.sound("branch_join",heart,.4)
	brand.goal=.0
	c.pose(who,"stand",.6)
	burn_out(c,fires[i],homes[i],2.)
	hub.got+=1
	for j in 3:
		var other=folk[i][j]
		var a=atan2(from.y,from.x)+(j-1)*.62
		seat(c,other,heart+Vector2.from_angle(a)*(1.02+.10*((i+j)%2)),heart,.5*j,other==pim,i+j)

static func seat(c,who,q:Vector2,to:Vector2,late:float,stay:bool,kind:int):
	await c.wait(1.1+late)
	c.pose(who,"stand",.7)
	await c.wait(.5)
	if stay:return
	who.set_meta("seat",[q,kind])
	if !await Frame.go(c,who,q) or who.has_meta("called"):return
	c.face(who,to)
	c.pose(who,"sit",1.1)
	arms(c,who,kind,1.3)

# No two sit alike.
static func arms(c,who,kind:int,secs:float):
	if who.layers.has("sit") and who.layers.sit.goal>.0 and kind%3:c.also(who,["","sit_clasp","sit_prop"][kind%3],secs)

# A small fire that is left alone: watchfire.gd keeps the flame of a weak fire big
# enough to see and drops it at the end. So here the flame itself shrinks to nothing,
# the coals glow on for a while and one thread of smoke goes up.
static func burn_out(c,row,p:Vector2,secs:float):
	var hot=row.view.fire.get_parent()
	if hot==row.view.node:
		hot=Node3D.new()
		row.view.node.add_child(hot)
		for id in ["fire","motes","halo"]:row.view[id].reparent(hot,false)
	var full:Vector3=hot.scale
	var coals=c.glow(p,.34,Color("ff6a2c"),.12,1.7,.8)
	var thread=S.smoke(c,p,2.6,.32,.0)
	S.ramp(c,thread,"dens",.0,.42,secs)
	var from:float=row.power
	var t0=c.t
	while c.running() and c.t<t0+secs:
		var k=(c.t-t0)/secs
		row.power=lerpf(from,.05,k)
		hot.scale=full*maxf(.01,1.-smoothstep(.0,1.,k))
		await c.beat
	row.power=.0
	await c.wait(1.5)
	if coals:
		coals.rate=.12
		coals.energy=.0
	S.ramp(c,thread,"dens",.42,.0,4.)

static func draw_on(c,art:Dictionary):
	await D.trace(c,art,5,6,1.9)
	if S.S_TESTS:print("SCENE rock drawn at ",c.t)
	await D.trace(c,art,6,8,2.6)
	if S.S_TESTS:print("SCENE boat drawn at ",c.t)

# The song at another strength from then on.
static func settle(c,late:float,gain:float):
	await c.wait(late)
	if c.running():c.song_goal=gain

# A moon that keeps its height over the horizon wherever the lens goes, like the
# clouds do. R.moon stands still in the world, so on so small a globe it shot up
# while the lens moved forward.
static func far_moon(c,h,p:Vector2,eye_h:float,dir:Vector2,up:float,size:float):
	var o=R.moon(c,h,p,eye_h,dir,up,size)
	var g=c.g
	h.tick(func(_dt):
		# In the frame of the cut the lens still stands in the shot before.
		if c.t<=h.born+.001:return
		var eye:Vector3=g.cam.position
		var b:Basis=c.w.frame(c.w.coords(eye))
		var el=deg_to_rad(up)-acos(clampf(c.w.R/eye.length(),-1.,1.))
		var v=(b.x*dir.x+b.z*dir.y).normalized()*cos(el)+b.y*sin(el)
		o.transform=Transform3D(Basis.looking_at(v,b.y),eye+v*90.))
	return o

static func grow(c,row,from:float,to:float,secs:float):
	var t0=c.t
	while c.running() and c.t<t0+secs:
		row.power=lerpf(from,to,(c.t-t0)/secs)
		await c.beat
	row.power=to

# On their knees, hands in the lap, on a thigh or on the ground before them.
static func kneeling(c):
	var legs={"lu":Vector3(.14,-.62,.8),"ll":Vector3(.0,-.04,-1.),"ru":Vector3(.10,-.62,.8),"rl":Vector3(.0,-.04,-1.),"lt":Vector3(.0,-.04,-1.),"rt":Vector3(.0,-.04,-1.)}
	var rows={
		"knees_a":{"la":Vector3(.22,-.96,.14),"lf":Vector3(-.42,-.62,.66),"ra":Vector3(.22,-.96,.10),"rf":Vector3(-.42,-.62,.66),"spine":.20,"head":.26},
		"knees_b":{"la":Vector3(.24,-.92,.30),"lf":Vector3(-.10,-.80,.60),"ra":Vector3(.30,-.95,.02),"rf":Vector3(-.50,-.55,.66),"spine":.32,"head":.12,"turn":-.12},
		"knees_c":{"la":Vector3(.28,-.95,.0),"lf":Vector3(-.55,-.50,.66),"ra":Vector3(.26,-.80,.52),"rf":Vector3(-.75,.60,.30),"spine":.14,"head":.22,"turn":.1},
		"knees_heart":{"la":Vector3(.22,-.96,.14),"lf":Vector3(-.42,-.62,.66),"ra":Vector3(.3,-.7,.5),"rf":Vector3(-1.,.35,.42),"spine":.16,"head":.16}}
	for id in rows:
		rows[id].merge(legs)
		c.poses[id]=rows[id]
