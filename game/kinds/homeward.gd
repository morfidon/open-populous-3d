extends "res://kinds/base.gd"

# The way home with the mast. Fleet and ferry_crossing.gd decide who sails and
# when they are home. This adds the night around it: a slow boat, a cutter
# that steers by our lamp, and a girl with a pan. Lamp lit: she keeps with us
# and shoots, but we can see to row. Lamp shaded: she loses us after a while,
# and we feel our way through the rocks. Wind or lightning on her sail ends it.
const LIT=.44
const SHADED=.26
const LADEN=.52
const CHASE=.7
const RUSH=1.3        # until she is sure of us
const RANGE=4.6
const LOSE=17
const NEAR=8.5
const ABEAM=3.1       # and never closer than this
const FLOOR=24.       # she takes us close, never under

func craft():
	for c in g.fleet.items:
		if c.team or c.air:continue
		if c.passengers.any(func(id):return id in s().riders):return c
	return null

func sailing(c):return c!=null and c.phase=="moving" and c.drop!=null and g.fleet.passage.home_berth(c.drop)
func dark():return s().flag
func cutter():
	return s().marks[0] if !s().marks.is_empty() else null
func cutter_near(p,r):
	var m=cutter()
	return m!=null and m.done==0 and m.p.distance_to(p)<r
func hunting():return cutter()!=null and cutter().done==0
func part(c):
	var a=w.profile.landing
	var b=w.profile.cove
	return clampf((c.p-a).dot(b-a)/(b-a).length_squared(),0.,1.)
func bearing(m):
	var aim=Vector2(aux("bx")*.01-200.,aux("bz")*.01-200.)
	return aim-m.p if aim.distance_to(m.p)>.2 else Vector2.LEFT

# The cutter is a boat under way, not a place.
func keeps():return []

func enter():
	s().flag=false
	s().marks.clear()
	# Patched with planks from the boat that wasn't ours.
	for c in g.fleet.items:
		if !c.team and !c.air:c.hp=maxf(c.hp,.8*c.max)
	v.checkpoint()

# The beach at Reach is narrow. Whoever stays behind steps back for the crew.
func _make_way():
	for c in g.fleet.items:
		if c.team or c.air or c.dock==null or c.phase!="boarding" or c.waiting.is_empty():continue
		for u in g.units:
			if u.team or u.hp<=.0 or u.ship or u.transport or u.foe or u.pin or u.debark>.0 or u.order or u.index<u.route.size():continue
			if u.p.distance_squared_to(c.dock)>27. or !w.reachable(u.p,w.REACH):continue
			var q=w.nearest(w.REACH+Vector2.from_angle(u.id*2.4)*(1.9+.35*(u.id%5)),4)
			if q!=null and q.distance_to(c.dock)>4.4:g.order(u,q)

func step():
	if s().clock%HZ==0:_make_way()
	var c=craft()
	if !sailing(c):return
	var a=s().aux
	var f=part(c)
	s().timer+=1
	# A mast across the thwarts and a boat full of tired people.
	var pace=LADEN if f<.3 or !(cutter()!=null) else (SHADED if dark() else LIT)
	if cutter()!=null and !hunting() and !dark():pace=LADEN
	if c.hp<60.:pace*=.86
	c.velocity=minf(c.velocity,pace)
	if cutter()==null and f>=.27 and f<.8:_sight(c)
	if hunting():_hunt(c)
	elif cutter()!=null and cutter().done>0 and dark() and s().clock-aux("cut_end")>5*HZ and aux("told")==0:
		a.told=1
		g.inform("They've gone past us. The lamp can burn again.",3.5)
	if dark():
		a.rock=aux("rock")+1
		if aux("rock")%(9*HZ)==0:
			# Things in the water that a lamp would have shown us.
			c.hp=maxf(FLOOR,c.hp-9.)
			c.velocity*=.2
			g.mixbus.spot("tv_timber%d"%(1+(aux("rock")/360)%3),c.p,.55,.3,871)
			g.inform("A rock. We felt that one.",2.)
	if c.p.distance_to(w.profile.cove)<NEAR:
		v.tale.event("near")
		if hunting():_end(1,"They won't come in under the village fires.")
		if s().clock%(2*HZ)==0:g.mixbus.spot("tv_coin%d"%(1+(s().clock/80)%3),v.Shore.spot(v,"pim"),.7,.2,872)

func _sight(c):
	var back=(w.profile.landing-w.profile.cove).normalized()
	var from=c.p+back*4.
	var found=false
	for d in [10.,9.,8.,7.,6.,5.]:
		for k in [2.6,-2.6,1.2,-1.2,4.2,-4.2,0.]:
			var q=c.p+back*d+back.orthogonal()*k
			if found or !_open(q,c.p):continue
			from=q
			found=true
	s().marks.append({"id":"cutter","p":from,"at":s().clock,"done":0})
	_heading(c.p)
	g.mana=maxf(g.mana,g.A.ACTIONS.gale.light+1.)
	g.mixbus.spot("horn",from,.5,1.,870)
	v.tale.event("cutter")
	v.trace(["cutter",from,"ours",c.p,c.hp])

func _open(a,b):
	for i in 13:
		if w.altitude(a.lerp(b,i/12.))>-.1:return false
	return true

func _heading(p):
	s().aux.bx=roundi((p.x+200.)*100.)
	s().aux.bz=roundi((p.y+200.)*100.)

func _hunt(c):
	var m=cutter()
	var a=s().aux
	if s().clock-m.at==20*HZ and aux("chose")==0:v.tale.event("lamp_on")
	if dark():
		a.blind=aux("blind")+1
		if aux("blind")>=LOSE*HZ:
			_end(1,"They've lost our light.")
			return
	else:
		a.blind=0
		_heading(c.p)
	var aim=Vector2(aux("bx")*.01-200.,aux("bz")*.01-200.)
	var gap=m.p.distance_to(c.p)
	# She is faster, but she wants us alive and the mast dry: she hangs back.
	var speed=CHASE if gap>3.4 or dark() else LIT
	if gap>5.4 and !dark():speed=RUSH
	if gap>2.7 or dark():
		for turn in [0.,.7,-.7,1.3,-1.3,1.9,-1.9]:
			var q=m.p+m.p.direction_to(aim).rotated(turn)*minf(speed/HZ,m.p.distance_to(aim))
			# Blind or not, two hulls never lie in one another.
			var apart=q.distance_to(c.p)
			if w.altitude(q)<-.05 and (apart>=ABEAM or apart>gap):
				m.p=q
				break
	if !dark() and gap<RANGE and s().clock-aux("shot")>=int(2.6*HZ):
		a.shot=s().clock
		# Real arrows, real holes. Her last ones only frighten.
		g.bolt(m.p,c.p,g.FIRE,c.id,9. if c.hp-9.>FLOOR else 0.,.5,"craft")
		s().count=mini(100,s().count+1)
		g.mixbus.spot("tv_string%d"%(1+s().count%3),m.p,.6,.2,873)
		v.tale.event("shot%d"%s().count)

func _end(how,words):
	cutter().done=how
	s().talk=s().talk.filter(func(row):return row[0] not in ["m5_cutter","m5_shade"])
	s().aux.cut_end=s().clock
	g.inform(words,3.5)
	v.tale.event("lost" if how==1 else "torn")
	v.trace(["cutter over",how,"shots",s().count,"dark",aux("rock")])

func power(id,p):
	if id in ["gale","skyfire","tempest"] and cutter_near(p,5. if id!="skyfire" else 3.2):
		g.fx.burst(cutter().p,g.CYAN if id=="gale" else g.FIRE,1.1)
		g.mixbus.spot("shatter",cutter().p,.8,.2,874)
		_end(2,"Her sail's gone. She can't follow us now.")
	return false

func button():
	if cutter()==null or !sailing(craft()):return {}
	return {"id":"lamp","label":"Uncover the lamp" if dark() else "Shade the lamp","on":dark()}

# A lamp, and a hand over it.
func sign(board,p,ink):
	board.draw_arc(p+Vector2(1,2),6.,0.,TAU,18,ink,2.,true)
	board.draw_line(p+Vector2(-3,-7),p+Vector2(5,-7),ink,2.,true)
	if dark():board.draw_line(p+Vector2(-9,10),p+Vector2(11,-8),ink,2.4,true)
	else:board.draw_circle(p+Vector2(1,2),2.6,ink)

func press():
	s().flag=!s().flag
	s().aux.chose=1
	g.mixbus.spot("tv_paper%d"%(1+int(s().flag)),craft().p if craft() else w.profile.cove,.6,.2,875)
	if s().flag:v.tale.event("lamp_off")
	elif hunting():v.tale.event("lamp_on")

func done():return g.fleet.expedition_returned()>0
func leave():s().flag=false
func working():return g.fleet.homeward_committed()
func target():
	var c=craft()
	if sailing(c) and c.p.distance_to(w.profile.cove)<NEAR:return v.Shore.spot(v,"pim")
	return g.fleet.homeward_target()
func progress():
	var c=craft()
	if sailing(c):return "%s   hull %d%%"%["Lamp shaded" if dark() else "Homeward",roundi(100.*c.hp/c.max)] if cutter()!=null else "Homeward   %d%%"%roundi(100.*part(c))
	return g.fleet.homeward_status()
func ratio():
	var c=craft()
	return part(c) if sailing(c) else 0.
func hint():
	if hunting():return "Shade the lamp and they lose us, but we row blind. Leave it lit and they shoot, but we can see."
	var c=craft()
	if sailing(c) and c.p.distance_to(w.profile.cove)<NEAR:return "Somebody is beating a pan on the beach. Steer for that."
	return g.fleet.homeward_hint()
func banner():return "Hunted" if hunting() else ""
