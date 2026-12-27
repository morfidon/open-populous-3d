extends RefCounted
# In two chapters the same working skiff can carry several parties across a
# channel. The extra people walk to the quay and wait on land. Only the five
# actual seats use the ship/transport fields in the regular fleet manifest.
var fleet
var g
var w

func _init(owner):
	fleet=owner
	g=fleet.g
	w=fleet.w

func ledger():
	if !w.profile.has("harbour") or !g.mission:return null
	return g.mission.state.get("voyagers")

func boat(c):
	if c.air or c.team:return null
	var d=ledger()
	return d.boats.get(c.id) if d and !d.is_empty() else null

func launch(c):
	if c.air or c.team:return
	var d=ledger()
	if d==null:return
	if d.is_empty():
		d.built=0
		d.landed=[]
		d.boats={}
	d.built+=1
	d.boats[c.id]={"crew":[],"pier":null,"goal":null,"returning":false,"queue":{}}

func sink(c):
	var d=ledger()
	if d and !d.is_empty():d.boats.erase(c.id)

func waiting():
	var d=ledger()
	var result=[]
	if d and !d.is_empty():
		for b in d.boats.values():result.append_array(b.queue.keys())
	return result

func cancel(id):
	var d=ledger()
	if d and !d.is_empty():
		for b in d.boats.values():b.queue.erase(id)

func stop(c,hold=false):
	var b=boat(c)
	if b:
		if hold:
			for id in b.queue:
				if !still_waiting(id,b.queue[id]):continue
				var u=g.by_id(id)
				if !u.order:continue
				u.index=0
				u.route=PackedVector2Array()
				u.goal=u.p
				u.order=false
				u.speed=.0
		b.queue.clear()
		b.pier=null
		b.goal=null
		b.returning=false

# Four broad berths straddle each marker. Prefer one shore-parallel lane
# per hull, including other skiffs already en route to that beach.
func lane(mark,ignore=0):
	var axis=w.profile.harbour.direction_to(w.profile.landing)
	var side=axis.orthogonal()
	var occupied=fleet.nearby_ports(ignore)
	for offset in [1.25,-1.25,3.75,-3.75,6.25,-6.25]:
		var aim=mark+side*offset
		var clear=true
		for point in occupied:
			var delta=point-aim
			if absf(delta.dot(axis))<4.8 and absf(delta.dot(side))<1.89:
				clear=false
				break
		if clear:return aim
	return mark

func berth_target(c,p):
	if !boat(c):return p
	if homeward() and (p.distance_to(w.profile.cove)<1.9 or p.distance_to(w.BASE)<1.2):
		if c.passengers.any(func(id):return id in g.mission.state.riders):return lane(w.profile.cove,c.id)
	if p.distance_to(w.profile.landing)<1.9 or p.distance_to(w.REACH)<1.2:
		return lane(w.profile.landing,c.id)
	return p

func launch_point(p):
	if ledger()==null:return p
	if p.distance_to(w.profile.cove)<3. or p.distance_to(w.profile.harbour)<2.:
		return lane(w.profile.harbour)
	return p

func shore_point(c,p):
	if !boat(c):return p
	# Forgive a click just short of the marked beach. An open water order
	# elsewhere still stops the skiff offshore with its passengers aboard.
	if w.altitude(p)<.13:
		for bank in [w.profile.landing,w.profile.cove]:
			if bank.distance_squared_to(p)<=9. and w.passable(bank):return bank
	return p

func home(p):
	if p==null:return false
	var channel=w.profile.landing-w.profile.cove
	if (p-w.profile.cove).dot(channel)>.35*channel.length_squared():return false
	return w.reachable(p,w.profile.cove) or w.reachable(p,w.BASE)

func abroad(p):
	if p==null:return false
	var channel=w.profile.landing-w.profile.cove
	if (p-w.profile.cove).dot(channel)<.65*channel.length_squared():return false
	return w.reachable(p,w.profile.landing) or w.reachable(p,w.REACH)

func supply_point(u,fallback):
	# A landed expedition can build and gather on this continent without
	# sending each hand back to the original woodpile across deep water.
	var d=ledger()
	if u.team or d==null or d.is_empty() or d.landed.is_empty() or !abroad(u.p):return fallback
	for p in [w.profile.landing,w.REACH]:
		var place=w.nearest(p,8)
		if place!=null and w.reachable(u.p,place):return place
	return fallback

func keep_passage(u,p):
	# A broad selection can span both islands. A new order within walking
	# distance replaces the ferry plan. A command across the sea does not.
	var d=ledger()
	if !d or d.is_empty():return false
	for id in d.boats:
		if id==u.transport or d.boats[id].queue.has(u.id):
			return !w.reachable(u.p,p)
	return false

func reserve(c,u):
	var b=boat(c)
	if !b or b.queue.has(u.id):return false
	var i=b.queue.size()
	var inland=(c.dock-c.p).normalized()
	var aim=c.dock+inland.rotated((i%5-2)*.49)*(1.32+.69*floori(i*.2))
	if !w.passable(aim) or !w.reachable(c.dock,aim):aim=c.dock
	if u.transport:fleet.release(u)
	g.waypoints.cancel(u)
	g.combat.unpin(u)
	if u.role=="hand":
		g.village.clear_job(u)
		u.auto_work=false
	if !g.order(u,aim,true):return false
	cancel(u.id)
	b.pier=c.dock
	b.queue[u.id]=u.goal
	return true

# The pilot's mast must sail back with someone who made the outward
# crossing. Only a crew member actually aboard at Reach goes on this list.
# It survives a save made at sea or while the crew is stepping ashore.
func homeward():
	var m=g.mission
	return m is Object and m.index==4 and m.state.has("voyagers") and m.has_method("action") and m.action()=="homeward"

func returned():
	if !ledger() or g.mission.index!=4:return 0
	return int(g.mission.state.get("opened",false))

func veteran(c,id):
	var b=boat(c)
	return b and id in ledger().landed and id not in b.crew

func reserve_mast(c,group):
	if group.size()<=fleet.available(c) or !boat(c) or !homeward() or !abroad(c.dock):return
	# A mixed group can include new inhabitants of Reach. Keep one
	# place for a survivor even if five new people were selected first.
	for i in group.size():
		if veteran(c,group[i].id) and w.reachable(group[i].p,c.dock):
			if i>=fleet.available(c):group.push_front(group.pop_at(i))
			return

func home_berth(p):
	if p==null:return false
	return p.distance_squared_to(w.profile.cove)<64. or p.distance_squared_to(w.BASE)<9.

func arrived():
	if !w.profile.has("harbour") or !g.mission or g.mission.index!=4:return
	var s=g.mission.state
	if !s.has("voyagers") or !s.has("riders") or s.riders.is_empty():return
	for i in range(s.riders.size()-1,-1,-1):
		var u=g.by_id(s.riders[i])
		if u and (u.ship or u.debark>.0):continue
		s.riders.remove_at(i)
		if u and !u.team and u.hp>0. and u.id in s.voyagers.get("landed",[]) and homeward() and home_berth(u.p) and home(u.p):
			s.opened=true
			s.riders.clear()
			return

func _cue(c,status,tip,point,recall=null):
	return {"ship":c,"status":status,"hint":tip,"point":point,"recall":recall}

func _sail(c,goal,text,tip):
	if fleet.current!=c.id:return _cue(c,text,"Select the skiff.",c.p)
	return _cue(c,text,tip,goal)

func _recall(c,goal,text,tip):
	var cue=_sail(c,goal,text,tip)
	cue.recall=goal
	return cue

func _has_mast(c):
	if c.passengers.any(func(id):return id in g.mission.state.riders):return true
	if c.dock==null or c.dock.distance_squared_to(w.profile.landing)>=144.:return false
	return c.waiting.any(func(id):return id in ledger().landed)

func _landing_mast(c):
	return c.phase=="unloading" and home_berth(c.dock) and c.group.any(func(id):return id in g.mission.state.riders)

func committed():
	if !homeward():return false
	if returned():return true
	for c in fleet.items:
		if !boat(c) or c.phase not in ["moving","boarding","unloading"]:continue
		if _landing_mast(c):return true
		if _has_mast(c) and home_berth(c.queued if c.queued!=null else c.drop):return true
	return false

func home_order():
	var beach=w.profile.landing
	var cove=w.profile.cove
	var d=ledger()
	var survivor=null
	var rescue=null
	var ready=null
	var outbound=null
	var aground=null
	# Read-only queries for the HUD. At most one idle boat receives
	# a sailing order, and only on explicit entry into this chapter beat.
	for c in fleet.items:
		if !boat(c):continue
		if c.phase=="beached":
			aground=c
			continue
		var goal=c.queued if c.queued!=null else c.drop
		if _has_mast(c):
			if home_berth(goal):return _cue(c,"Homeward","The mast is on its way home.",cove)
			return _sail(c,cove,"Carry the mast","Right-click the home cove to bring the mast back.")
		if _landing_mast(c):
			return _cue(c,"Landing","The crew is stepping ashore.",cove)
		if c.dock!=null and c.dock.distance_squared_to(beach)<144. and fleet.available(c)>0:
			if !ready or c.p.distance_squared_to(beach)<ready.p.distance_squared_to(beach):ready=c
		elif c.phase=="moving" or c.waiting.size() or c.passengers.size():
			if !outbound or c.passengers.size():outbound=c
		elif c.phase=="idle" and (!rescue or c.p.distance_squared_to(beach)<rescue.p.distance_squared_to(beach)):
			rescue=c
	if !ready and !rescue and !outbound:
		if aground:return _cue(aground,"Skiff aground","Use Undertow beneath the stranded skiff.",aground.p)
		return _cue(null,"Build a skiff","Launch a skiff in the home cove.",w.profile.harbour)
	for id in d.landed:
		var u=g.by_id(id)
		if !u or u.team or u.hp<=0 or u.ship or u.garrison or u.reserved_watch or u.home_phase:continue
		if u.p.distance_squared_to(beach)>=u.p.distance_squared_to(cove):continue
		if u in g.chosen:
			survivor=u
			break
		if !survivor or u.p.distance_squared_to(beach)<survivor.p.distance_squared_to(beach):survivor=u
	if ready and survivor:
		if survivor.debark>0.:return _cue(ready,"Landing","The crew is stepping ashore at Reach.",beach)
		if survivor in g.chosen:return _cue(ready,"Board at Reach","Right-click the sail to board.",ready.p)
		return _cue(ready,"Board at Reach","Select someone who sailed to Reach.",survivor.p)
	if outbound:
		var goal=outbound.queued if outbound.queued!=null else outbound.drop
		if home_berth(goal):return _cue(outbound,"To the cove","The skiff is sailing back to the village.",cove)
		if goal!=null and goal.distance_squared_to(beach)<144.:return _cue(outbound,"To Reach","The skiff is bound for Reach.",beach)
		return _sail(outbound,beach,"To Reach","Right-click the beach at Reach to dock.")
	if rescue:
		if survivor:return _recall(rescue,beach,"To Reach","Right-click the beach at Reach to collect a sailor.")
		if rescue.dock!=null and home_berth(rescue.dock):
			return _cue(rescue,"New crew","Select a villager and right-click the sail for a new crossing.",rescue.p)
		return _recall(rescue,cove,"To the cove","Right-click the home cove to collect a new crew.")
	return _recall(ready,cove,"New crew","Right-click the home cove to collect another sailor.")

func fetch():
	if !homeward() or returned():return null
	# Someone who prepared a crew at Reach before the pilot arrived
	# can load the mast without disembarking and reboarding. A boat
	# already under way before this chapter cannot collect the mast.
	var ids=g.mission.state.riders
	for vessel in fleet.items:
		if !boat(vessel) or vessel.phase not in ["idle","boarding"] or !abroad(vessel.dock):continue
		if vessel.dock.distance_squared_to(w.profile.landing)>=144.:continue
		for id in vessel.passengers:
			if id not in ids and veteran(vessel,id):ids.append(id)
	var cue=home_order()
	var c=cue.ship
	if c and cue.recall!=null and c.phase=="idle" and c.passengers.is_empty() and c.waiting.is_empty():
		fleet.navigate(c,cue.recall,false)
	return c

func embark(c,u):
	var b=boat(c)
	if !b:return
	if home(c.dock):
		if !b.crew.has(u.id):b.crew.append(u.id)
	elif homeward() and veteran(c,u.id) and abroad(c.dock):
		var ids=g.mission.state.riders
		if u.id not in ids:ids.append(u.id)

func land(c,u,p,escape):
	var b=boat(c)
	if homeward() and u.id in g.mission.state.riders:
		if !b or escape or !home_berth(p):g.mission.state.riders.erase(u.id)
		return -1
	if !b or !b.crew.has(u.id):return -1
	b.crew.erase(u.id)
	if escape or u.hp<=0 or u.team or !abroad(p):return -1
	# A survivor walking out of a wreck, a local trip, an airlift, and a
	# second landing by the same person cannot complete the crossing.
	var d=ledger()
	if !d.landed.has(u.id):d.landed.append(u.id)
	return d.landed.find(u.id)

func gathering_place(p,slot):
	if slot<0 or p.distance_squared_to(w.profile.landing)>9.:return p
	var centre=p+p.direction_to(w.REACH)*1.45
	return centre if w.passable(centre) else p

func still_waiting(id,aim):
	var u=g.by_id(id)
	if !u or u.hp<=0 or u.team or u.ship or u.transport or u.garrison or u.reserved_watch:return false
	if u.role=="hand" and u.auto_work:return false
	if u.get("pin",0) or !u.get("chain",{}).is_empty():return false
	# A guard may briefly chase a raider from the quay, then walk to
	# the leash point, a few centimetres from the original destination.
	if u.get("auto_chase",false):return u.anchor.distance_to(aim)<.3
	return u.goal.distance_to(aim)<.3 or (!u.order and u.p.distance_to(aim)<.3)

func return_for_more(c,destination):
	var b=boat(c)
	if !b or b.queue.is_empty():return false
	if destination==null or !abroad(c.dock):
		stop(c)
		return false
	for id in b.queue.keys():
		if !still_waiting(id,b.queue[id]):b.queue.erase(id)
	if b.queue.is_empty():return false
	b.goal=destination
	b.returning=true
	if !fleet.navigate(c,b.pier,false):
		stop(c)
		fleet.notify(c,"The channel is blocked. Choose a safe way back.",true)
		return true
	fleet.notify(c,"%d ashore. Returning for %d."%[c.group.size(),b.queue.size()])
	return true

func pick_up(c,refill=false):
	var b=boat(c)
	if !b or (!b.returning and !refill):return false
	# If the first wave is wiped out at the quay, let the remaining
	# volunteers take the empty seats and honour the chosen destination.
	var goal=c.queued if refill else b.goal
	var group=[]
	for id in b.queue:
		if still_waiting(id,b.queue[id]):group.append(g.by_id(id))
	stop(c)
	if group.is_empty() or !home(c.dock):return false
	if fleet.request(c,group,true)<=0:return false
	if goal!=null and !fleet.navigate(c,goal,false):
		fleet.notify(c,"Choose the far beach again.",true)
	return true

static func valid_id(n):
	return n is int and n>0 and n<100000000

static func chart(p):
	return p is Vector2 and p.is_finite() and Rect2i(-168,-96,310,193).has_point(Vector2i((p*2).round()))

static func valid(d):
	if !(d is Dictionary):return false
	if d.is_empty():return true
	if d.size()!=3 or !valid_id(d.get("built")):return false
	if !(d.get("landed") is Array) or d.landed.size()>65536:return false
	if !(d.get("boats") is Dictionary) or d.boats.size()>mini(6,d.built):return false
	var seen={}
	for id in d.landed:
		if !valid_id(id) or seen.has(id):return false
		seen[id]=true
	seen.clear()
	for id in d.boats:
		var b=d.boats[id]
		if !valid_id(id) or !(b is Dictionary) or b.size()!=5:return false
		if !(b.get("crew") is Array) or b.crew.size()>5:return false
		if !(b.get("queue") is Dictionary) or b.queue.size()>256:return false
		if !(b.get("returning") is bool) or !b.has("pier") or !b.has("goal"):return false
		if b.pier!=null and !chart(b.pier):return false
		if b.pier==null and (b.returning or !b.queue.is_empty()):return false
		if b.returning:
			if !chart(b.goal) or !b.crew.is_empty():return false
		elif b.goal!=null:return false
		for person in b.crew:
			if !valid_id(person) or seen.has(person):return false
			seen[person]=true
		for person in b.queue:
			if !valid_id(person) or seen.has(person) or !chart(b.queue[person]):return false
			seen[person]=true
	return true

static func valid_manifest(d,items):
	if !valid(d):return false
	if d.is_empty():return true
	var queued={}
	for b in d.boats.values():
		for id in b.queue:queued[id]=true
	var found=0
	for c in items:
		for id in c.passengers+c.waiting:
			if queued.has(id):return false
		if !d.boats.has(c.id):continue
		if c.team or c.kind!="skiff":return false
		var b=d.boats[c.id]
		for id in b.crew:
			if !c.passengers.has(id):return false
		if b.returning and (c.phase!="moving" or !c.passengers.is_empty()):return false
		found+=1
	return found==d.boats.size()
