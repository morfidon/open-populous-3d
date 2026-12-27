extends RefCounted
# A boat that turns in circles, lanterns coming down through the snow, and what a boy
# saw from the water: two lamps that went out, one and then the other.
const S=preload("res://stagecraft.gd")
const B=preload("res://stagecraft_b.gd")
const H=preload("res://stage_home.gd")
const W=preload("res://broll.gd")
const X=preload("res://broll_se.gd")
const E=preload("res://scenes/end_m07.gd")
const STILLS=[.8,3.,5.,7.,9.5,12.,14.5,17.,19.5,22.,24.5,27.,30.]
static func run(c):
	var g=c.g
	var w=c.w
	B.poses(c)
	var bay=S.stage_shore(c,g.gates[0].p,5.)
	var sea:Vector2=bay.sea
	var side:Vector2=bay.side
	B.hold(c,bay.p,9.)
	var snow={"night":.78,"rain":.55,"exposure":1.16}
	c.light("snow_night",0,snow)
	c.music("m_still_cold",.65,1.)
	# First the water she turns on. The snow is heard when we are on land.
	c.place("amb_shore_night",.24,.3)
	B.cue(c,"oars_quiet1",null,.3)
	c.hand(.25)
	c.fill(.6)
	B.lift_gate(c,bay.p,14.)
	B.snuff(c,bay.p,14.)
	var p=B.level(c,bay.p+sea*.1,sea,side)
	S.Ground.level(c,[[p,p-sea*3.4,2.7]],.2,4.)
	c.clear(bay.p,18.,false)
	# 1. One oar: it goes round and round.
	var out0:Vector2=bay.berth+sea*7.
	var b=c.boat(out0,side,{"sail":.0,"lantern":false})
	B.strike(c,b)
	var hanne=c.actor("mother",0,out0,B.HANNE.duplicate())
	c.board(hanne,b,2,"row")
	hanne.star=true
	c.glow(b,.55,Color("9fc0ff"),1.5,4.,.1)
	var spin=W.hands(c)
	var turn0:float=b.heading
	var t0:float=c.t
	spin.tick(func(_dt):
		b.heading=turn0+(c.t-t0)*.42
		b.p=out0+Vector2.from_angle((c.t-t0)*.42)*.5)
	c.focus(b,0,.03)
	var y=c.behind(-sea)
	c.cam({"p":out0,"h":.2,"yaw":y+.5,"pitch":52.,"d":12.5,"fov":34,"side":.30},{"yaw":y-.25,"pitch":17.,"d":8.4,"side":.42},4.5,"inout")
	await c.wait(4.4)
	# 2. Four lanterns come down over the snow to where it has run aground.
	c.place("",.0,.4)
	B.air0(c,"amb_snow_hush2",.2)
	b.p=bay.berth+side*(1.5+(p-bay.p).dot(side))-sea*.05
	b.heading=-(-sea).angle()
	hanne.boat=null
	hanne.perch={}
	hanne.p=p
	hanne.set_pose("kneel_low",.0)
	hanne.snap_pose()
	c.face(hanne,-sea,true)
	S.vacate(c,Vector2(999,999),p-sea*8.4-side*3.,2.6)
	# A lamp in every window up there: that is where they came from.
	var hearths=[]
	for q in g.dwellings:
		if !is_instance_valid(q.node) or !q.node.visible or q.p.distance_to(p)>24.:continue
		# Its door and windows look down to the beach, where they are walking up from.
		E.turn(c,q,c.behind(W.bear(c,p+sea*7.-side*2.,q.p)))
		hearths.append(c.glow(q.p-(q.p-p).normalized()*1.1,.9,Color("ffad5c"),1.3,4.4,.1))
	var panes=E.windows(c,p,24.,1.)
	var three=[]
	for i in 3:
		var a=c.actor(["person","woman","villager"][i],0,p-sea*[3.9,4.6,4.1][i]+side*[-1.0,.8,1.7][i],{"face":sea})
		c.give(a,.30)
		three.append(a)
		# The first one stays up the beach: nobody stands between her, Joss and the lens.
		c.walk(a,p-sea*[3.1,2.1,1.7][i]+side*[-.35,.5,1.7][i],false,[.38,.46,.44][i])
	var joss=c.actor("brother",0,p-sea*4.2-side*.05,{"face":sea})
	c.give(joss,.40)
	# They come with their lanterns already burning.
	for row in c.lamps:row.power=1.
	S.stars(c)
	c.look(hanne,joss)
	c.walk(joss,p-sea*.75-side*.1,false,.66)
	var a2=W.lens(c,w.spot(p+sea*.9-side*7.6,.75),w.spot(p-sea*2.2,.45),{"fov":36})
	W.foreground(c,"fir",1.,{"shot":a2,"dist":2.6,"angle":.68,"tall":1.15})
	c.focus(p-sea*1.5,0,.05)
	c.cam(a2,W.lens(c,w.spot(p+sea*1.4-side*6.4,1.5),w.spot(p-sea*.9,.4),{"fov":36}),4.4+long(c,"h7_1"),"linear")
	await c.wait(4.)
	await c.say("h7_1","","",.4)
	# 3. "Turn to the light." The lanterns close round them, the lens goes round too.
	var pool=c.glow(p-sea*.5,.9,Color("ffb066"),.9,3.4,1.4)
	c.walk(three[0],p-sea*2.75+side*.0,false,.30)
	later(c,three[2],p-sea*1.0+side*1.15,.9,.35)
	var talk=.2+long(c,"h7_2")+long(c,"h7_3")+long(c,"h7_4")+.9
	# No bush of the bank hangs in front of the lens on its way round.
	for k in 5:
		for d in [5.4,7.2,9.]:c.clear(p-sea*.4-S.into(c.behind(sea)-lerpf(1.60,.88,k/4.))*d,1.4)
	c.cam({"p":p-sea*.4,"h":.35,"yaw":c.behind(sea)-1.60,"pitch":13.,"d":7.6,"fov":34},{"yaw":c.behind(sea)-.88,"pitch":18.,"d":8.4},talk,"linear")
	c.focus(p,0,.03)
	await c.wait(.2)
	await c.say("h7_2","","",.15)
	c.pose(joss,"raise",.9)
	await c.say("h7_3","","",.15)
	await c.say("h7_4","","",.6)
	# 4. What he saw, holding on, out in the water.
	X.off([joss,hanne]+three)
	b.node.visible=false
	# The sea mirrors a hull also when it is not drawn: it lies elsewhere for this picture.
	var berth0:Vector2=b.p
	b.p=bay.berth-sea*30.
	# The night it happened there was no house near that post.
	var roofs=[]
	for q in g.dwellings:
		if is_instance_valid(q.node) and q.node.visible and q.p.distance_to(bay.p)<22.:
			roofs.append(q.node)
			c.hidden_units.append([q.node,true])
			q.node.visible=false
	panes.on=.0
	for h in hearths:
		if h:h.energy=.0;h.rate=60.
	if pool:pool.energy=.0;pool.rate=60.
	c.light("night",0,{"night":.92,"sunset":.20,"rain":.0,"exposure":1.10})
	c.fill(.2)
	B.air0(c,"amb_shore_night1",.25)
	var foot:Vector2=bay.p.lerp(bay.edge,.35)
	var post=H.post(c,foot,c.dir_yaw(sea))
	var lamps=[H.hang(c,post.left,.44,true,post.grain),H.hang(c,post.right,.44,true,post.grain)]
	for row in lamps:
		row.first=true
		row.power=1.
	var shine=c.glow(foot+sea*.35,.9,Color("ffab57"),.75,3.2,.05)
	c.focus(foot,0,.0)
	# Everything here hangs on her one sentence, however slowly she says it:
	# the cut in the pause before its middle, "One," at 79 hundredths, "the other" at its end.
	var told=long(c,"h7_5")
	c.cam(W.lens(c,w.spot(bay.berth+sea*5.2-side*1.6,1.35),w.spot(foot,.75),{"fov":34}),W.lens(c,w.spot(bay.berth+sea*8.4+side*.6,.62),w.spot(foot+sea*.6,.75),{"fov":34}),.3+told*.455,"linear")
	await c.wait(.2)
	c.say("h7_5")
	# On her words: "One," and then "the other".
	await c.wait(told*.455)
	# From the beach, at a slant, so that the two lamps hang apart: one, and then the other.
	c.cam(W.lens(c,w.spot(foot+side*3.6-sea*5.2,.9),w.spot(foot+sea*1.2,.8),{"fov":36}),W.lens(c,w.spot(foot+side*5.6-sea*5.0,2.1),w.spot(foot+sea*.8,.7),{"fov":36}),told*.545+1.,"linear")
	await c.wait(told*.335)
	c.douse(lamps[1],.18)
	if shine:shine.energy=.4
	await c.wait(told*.16)
	c.douse(lamps[0],.18)
	if shine:shine.energy=.0;shine.rate=6.
	await c.wait(told*.05+.9)
	# 5. Up the hill together, away from the boat, to the lit house.
	post.node.visible=false
	for o in roofs:
		if is_instance_valid(o):o.visible=true
	for row in lamps:c.lamps.erase(row)
	panes.on=1.
	for h in hearths:
		if h:h.energy=1.3
	c.light("snow_night",0,snow)
	c.fill(.7)
	b.p=berth0
	b.node.visible=true
	X.off([joss,hanne]+three,false)
	c.music("m_mid_hanne",.7,2.)
	var line=[joss,hanne]+three
	var place=[[-.9,-.18],[-.95,.2],[-1.7,-.9],[-.1,.9],[-2.1,.7]]
	for i in 5:
		line[i].token+=1
		line[i].set_pose("hold" if i!=1 else "stand",.0)
		line[i].snap_pose()
		line[i].p=p+sea*place[i][0]+side*place[i][1]
		c.face(line[i],-sea,true)
		c.look(line[i])
		later(c,line[i],line[i].p-sea*4.6,[.0,.12,.3,.45,.2][i],[.41,.395,.43,.37,.45][i])
	var walk=.4+long(c,"h7_6")+.3+long(c,"h7_7")+1.6
	c.focus(null,0,.02)
	c.cam(W.lens(c,w.spot(p+sea*5.6-side*3.6,1.2),w.spot(p-sea*1.2,.4),{"fov":36,"side":-.38}),W.lens(c,w.spot(p+sea*8.8-side*1.0,5.6),w.spot(p-sea*3.6,.3),{"fov":38,"side":-.30}),walk+.2,"inout")
	await c.wait(.4)
	await c.say("h7_6","","",.3)
	await c.say("h7_7","","",1.6)

# Nobody sets off in step with the one beside them.
static func later(c,a,to:Vector2,after:float,speed:float):
	await c.wait(after)
	if !c.dead:c.walk(a,to,false,speed)

# How long a line takes, also while its recording is still missing.
static func long(c,id:String)->float:
	var clip=c.clip_of(id,true)
	return clip.get_length() if clip else maxf(1.7,str(c.lines.get(id,{}).get("text","")).length()/15.5+1.)
