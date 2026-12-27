extends "res://kinds/base.gd"

# Red soldiers with no fire on our beach, in a storm. Whoever lights one gets
# four or five of them sitting round it. When the last fire burns the clock
# runs, and nothing happens. That is the point. While the peace holds they
# stand on nobody's side (guests in red), so no bow goes off by itself. A
# spell that hurts, near them, is an answer too: then they are an enemy.
# TASKS: n fires, secs, guests. aux.stage: 0 cold, 1 peace, 2 leaving, 3 war.
const NEAR=14.
const HARM=["skyfire","gale","firestorm","tempest","earthquake","miasma","undertow","hornets","caldera","tsunami","shove","trance"]
const AGROUND=11      # seconds until the storm puts their boats on the sand
const ROWING=14
const Props=preload("res://story_props.gd")
var fleet

func enter():
	s().marks.clear()
	s().timer=0
	s().foes.clear()
	s().wave=0
	var best=null
	# Nobody left over from the road may walk into this.
	for id in v.front.surviving(v.front._row().get("orders",{}).keys()):v.front._retire(v.front._row(),id)
	for k in [3,4,5,0,1,2]:
		var b=v.open_beach(g.BASE,k)
		if best!=null and best.any(func(p):return p.distance_to(b)<1.):continue
		var spots=_clearings(b)
		if best==null or spots.size()>best.size()-1:best=[b]+spots
		if spots.size()>=int(task().n):break
	s().marks.append({"id":"beach","p":best[0],"at":0,"done":0})
	for i in range(1,best.size()):s().marks.append({"id":"spot%d"%i,"p":best[i],"at":0,"done":0})
	s().aux.first=0
	s().aux.stage=0
	v.trace(["the red boats",best])

func _ashore():
	var posts=s().marks.map(func(m):return m.p)
	if posts.size()>1:posts=posts.slice(1)
	var first=0
	for j in int(task().guests):
		var post=posts[j%posts.size()]
		var u=v.guest(post+Vector2.from_angle(j*2.4)*(1.9+.11*j),false,"",false)
		if !u:continue
		g.porter.from_boat(u,moor()[2][j%3],moor()[0],14*(j/3))
		s().caravan.erase(u.id)
		if first==0:first=u.id
		u.yaw=j*1.7
	s().aux.first=first
	g.mixbus.spot("tv_board1",beach(),.7,.3,741)
	v.trace(["aground",first])

# Flat dry places for a fire, close to the boats and apart from each other.
func _clearings(b):
	var list=[]
	for ring in range(2,24):
		for i in 20:
			var q=b+Vector2.from_angle(TAU*i/20.+ring*.3)*ring*.5
			if list.any(func(p):return p.distance_to(q)<4.4):continue
			if g.council.placement(q)!="" or !w.reachable(q,g.BASE):continue
			if !g.council.clear(q,.8,g.council.nearby(q)):continue
			list.append(q)
			if list.size()>=int(task().n):return list
	return list

func beach():return s().marks[0].p

# Where the red boats lie: along the shore from the beach, clear of the blue
# boats the families of the first night came in. [shore, far, hulls]
var berth=[]
func moor():
	if !berth.is_empty():return berth
	var blue=range(7).map(func(k):return Props.family_shore(v,k)[0])
	var lane0=v.sea_lane(beach())
	var along=(lane0[1]-lane0[0]).orthogonal().normalized()
	var merit=-INF
	for off in [0.,5.,-5.,7.,-7.,9.,-9.,11.,-11.]:
		var q=w.nearest(beach()+along*off,3) if off!=0. else beach()
		if q==null or !w.reachable(q,g.BASE):continue
		var lane=v.sea_lane(q)
		var span=lane[0].distance_to(lane[1])
		if span<9. and off!=0.:continue
		var out=(lane[1]-lane[0]).normalized()
		var hulls=[]
		var wet=false
		var d=2.6
		while d<7. and !wet:
			hulls=range(3).map(func(i):return lane[0]+out*d+out.orthogonal()*(i-1)*2.3)
			wet=hulls.all(func(h):return w.altitude(h)<-.05)
			d+=.4
		var gap=INF
		for h in hulls:
			for b in blue:gap=minf(gap,h.distance_to(b))
		var worth=minf(gap,4.)-absf(off)*.05+(2. if wet else 0.)
		if worth>merit:
			merit=worth
			berth=[lane[0],lane[1],hulls,gap,wet]
	v.trace(["red boats lie",berth])
	return berth
func stage():return aux("stage")
func soldiers():
	var list=[]
	var first=aux("first")
	if first==0:return list
	for j in int(task().guests):
		var u=g.by_id(first+j)
		if u and !u.team and u.get("mustered",false):list.append(u)
	return list

func fires():return s().marks.filter(func(m):return m.id.begins_with("fire"))
func burning(m):
	var z=g.council.circles.get(m.p)
	return z!=null and z.lit>=0
func seated():return soldiers().filter(func(u):return u.chain.has("fire") and g.council.idle(u,u.chain))

func step():
	var clock=s().clock
	if stage()==1 and fires().size()>=int(task().n) and fires().all(burning):
		s().timer+=1
		if s().timer==int(task().secs)*HZ/2:v.tale.event("half")
		if s().timer>=int(task().secs)*HZ:_leave_us()
	if aux("first")==0:
		if age()>=AGROUND*HZ:_ashore()
		return
	if clock%8:return
	match stage():
		0,1:_company()
		2:_row_off()
		3:
			s().foes=v.front.surviving(s().foes)
			if clock%12==0:v._patrol_report()
			if s().foes.size()<=2 and clock-aux("war")>110*HZ:
				for id in s().foes.duplicate():v.front._retire(v.front._row(),id)
				s().foes.clear()
	if clock%(8*HZ)==0 and stage()<2:_drum()

# The old woman's drum, a long way off. Recorded, or not at all.
func _drum():
	if ResourceLoader.exists("res://sound/c45_drum_far1.ogg"):
		g.mixbus.spot("c45_drum_far%d"%(1+int(s().clock/(8*HZ))%2),beach(),.3,.2,745)

func _company():
	var people=soldiers()
	for u in people:u.hp=u.max
	# Fires that went out under a wave or a boot are free to be lit again.
	for m in fires():
		if !burning(m):s().marks.erase(m)
	if fires().size()<int(task().n):
		for z in g.council.circles.values():
			if z.lit<0 or z.p.distance_to(beach())>NEAR+2. or fires().any(func(m):return m.p==z.p):continue
			var used=0
			while fires().any(func(m):return m.id=="fire%d"%used):used+=1
			s().marks.append({"id":"fire%d"%used,"p":z.p,"at":s().clock,"done":0})
			_invite(z)
			v.trace(["fire",used+1,z.p])
			if fires().size()>=int(task().n):break
	for m in fires():
		if m.done:continue
		var here=seated().filter(func(u):return u.chain.fire==m.p).size()
		if here>=2 or s().clock-m.at>25*HZ:
			m.done=1
			v.tale.event("seated1")
	if stage()==0 and fires().size()>=int(task().n) and fires().all(func(m):return m.done==1):
		s().aux.stage=1
		v.trace(["peace begins"])
	# Whoever has no place yet, because a fire was new or crowded, asks again.
	if s().clock%(4*HZ)==0:
		for m in fires():
			if burning(m) and people.any(func(u):return !u.chain.has("fire")):_invite(g.council.circles[m.p])

func _invite(z):
	var n=ceili(float(int(task().guests))/int(task().n))
	var free=soldiers().filter(func(u):return !u.chain.has("fire") and w.reachable(u.p,z.p))
	# Counted from the people: the fire learns of a new guest only next tick, and
	# a second call in the same tick would leave nobody for the last fire.
	n-=soldiers().filter(func(u):return u.chain.get("fire")==z.p).size()
	if n<=0 or free.is_empty():return
	free.sort_custom(func(a,b):return a.p.distance_squared_to(z.p)<b.p.distance_squared_to(z.p))
	free=free.slice(0,n)
	for slot in g.council.seats(z.p,free,g.council.nearby(z.p)):
		if free.is_empty():break
		g.waypoints.sentry(free.pop_front(),z.p,slot,z.lit)

func power(id,p):
	if stage()>1 or id not in HARM:return
	var close0=p.distance_to(beach())<12. or soldiers().any(func(u):return u.p.distance_to(p)<8.)
	if close0:_war()

func _war():
	var at=soldiers().map(func(u):return u.p)
	var n=at.size()
	_send_off()
	s().aux.stage=3
	s().aux.war=s().clock
	s().talk.clear()
	v.tale.event("broken")
	# They stand up where they sat.
	var groups=maxi(1,fires().size())
	for k in groups:
		var origin=beach() if fires().is_empty() else fires()[k].p
		var count=floori(float(n)/groups)+int(k<n%groups)
		s().foes.append_array(v.front.raid(w.nearest(origin,4.),g.BASE,count,true,"stay",at.slice(0,count)))
		at=at.slice(count)
	s().wave=1
	s().head=beach()
	g.mixbus.spot("horn",beach(),.4,9.,747)
	v.trace(["truce broken",s().foes.size()])

func _leave_us():
	s().aux.stage=2
	s().aux.left=s().clock
	var list=soldiers()
	for j in list.size():
		var u=list[j]
		# One of them stays behind a moment, to bank the fire.
		if j==list.size()-1:continue
		_to_boat(u,j)
	v.trace(["they get up",list.size()])

func _to_boat(u,j):
	g.waypoints.cancel(u)
	var p=w.nearest(moor()[0]+Vector2.from_angle(j*2.4)*.25*sqrt(j),4)
	if p!=null:g.order(u,p)

func _row_off():
	var t=(s().clock-aux("left"))/HZ
	var list=soldiers()
	if t>=5 and !list.is_empty() and list[-1].chain.has("fire"):_to_boat(list[-1],0)
	for u in list:
		if t>=24 or (t>=4 and u.p.distance_to(moor()[0])<1.9):_take(u)
	if soldiers().is_empty() and aux("rowed")==0:
		s().aux.rowed=s().clock
		v.tale.event("rowed")

func _take(u):
	var boat=fleet.nearest(u.p,7.) if fleet else null
	g.porter.leave(u,"boat",boat.p if boat else null,boat)

# The same people, on the other side from now on: see _war().
func _send_off():
	for u in soldiers():g.porter.swap(u)

func done():
	if stage()==3:return s().foes.is_empty() and s().clock-aux("war")>6*HZ
	return stage()==2 and aux("rowed")>0 and s().clock-aux("rowed")>(ROWING-1)*HZ

func leave():
	s().memory.truce7=stage()!=3

func target():
	if stage()==3:
		for id in s().foes:
			var u=g.by_id(id)
			if u:return u.p
	if stage()<=1:
		for m in s().marks:
			if m.id.begins_with("spot") and !fires().any(func(f):return f.p.distance_to(m.p)<3.6):return m.p
	return beach()

func calls():
	if stage()>1:return []
	return s().marks.filter(func(m):return m.id.begins_with("spot") and !fires().any(func(f):return f.p.distance_to(m.p)<3.6)).map(func(m):return {"p":m.p,"h":.5})

func progress():
	match stage():
		0:return "%d / %d fires"%[fires().size(),int(task().n)]
		1:return "Quiet till morning"
		2:return "First light"
	return "%d left"%s().foes.size()
func ratio():
	if stage()==3:return .9
	return .4*float(fires().size())/int(task().n)+.6*float(s().timer)/(int(task().secs)*HZ)
func hint():
	match stage():
		0:
			if aux("first")==0:return "Three red boats, and nobody steering. The storm is putting them on our beach."
			if fires().is_empty():return "Bring two people to a marked spot by the red boats. They light a fire there. Hurt nobody."
			return "Good. Now another. They'll keep each fire going themselves, so take your people on to the next."
		1:
			if fires().size()<int(task().n):return "A fire went out. Light it again."
			return "Let them sleep. Cast nothing near them."
		2:return "They're going home."
	return "The truce is over. Defend the village."
func banner():return "Under attack" if stage()==3 and !s().foes.is_empty() else ""

# --- pictures ------------------------------------------------------------------
func dress(u):
	if !is_instance_valid(u.body):return
	var cloth=preload("res://people.gd").cloth(g,u,1)
	if u.body.material_override==cloth:return
	u.body.material_override=cloth
	for item in u.model.find_children("*","MeshInstance3D",true,false):
		var key=item.get_meta("livery","")
		if key!="":item.mesh=g.craft.meshes[key+"1"]

func render(dt):
	if Props.Kit.blind():return
	for u in soldiers():dress(u)
	if !fleet:fleet=Props.new(v)
	fleet.used=0
	fleet.frame=dt if g.state!="pause" else 0.
	var lane=moor()
	var out=(lane[1]-lane[0]).normalized()
	var t=0.
	if aux("rowed")>0:t=clampf((float(s().clock)-aux("rowed")+minf(1.,g.step_bank/.025))/(ROWING*HZ),0.,1.)
	var land=clampf((float(s().clock)-s().phase_at+minf(1.,g.step_bank/.025))/(AGROUND*HZ),0.,1.)
	for i in 3:
		var away=maxf(pow(1.-land,1.7),smoothstep(0.,1.,clampf(t*1.15-i*.05,0.,1.)))
		var p=lane[2][i].lerp(lane[1]+out.orthogonal()*(i-1)*2.3,away)
		fleet.show(p,out if t>0. else -out,true,.9 if t>0. else 0.)
	fleet.settle()

func close():
	if fleet:
		# They row on by themselves until nobody sees them.
		fleet.used=0
		fleet.settle()
		for b in fleet.pool:
			if is_instance_valid(b.node):b.node.queue_free()
		fleet=null
	super.close()
