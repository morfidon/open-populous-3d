extends RefCounted
# "Go to bed". The village the player really built. A day and a night run
# over its roofs, a boat grows old on the beach because nobody needs it, the tide goes
# out and leaves lamps standing on the sand, one for each point, and somebody finally
# says that they may sleep.
# Seven shots: hours over the village / a house in the morning / the idle boat / the lamps
# on the sand / the last one / the way home / she stays up. After Slack Water the sea comes
# first, and the house stays out.
const S=preload("res://stagecraft.gd")
const Terrace=preload("res://terrace.gd")
const H=preload("res://stage_home.gd")
const B=preload("res://stagecraft_b.gd")
const World=preload("res://broll.gd")
const Rooms=preload("res://interiors.gd")
const STILLS=[1.5,4.5,6.6,8.,10.5,12.5,15.5,17.,21.,23.,27.,28.5,31.,33.,34.,36.]
# What a house gives its own yard by night.
const LIT=.5
static func run(c):
	var g=c.g
	var home:Vector2=g.BASE
	var tide=g.tide
	var score=tide.score if tide else [12,8]
	var slack=OS.get_cmdline_user_args().has("ending=slack") or (tide and str(tide.ended)=="slack")
	var narrow=!slack and score[0]-score[1]<4 and g.village!=null and g.village.red_health>.0
	c.music("mu_end_long",.8,.3)
	c.fill(.8)
	# The houses in the order they went up.
	var stops=[home]
	for q in g.dwellings:
		if q.team==0 and stops.size()<5 and q.p.distance_to(stops[-1])>1.8 and q.p.distance_to(home)<18.:stops.append(q.p)
	var bay=S.stage_shore(c,home)
	H.clear(c,bay.p,9.)
	# Their own people wait anywhere, also on a cliff: only the scene has people.
	for q in stops:c.clear(q,12.,false)
	var yaw=H.lens_side(c,home,c.dir_yaw(bay.p-home),10.)
	var front0=home-S.into(yaw)*(S.radius_of(c,home)+1.4)
	S.Ground.green(c,[[front0-S.right_of(yaw)*3.4,front0+S.right_of(yaw)*3.4,1.]],4.,c.w.altitude(home))
	c.hand(.12)
	if slack:
		# The sea has been glass for three days. Then it breathes.
		c.light("dawn",0,{"night":.12})
		c.focus(null,0,.0)
		c.say("lg_4")
		await c.cam(World.horizon(c,bay.edge,1.,bay.sea.rotated(-.22),{"lift":2.,"fov":38.}),World.horizon(c,World.go(c,bay.edge,bay.sea,1.6),2.7,bay.sea.rotated(.2),{"lift":-2.,"fov":36.}),5.,"soft")
	# 1. When we got here there was one fire. The lens goes round it while hours run by.
	var folk0=[]
	for i in 6:
		var out0=-S.into(yaw)
		var q=home+out0*(S.radius_of(c,home)+.9+.5*(i%3))+S.right_of(yaw)*((i-2.5)*.75)
		if !c.w.passable(q):continue
		folk0.append(c.actor(["villager","woman","child","elder","mother","villager"][i],0,q,{"face":S.right_of(yaw)*(1. if i%2 else -1.)}))
		if i%2:c.walk(folk0[-1],q+S.right_of(yaw)*(1.6 if i%4==1 else -1.6),false,.24)
	H.easy(c)
	S.stars(c)
	var sides=stops.map(func(q):return H.lens_side(c,q,yaw,10.))
	sides[0]=yaw
	var near=[]
	for i in mini(2,stops.size()):
		for x in [-3.5,.0,3.5]:near.append(stops[i]-S.into(sides[i])*8.+S.right_of(sides[i])*x)
	no_towers(c,range(stops.size()).map(func(i):return stops[i]-S.into(sides[i])*11.)+near)
	nobody_else(c,home,22.)
	# Low and close to the door: higher and wider the whole roof glowed like embers.
	for q in stops:c.glow(q-S.into(yaw)*(S.radius_of(c,q)+.45),.0,Color("ffab57"),.22,1.7,1.2)
	calm(c,stops)
	c.light("day",0)
	turn(c,["gold","dusk","night"],[1.6,2.1,2.3])
	c.focus(null,0,.02)
	light_up(c,0,4.)
	c.say("lg_1")
	await c.cam({"p":home,"yaw":yaw+.42,"pitch":20.,"d":12.,"h":.3,"fov":36},{"yaw":yaw-.34,"d":15.5,"pitch":33.,"h":.6},6.4,"linear")
	# 2. Morning again, up from behind the leaves in front of the second house.
	if stops.size()>1 and !slack:
		# Who stands close to this lens would be cut off by its edge.
		var eye1:Vector2=stops[1]-S.into(sides[1])*10.5
		for who in folk0:who.set_visible(who.p.distance_to(eye1)>13.)
		# Two who are up already: she stands before the big house, he comes past from the fence.
		var front1:Vector2=stops[1]-S.into(sides[1])*2.7
		var over1:Vector2=S.right_of(sides[1])
		var early=[c.actor("woman",0,front1-over1*2.7+S.into(sides[1])*.5,{"face":over1}),c.actor("villager",0,front1-over1*1.2,{"face":-over1})]
		H.easy(c,early)
		S.stars(c,early)
		c.look(early[0],early[1])
		c.walk(early[1],front1-over1*4.,false,.5)
		# The fires of the night are out before the picture opens, not while one looks.
		for a in c.g.climate.lamps:a.fade=.0
		c.light("dawn",0,{"night":.12,"sunset":.48})
		c.light("day",3.4)
		await World.rock_reveal(c,stops[1],{"light":"","kind":"shrub","secs":4.2,"d":10.5,"h":3.2,"yaw":sides[1],"units":true})
		for who in early:c.dismiss(who)
	# 3. A boat that was packed twice, or that nobody looks at any more.
	var packed=idle(c,bay)
	c.light("gold",0)
	c.light("dusk",5.4)
	if !slack:c.say("lg_2" if narrow else "lg_3")
	c.focus(bay.edge,0,.04)
	await c.cam(World.horizon(c,World.go(c,World.go(c,bay.p,-bay.sea,5.2),bay.side,-3.4),1.,bay.sea.rotated(.79),{"lift":1.5,"fov":35.}),World.horizon(c,World.go(c,World.go(c,bay.p,-bay.sea,6.4),bay.side,-.4),2.3,bay.sea.rotated(.36),{"lift":-3.5,"fov":36.}),5.,"linear")
	# The boat, its people and its mirror in the sea leave in the same moment as the picture.
	packed.call()
	# From now on it is night: every house has its lamp before the picture opens.
	for i in range(1,c.glows.size()):c.glows[i].energy=LIT
	# 4. What the sea gave back: one lamp for each point, on sand that was sea.
	for who in folk0:c.dismiss(who)
	c.light("first",0,{"night":.84,"sunset":.4,"exposure":.95})
	var p:Vector2=bay.p
	var sea:Vector2=bay.sea
	var side:Vector2=bay.side
	var points=clampi(score[0],3,24)
	# The bench ends its match after one second, before anybody has a point.
	if g.elapsed<5. and OS.get_cmdline_user_args().has("--test-run"):points=12
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("points="):points=int(arg.substr(7))
	var stand=[]
	var stand0:Vector2=p+sea*.85+side*.85
	var rest0:Vector2=stand0-side*.62+sea*.12
	# Where the old man will walk, and where she will sit at the end: no lamp there.
	var from0:Vector2=stand0-side*2.2-sea*.7
	var seat0:Vector2=p+side*.1+sea*.3
	# The last of them is still on its way, in somebody's hands.
	for i in points-1:
		for tries in 60:
			# Up from the waterline, wherever the beach bends to.
			var q=p+side*c.rng.randf_range(-3.4,4.4)+sea*3.2
			for step in 50:
				if c.w.altitude(q)>.0:break
				q-=sea*.1
			q-=sea*c.rng.randf_range(-.15,.55)
			var h=c.w.altitude(q)
			if h<-.04 or h>.5 or stand.any(func(s):return s.p.distance_to(q)<.62) or q.distance_to(stand0)<.6 or q.distance_to(seat0)<.5 or Geometry2D.get_closest_point_to_segment(q,from0,rest0).distance_to(q)<.6:continue
			var row=c.lamp(q,.0,.34+.06*c.rng.randf(),false)
			# It stands there from the first moment, dark: only the flame comes while we look.
			row.power=1.
			stand.append(row)
			puddle(c,q,row)
			break
	var fire=H.flat_spot(c,p-sea*1.9+side*1.2,1.1,[[p-sea*.35,.9]],2.6)
	# The whole circle sits level, not only the stones.
	fire=Terrace.lawn(c,fire,1.35,1.2,[[p-sea*.35,.5]],1.2)
	var camp=c.fire(fire,.8)
	# It has burned for hours: no flame grows while the picture opens.
	if camp:camp.lit-=240
	var keeper=c.actor("navigator",0,stand0,{"face":(sea-side*.3).normalized()})
	# The side of the sea stays free: that is where she will stand and speak.
	var folk=c.crowd(8,fire,1.4,{"face":fire,"pose":"sit","inner":.85,"gap":.7,"arc":[sea.angle()+1.2,sea.angle()+TAU-1.2]})
	# The one who has been here longest gets to set down the last one.
	var old=c.actor("elder",0,stand0-side*3.-sea*1.1,{"face":side})
	c.give(old,.36).first=true
	H.easy(c)
	S.stars(c)
	var across:Vector2=side
	stand.sort_custom(func(x,y):return (x.p-p).dot(across)<(y.p-p).dot(across))
	# At first there is nobody: the sea has put them down by itself.
	for who in [keeper,old]:who.set_visible(false)
	# Never "tide" alone: under that name lies a spoken lesson of the tutorial.
	# The recording itself is very soft (-37 dB): at .7 the sea lies some 12 dB under the music.
	S.place(c,"amb_shore_night",.7)
	wave(c,bay.edge,4.4)
	# One flame is heard at the start of the row, one in the middle, one at its end.
	var few=[0,stand.size()/2,stand.size()-1]
	for i in stand.size():wake(c,stand[i],.3+3.6*i/float(maxi(1,stand.size())),i in few)
	c.look(folk,keeper)
	# Along the row, lamp by lamp, and the sea beside it. Their fire is far back.
	c.focus(null,0,.03)
	await c.cam(S.shot(c,bay.edge-side*8.4+sea*1.2,.9,bay.edge-side*.5+sea*.4,.3,{"fov":34}),S.shot(c,bay.edge-side*5.4+sea*2.6,1.7,bay.edge+side*2.6+sea*.2,.3,{"fov":35}),5.4,"linear")
	# 5. The last lamp comes to join them. The lens is out over the water and rising.
	for who in [keeper,old]:who.set_visible(true)
	old.p=from0
	c.face(old,rest0,true)
	c.walk(old,rest0-side*.3-sea*.12,false,.5)
	c.look(keeper,old)
	c.focus(keeper,0,.02)
	c.cam(S.shot(c,p+sea*8.4+side*3.8,1.1,p-sea*.4-side*.9,.5,{"fov":32}),S.shot(c,p+sea*9.2-side*.6,3.6,p-sea*.8-side*.3,.4,{"fov":34}),5.8,"soft")
	await c.wait(2.7)
	c.pose(old,"kneel_offer",1.)
	await c.wait(1.)
	for row in c.lamps:
		if is_same(row.get("who"),old):settle(c,row,old,rest0)
	await c.wait(.9)
	c.pose(old,"easy",1.2,.86)
	await c.wait(1.2)
	# 6. Go to bed, all of you. One after another, by the level way, seen from above.
	# It is still night. Morning only begins: nobody is sent to bed in daylight.
	c.light("first",0,{"night":.8,"sunset":.4,"exposure":.98})
	c.light("first",6.,{"night":.6,"sunset":.6,"exposure":1.})
	old.token+=1
	old.moving=false
	old.p=fire-side*2.1+sea*.4
	c.face(old,side,true)
	c.pose(old,"easy",.05,.86)
	keeper.p=fire+sea*1.95+side*.2
	c.face(keeper,fire,true)
	c.look(folk+[old],keeper)
	var path=way_home(c,fire,stops)
	var beds:Vector2=path[0]
	var row0:Vector2=(beds-fire).normalized().orthogonal()
	# Who sits nearest to the houses goes first, and each keeps to the side where they sat:
	# nobody walks through anybody.
	var ahead:Vector2=(beds-fire).normalized()
	folk.sort_custom(func(x,y):return (x.p-fire).dot(ahead)>(y.p-fire).dot(ahead))
	# Who sat with their back to the sea is on the way already: from there one would first walk
	# towards the lens, away from the houses.
	for who in folk.duplicate():
		if (who.p-fire).normalized().dot(ahead)<-.25:
			folk.erase(who)
			c.dismiss(who)
	var lanes=folk.duplicate()
	lanes.sort_custom(func(x,y):return (x.p-fire).dot(row0)<(y.p-fire).dot(row0))
	for i in folk.size():
		if i%3==0:c.give(folk[i],.28)
		off(c,folk[i],beds+row0*((lanes.find(folk[i])-(folk.size()-1)*.5)*.45),(.2+.45*i if i<3 else 2.4+.25*(i-3)),fire,folk.map(func(q):return q.p)+[keeper.p,old.p],2.1+.38*(i%3),path.slice(1))
	off(c,old,beds+row0*(2.2 if (old.p-fire).dot(row0)>.0 else -2.2),3.4,fire,[keeper.p],2.15,path.slice(1))
	H.dim(c,camp,.13,5.4)
	# Some have gone already. The others want to be told.
	told(c,2.75)
	c.focus(null,0,.02)
	# From the lamps on the sand round to the houses they are going to.
	var over=c.behind((side-sea*.6).normalized())
	var over2=over+angle_difference(over,c.behind(((beds-fire).normalized()+side*.45).normalized()))
	await c.cam({"p":fire+side*.6,"h":.3,"yaw":over,"pitch":44.,"d":11.,"fov":34},{"p":fire.lerp(beds,.26)+side*.6,"yaw":over2,"pitch":24.,"d":13.5,"fov":36},6.,"soft")
	# 7. Everybody is indoors. She stays up a little, and so do the lamps.
	for who in folk+[old]:c.dismiss(who)
	keeper.token+=1
	keeper.moving=false
	keeper.go("idle")
	# On the easier sand, among them.
	keeper.p=seat0
	c.face(keeper,(sea-side*.45).normalized(),true)
	c.look(keeper)
	c.pose(keeper,"sit",.0)
	keeper.snap_pose()
	c.focus(null,0,.0)
	# From over the water, back and up: the lamps, she among them, and the dark houses with
	# their lights behind her. She keeps to the right of the card.
	c.light("dawn",0,{"night":.46,"sunset":.75,"exposure":1.})
	c.light("dawn",10.,{"night":.26,"sunset":.9,"exposure":.98})
	c.cam(S.shot(c,p+sea*2.4-side*9.3,1.3,p+sea*.9+side*6.4,.7,{"fov":36,"side":.25}),S.shot(c,p+sea*8.5-side*10.5,6.8,p+sea*.2+side*10.,.7,{"fov":38,"side":.31}),9.,"soft")
	c.card("The village is asleep.",["%d lamps on the sand"%(stand.size()+1)])
	await c.wait(2.8)

static func told(c,late:float):
	await c.wait(late)
	c.say("lg_5")

# A boat of theirs drawn up at the edge, its cloth stowed, a gull over it. It was packed, and
# now they carry it all home again: one is on his way with a basket, one sets down a jar
# beside the rest, and an old man sits in the empty boat. Returns what takes it all away.
static func idle(c,bay:Dictionary)->Callable:
	var sea:Vector2=bay.sea
	var side:Vector2=bay.side
	World.pass_by(c,World.hands(c),bay.p,{"sign":1.,"seed":1,"dir":sea,"secs":5.6},7.,1,1.7)
	var way:Vector2=(side*.6-sea).normalized()
	var b=c.boat(bay.berth+sea*.5+side*1.4,way,{"sail":.0,"lantern":false})
	B.strike(c,b)
	# Up on dry sand, on the side of the lens.
	var dry=func(q:Vector2)->Vector2:
		for i in 30:
			if c.w.altitude(q)>.13:break
			q-=sea*.08
		return q
	var pile:Vector2=dry.call(bay.edge-side*.5)
	var things=[]
	for row in [["barrel",.0,.0],["jar0",.30,-.10],["basket",-.12,-.33],["jar2",.22,.26]]:
		var q=pile+side*row[1]+sea*row[2]
		things.append(goods(c,row[0],S.at(c,q,row[1]*9.,-.012)))
	for row in [["basket",.62,.02],["barrel",-.34,.0],["jar1",.36,.05]]:
		var o=goods(c,row[0],Transform3D(Basis(Vector3.UP,row[1]*5.),Vector3(row[1],.10,row[2])))
		o.reparent(b.node,false)
		things.append(o)
	var old=c.actor("elder",0,b.p)
	c.board(old,b,2)
	var man=c.actor("villager",0,dry.call(bay.edge+side*6.0-sea*1.2),{"face":side})
	var load0=goods(c,"basket",S.at(c,man.p,.0))
	S.carry(c,load0,man,Vector3(.0,-.05,.09))
	man.set_pose("hold",.0)
	man.snap_pose()
	var from:Vector2=dry.call(pile+side*.8+sea*.6)
	var she=c.actor("woman",0,from,{"face":pile-from})
	var jar=goods(c,"jar1",S.at(c,she.p,.0))
	S.carry(c,jar,she,Vector3(.0,-.07,.09))
	she.set_pose("hold",.0)
	she.snap_pose()
	things.append_array([load0,jar])
	H.easy(c,[old])
	S.stars(c,[old,man,she])
	c.look(old,man)
	c.look([man,she])
	c.walk(man,dry.call(bay.edge+side*8.2-sea*2.1),false,.46)
	unload(c,she,jar,pile+side*.5-sea*.05,side)
	return func():
		for who in [old,man,she]:c.dismiss(who)
		for o in things:
			if is_instance_valid(o):
				o.visible=false
				o.queue_free()
		c.boats.erase(b)
		b.token+=1
		b.node.visible=false
		b.node.queue_free()

static func unload(c,who,jar:Node3D,q:Vector2,side:Vector2):
	await c.wait(.35)
	await c.walk(who,q+side*.26,false,.4)
	if c.dead or !is_instance_valid(who.node) or !is_instance_valid(jar):return
	c.pose(who,"kneel_offer",.9)
	await c.wait(.8)
	if c.dead or !is_instance_valid(jar):return
	await S.put_down(c,jar,S.at(c,q,.4,-.012),.5)
	if !c.dead and is_instance_valid(who.node):c.pose(who,"easy",1.1,.86)

# Barrels, baskets and jars as they stand in the houses of the game, in their size there.
static func goods(c,kind:String,xf:Transform3D)->Node3D:
	var o=S.node(c,xf)
	if !Rooms.ready(c.g) or !Rooms.kit.has(kind):return o
	var made=Rooms.Build.new()
	made.piece(Rooms.kit[kind],Transform3D(Basis.from_scale(Vector3.ONE*Rooms.SIZE[kind]*.86),Vector3.ZERO))
	S.part(o,made.done(),Rooms.paint,Vector3.ZERO)
	return o

# The air keeps the light of the last pictures for a moment: after a cut from evening to
# night the far trees stayed gold for four frames. For this one cut it forgets.
# The torches in the yards burn as they do, but they no longer light the roofs.
static func calm(c,stops:Array):
	var rows=[]
	for a in c.g.climate.lamps:
		if a.has("tower") or !stops.any(func(q):return a.p.distance_to(q)<3.6):continue
		rows.append([a.lamp,a.lamp.omni_range,a.lamp.light_color])
		# Its strength is set anew every frame, its colour is not.
		a.lamp.omni_range*=.55
		a.lamp.light_color*=.3
	print("SCENE torches turned down ",rows.map(func(q):return snappedf(q[1],.1)))
	c.stage.tree_exiting.connect(func():
		for q in rows:
			if is_instance_valid(q[0]):
				q[0].omni_range=q[1]
				q[0].light_color=q[2])

static func wave(c,p:Vector2,late:float):
	await c.wait(late)
	if !c.dead:c.sound("tide1",p,.6)

# Out of the hands and onto the sand, without a jump.
static func settle(c,row,who,q:Vector2):
	var from:Vector3=row.get("now",who.hand_point())
	var to:Vector3=c.w.spot(q,.23*row.size)
	row.erase("who")
	row.at=from
	row.p=q
	var t0=c.t
	while c.running() and c.t<t0+.8:
		row.at=from.lerp(to,smoothstep(.0,1.,(c.t-t0)/.8))
		await c.beat
	row.at=to
	puddle(c,q,row)

# Hours pass, one after another, faster than they should.
static func turn(c,kinds:Array,secs:Array):
	for i in kinds.size():
		if !c.running():return
		await c.light(kinds[i],secs[i],{"night":.86} if kinds[i]=="night" else {})

static func light_up(c,i:int,late:float):
	await c.wait(late)
	if !c.dead and i<c.glows.size():
		c.glows[i].energy=LIT
		c.sound("lamp_light",c.glows[i].target,.4)

static func wake(c,row,late:float,heard:bool):
	await c.wait(late)
	if c.dead:return
	if heard:c.kindle(row,.8)
	else:
		row.flame=1.
		row.rate=1./.8
		if c.fast:row.lit=1.

static func off(c,who,to:Vector2,late:float,fire:Vector2,others:Array,ring:float=2.15,then:Array=[]):
	# First out of the circle between the ones who still sit, then round behind
	# them, on the side that stays level. Nobody climbs a rock to get to bed.
	var from:Vector2=who.p-fire
	var out=from.angle()
	var free=-INF
	for k in [0,1,-1,2,-2,3,-3,4,-4]:
		var q=fire+Vector2.from_angle(from.angle()+k*.22)*ring
		var room=INF
		for o in others:
			if o.distance_to(who.p)>.05:room=minf(room,Geometry2D.get_closest_point_to_segment(o,who.p,q).distance_to(o))
		room=minf(room,.42)-absf(k)*.01
		if room>free:
			free=room
			out=from.angle()+k*.22
	var goal=(to-fire).angle()
	var way=[]
	var best=INF
	for s in [1.,-1.]:
		var far=fposmod((goal-out)*s,TAU)
		var one=[fire+Vector2.from_angle(out)*ring]
		for i in int(far/.5):
			# Once the fire is out of the way they go straight home.
			if Geometry2D.get_closest_point_to_segment(fire,one[-1],to).distance_to(fire)>ring*.85:break
			one.append(fire+Vector2.from_angle(out+s*(i+1)*.5)*ring)
		one.append(to)
		var up=climb(c,who.p,one)+far*.03
		if up<best:
			best=up
			way=one
	# Whoever has a free line to the houses takes it, and never a step away from them first.
	var clear=Geometry2D.get_closest_point_to_segment(fire,who.p,to).distance_to(fire)>.8
	for o in others:
		if o.distance_to(who.p)>.05 and Geometry2D.get_closest_point_to_segment(o,who.p,to).distance_to(o)<.3:clear=false
	if clear and climb(c,who.p,[to])<1.4:way=[to]
	way.append_array(then)
	await c.wait(late)
	if c.dead or !is_instance_valid(who.node):return
	c.pose(who,"easy",1.1,.8)
	# Whoever has no level way gets up like the others, and stays a little longer.
	if climb(c,who.p,way)>1.4:return
	await c.wait(.9)
	if c.dead or !is_instance_valid(who.node):return
	for i in way.size():
		var mine=who.token+1
		await c.walk(who,way[i],false,.7,i<way.size()-1)
		if c.dead or !is_instance_valid(who.node) or who.token!=mine:return

# Their own builders and guards wait where the battle left them, some on a hillside:
# only the people of the scene are in the picture. Trees and fences stay.
static func nobody_else(c,p:Vector2,r:float):
	c.clear(p,r,false)
	for m in c.g.board.find_children("*","Skeleton3D",true,false):
		if c.stage.is_ancestor_of(m) or !m.is_visible_in_tree() or c.w.coords(m.global_position).distance_to(p)>r:continue
		var body=m.get_parent()
		if !(body is Node3D):continue
		c.hidden_units.append([body,body.visible])
		body.visible=false

# A lookout right under the lens filled a third of the picture with its roof.
static func no_towers(c,eyes:Array):
	var rows=[]
	for a in c.g.climate.lamps:
		if !a.has("tower") or !eyes.any(func(q):return a.p.distance_to(q)<6.6):continue
		rows.append([a.node,a.node.position])
		rows.append([a.tower,a.tower.position])
	for q in rows:c.hidden_units.append([q[0],true])
	var o=B.Dark.new()
	o.rows=rows
	c.stage.add_child(o)
	print("SCENE towers out of the lens ",rows.size()/2)

# Behind the backs of those who sit.

# How far this way leaves the height it starts from.
static func climb(c,from:Vector2,way:Array)->float:
	var h0:float=c.w.altitude(from)
	var worst=.0
	var a=from
	for b in way:
		for i in 24:
			var h:float=c.w.altitude(a.lerp(b,(i+1)/24.))
			worst=maxf(worst,maxf(h-h0,.6 if h<.02 else .0))
		a=b
	return worst

# Wet sand round the foot of a lamp, with no rim: a disc of water stood out of the
# slope like a plate.
static func puddle(c,q:Vector2,_row):
	var r=c.rng.randf_range(.30,.42)
	S.shadow(c,q,c.rng.randf()*TAU,Vector2(r*1.25,r),.34)

# The way from the fire to the door of the nearest house of theirs, by the gap in the fence:
# round every panel, tree and wall and over no cliff. Only its corners are given back.
static func way_home(c,from:Vector2,stops:Array)->Array:
	const CELL=.4
	const HALF=40
	var posts=[]
	for q in c.w.occupied:posts.append([q[0],q[1]+.2])
	for q in c.g.outposts.records:
		if q is Dictionary and q.has("p"):posts.append([q.p,.6])
	for q in c.w.props:
		if !q.small and !q.has("staged") and !q.get("cleared",false):posts.append([q.p,.4])
	var net=AStarGrid2D.new()
	net.region=Rect2i(-HALF,-HALF,HALF*2+1,HALF*2+1)
	net.cell_size=Vector2.ONE*CELL
	net.offset=from
	net.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	net.update()
	for x in range(-HALF,HALF+1):
		for y in range(-HALF,HALF+1):
			var id=Vector2i(x,y)
			var q=net.get_point_position(id)
			var h:float=c.w.altitude(q)
			var steep:float=(absf(c.w.altitude(q+Vector2(.4,0))-h)+absf(c.w.altitude(q+Vector2(0,.4))-h))/.4
			net.set_point_weight_scale(id,1.+4.*steep)
			if h<.1 or steep>.9:net.set_point_solid(id)
	for post in posts:
		var mid=Vector2i(((post[0]-from)/CELL).round())
		var n=ceili(post[1]/CELL)
		for x in range(-n,n+1):
			for y in range(-n,n+1):
				var id=mid+Vector2i(x,y)
				if net.is_in_boundsv(id) and net.get_point_position(id).distance_to(post[0])<post[1]:net.set_point_solid(id)
	net.set_point_solid(Vector2i.ZERO,false)
	var free=func(a:Vector2,b:Vector2)->bool:
		var n=ceili(a.distance_to(b)/.2)
		for i in n+1:
			if net.is_point_solid(Vector2i(((a.lerp(b,i/float(maxi(1,n)))-from)/CELL).round())):return false
		return true
	var best=INF
	var line=[]
	for house in stops:
		for k in 16:
			var id=Vector2i(((house+Vector2.from_angle(k*TAU/16.)*2.2-from)/CELL).round())
			if !net.is_in_boundsv(id) or net.is_point_solid(id):continue
			var way=net.get_point_path(Vector2i.ZERO,id)
			if way.is_empty() or way.size()>=best:continue
			best=way.size()
			line=Array(way)
	if line.is_empty():return [from+(stops[0]-from).normalized()*6.]
	var out=[]
	var i=0
	while i<line.size()-1:
		var j=line.size()-1
		while j>i+1 and !free.call(line[i],line[j]):j-=1
		out.append(line[j])
		i=j
	print("SCENE way home ",from," by ",out)
	return out
