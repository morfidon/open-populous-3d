extends RefCounted

# The war parties of the Long Tide. A party is called together near home,
# marches as one, regroups outside bow range, strikes a place that is known in
# public (a gate, a roof, the hearth) and goes home when it is beaten or its
# time is up. Everything a load needs is in opponent.s.war: plain values only.
const LEAD=48.      # the crossing is prepared so long before a march
const SIEGE=680.    # from here every other party goes for the hearth
const LATE=1080.    # but only from here if the other side still fights for the gates
const ALWAYS=1140.   # and from here all of them do
const MASS=34.      # the army stays together from so long before a march
const TALK=5        # orders given in one thought, so that no tick carries them all
var g
var w
var o

func _init(game,owner_ref):
	g=game
	w=g.world
	o=owner_ref

static func fresh():
	return {"phase":"rest","kind":"","ids":[],"todo":[],"size":0,"gate":-1,"site":0,"p":Vector2.ZERO,"gather":Vector2.ZERO,"form":Vector2.ZERO,
		"since":.0,"until":.0,"begun":.0,"think":.0,"asked":.0,"parties":0,"won":0,"driven_off":0,"pressed":0}

func holds(u)->bool:
	return u.id in o.s.war.ids

func away()->bool:
	return o.s.war.phase in ["march","assault"]

# --- where to ------------------------------------------------------------

func _blues(p,r)->int:
	var n=0
	for b in o.observed:
		if b.role not in ["hand","echo"] and o.sight_point(b).distance_squared_to(p)<r*r:n+=1
	return n

# The gate of theirs that is worth most and guarded least.
func _gate(from,span=INF)->int:
	var best=-1
	var value=INF
	for i in 3:
		var gate=g.gates[i]
		if gate.own!=1 or from.distance_to(gate.p)>span:continue
		if !o.s.land[i] and !(o.s.crossing and w.reachable(g.RED,gate.p)):continue
		var cost=o.s.intelligence[i]*1.6+from.distance_to(gate.p)*.05-(3. if i==g.tide.mark else .0)
		if cost<value:
			value=cost
			best=i
	return best

# The roof that stands farthest from their hearth and their people.
func _roof(from,span=INF):
	var best=null
	var value=INF
	for s in o.v.sites:
		if s.team or s.state=="ruin" or s.kind in ["hearth","lookout"] or s.p.distance_to(from)>span:continue
		var cost=s.p.distance_to(from)+2.*_blues(s.p,6.)-(2. if s.kind=="hall" else .0)
		if cost<value or (cost==value and s.id<best.id):
			value=cost
			best=s
	return best

func _hearth():
	for s in o.v.sites:
		if !s.team and s.kind=="hearth":return s
	return null

func _aim(site,kind)->Dictionary:
	return {"kind":kind,"gate":-1,"site":site.id,"p":site.p} if site else {}

func plan()->Dictionary:
	var n=o.s.war.parties
	var gate=_gate(g.RED)
	# A gate that is held by more people than can be brought is left alone. While
	# they all stand there, their roofs are open.
	if gate>=0 and o.s.crossing and g.elapsed>240. and o.s.intelligence[gate]>_fit().size():gate=-1
	# Whoever holds no gate at all is pressed at home from then on.
	var held=g.gates.any(func(x):return x.own==1)
	var fights=held or g.elapsed<o.s.war.get("contested",-INF)+300.
	var heavy=g.elapsed>=ALWAYS+(240. if fights else .0) or (g.elapsed>=(LATE if fights else SIEGE) and (n%2==1 or !fights))
	if gate>=0 and !heavy and n%3!=2 or gate>=0 and !o.s.crossing:
		return {"kind":"gate","gate":gate,"site":0,"p":g.gates[gate].p}
	if !o.s.crossing:return {}
	if heavy:return _aim(_hearth(),"siege")
	var roof=_roof(g.RED)
	return _aim(roof if roof else _hearth(),"raid")

func strength()->int:
	return clampi(4+floori((g.elapsed-190.)/108.),4,13)

func _fit()->Array:
	var late=g.elapsed>o.s.next_raid+20.
	return o.troops.filter(func(u):return !u.hero and u.role in ["guardian","slinger","mender"] and u.hp>u.max*(.34 if late else .5) and !u.reserved_watch and u.raid_role not in ["coastal","sailing"])

# Shortly before a march, and until it has set out, nobody is spent on small
# errands. An army that is used up in twos and threes never marches.
func massing()->bool:
	return !g.mission and o.s.war.phase=="rest" and !o.s.alert and g.elapsed>=o.s.next_raid-MASS and !plan().is_empty()

# --- calling a party together --------------------------------------------

func _along(road,far,back=false)->Vector2:
	var line=road.duplicate()
	if back:line.reverse()
	var at=line[0]
	for q in line:
		var span=at.distance_to(q)
		if span>=far:return at.move_toward(q,far)
		far-=span
		at=q
	return at

func call_up(pool):
	var war=o.s.war
	if g.gates.any(func(x):return x.own==1):war.contested=g.elapsed
	if war.phase!="rest" or o.s.alert or g.elapsed<o.s.next_raid-12. or g.elapsed<war.asked:return
	war.asked=g.elapsed+6.
	var aim=plan()
	if aim.is_empty():return
	var late=g.elapsed-o.s.next_raid
	var men=_fit().filter(func(u):return u in pool and u.cast<=.0 and u.delay<=.0 and !u.foe and w.reachable(u.p,g.RED))
	# The hearth and the marked gate are never left empty.
	var keep=2+int(g.elapsed>420.)+int(g.elapsed>840.)+(2 if g.tide.until<70. and g.tide.mark!=3 else 0)
	# A small army cannot hold everything. It leaves two at home and goes.
	if men.size()<12:keep=2
	var want=strength()+int(aim.gate>=0)*mini(4,o.s.intelligence[maxi(0,aim.gate)])
	if g.elapsed>600.:want=clampi(floori(men.size()*.55),want,18)
	var have=mini(want,men.size()-keep)
	# Half a minute for the full number, another one for half of it.
	if have<3 or have<want*(.7 if late<30. else (.5 if late<60. else .0)):
		o.trace("Party waits, %d of %d ready"%[have,want])
		return
	var road=w.path(g.RED,aim.p)
	if road.size()<2:return
	var long0=.0
	for i in range(1,road.size()):long0+=road[i-1].distance_to(road[i])
	war.gather=_along(road,minf(9.5,long0*.35))
	war.form=_along(road,14.5,true) if long0>34. else war.gather
	men.sort_custom(func(a,b):return o.nearer(a,b,war.gather))
	# A front line, bows behind it, a priest for every six.
	var room={"mender":int(have>=4)+int(have>=9)+int(have>=15),"slinger":ceili(have*.5),"guardian":have}
	var crew=[]
	for k in 2:
		for u in men:
			if crew.size()>=have:break
			if u in crew or (k==0 and room[u.role]<=0) or (k and u.role=="mender"):continue
			room[u.role]-=1
			crew.append(u)
	# From the fourth party on the Navigator goes along with every other one,
	# and with everyone that is out for the hearth. With a full purse always.
	var hero=o.hero
	if hero and hero in pool and (war.parties>=3 and (war.parties%2==1 or aim.kind=="siege") or g.elapsed>540. and o.s.light>=125.) and hero.hp>hero.max*.7 and o.ready(hero):crew.append(hero)
	war.ids=crew.map(func(u):return u.id)
	for u in crew:
		pool.erase(u)
		g.combat.unpin(u)
		u.raid=false
		u.raid_role="muster"
		u.destination=war.gather
	war.kind=aim.kind
	war.gate=aim.gate
	war.site=aim.site
	war.p=aim.p
	war.size=crew.size()
	war.parties+=1
	_phase("gather",20.)
	o.trace("Party %d gathers, %d for %s at %s"%[war.parties,war.size,war.kind,war.p.round()])

func _phase(name,span):
	var war=o.s.war
	war.phase=name
	war.since=g.elapsed
	war.until=g.elapsed+span
	war.todo=war.ids.duplicate()
	war.think=g.elapsed

# --- on the way ------------------------------------------------------------

func _crew()->Array:
	var war=o.s.war
	var out=[]
	for id in war.ids:
		var u=g.by_id(id)
		if u and u.hp>.0 and u.team==1 and !u.ship and !u.transport and !u.garrison and !u.reserved_watch:out.append(u)
	if out.size()!=war.ids.size():
		war.ids=out.map(func(u):return u.id)
		war.todo=war.todo.filter(func(id):return id in war.ids)
	return out

func _place(u,p,i,heading)->Vector2:
	var q
	if u.hero:q=p-heading*7.5
	elif u.role=="guardian":q=p+Vector2.from_angle(2.4*i+.6)*(.72*sqrt(i+.6))
	else:q=p-heading*(2.7+.5*(i%3))+heading.orthogonal()*(.8*(((i+1)>>1)*(-1 if i%2 else 1)))
	if !w.passable(q):
		var near=w.nearest(q,4)
		q=near if near!=null else p
	return q

func _busy(u)->bool:
	return u.delay>.0 or u.cast>.0 or u.foe!=0 or u.pin!=0 or u.auto_chase or g.covenant and g.covenant.active(u.id)

# Gives the outstanding orders of this phase, a few at a time.
func _tell(crew,p,from,role,forced=false):
	var war=o.s.war
	var heading=from.direction_to(p)
	var n=0
	for i in crew.size():
		var u=crew[i]
		if u.id not in war.todo or !o.ready(u):continue
		if !forced and _busy(u):
			war.todo.erase(u.id)
			continue
		if n>=TALK:break
		n+=1
		war.todo.erase(u.id)
		if forced:g.combat.unpin(u)
		if !g.order(u,_place(u,p,i,heading),forced) and !g.order(u,p,forced):
			# Cut off. Leave the party instead of standing in it.
			war.ids.erase(u.id)
			u.raid=false
			u.raid_role=""
			continue
		u.raid_role=role
		u.raid=role=="attack"
		u.destination=p
		u.anchor=u.goal
		o.s.issued+=1

func _near(crew,p,r)->int:
	var n=0
	for u in crew:
		if u.p.distance_squared_to(p)<r*r or (u.hero and u.p.distance_squared_to(p)<144.):n+=1
	return n

# Somebody who was thrown aside, or whose road broke, is sent on again.
func _again(crew,p,r):
	var war=o.s.war
	for u in crew:
		if u.id in war.todo or _busy(u) or u.index<u.route.size():continue
		if u.p.distance_squared_to(p)>pow(r+(8. if u.hero else .0),2.):war.todo.append(u.id)

func drive():
	var war=o.s.war
	war.think=g.elapsed+1.6
	if war.phase=="rest":return
	var crew=_crew()
	if crew.is_empty():
		o.trace("Party lost")
		war.driven_off+=1
		_rest(crew)
		return
	match war.phase:
		"gather":_gather(crew)
		"march":_march(crew)
		"assault":_assault(crew)
		"back":_back(crew)
	if !war.todo.is_empty():war.think=g.elapsed+.3

func _gather(crew):
	var war=o.s.war
	if o.s.alert:
		_rest(crew)
		o.s.next_raid=g.elapsed+20.
		return
	_tell(crew,war.gather,g.RED,"muster",true)
	_again(crew,war.gather,4.8)
	if _near(crew,war.gather,4.8)<ceili(crew.size()*.7) and g.elapsed<war.until:return
	_phase("march",80.)
	war.begun=g.elapsed
	o.s.raids+=1
	# With a full purse the next one need not wait so long.
	o.s.next_raid=g.elapsed+(128. if g.elapsed<600. else (112. if o.s.light<120. else 88.))+float((g.map_seed+5*o.s.raids)%23)
	o.s.beachhead=null
	o.trace("March on %s with %d"%[war.kind,crew.size()])
	o.alarm(war.gate)
	# A second front by air or sea with every third party.
	if war.parties%3==0 and g.elapsed>380. or war.parties>6 and war.parties%2:
		o.s.pincer=true
		o.s.flank_until=g.elapsed+110.
		o.s.next_sail=minf(o.s.next_sail,g.elapsed+2.)

func _march(crew):
	var war=o.s.war
	_tell(crew,war.form,war.gather,"attack")
	_again(crew,war.form,5.)
	var fights=crew.filter(func(u):return u.foe!=0).size()
	if _near(crew,war.form,5.5)>=ceili(crew.size()*.75) or fights*2>=crew.size() or g.elapsed>=war.until:
		_phase("assault",{"raid":50.,"gate":75.,"siege":120.}[war.kind])

func _target():
	var war=o.s.war
	var s=o.v.registry.get(war.site) if war.site else null
	return s if s and s.state!="ruin" and o.v.health(s)>.0 else null

func _assault(crew):
	var war=o.s.war
	var from=war.form if war.form.distance_squared_to(war.p)>4. else g.RED
	var middle=Vector2.ZERO
	var fit=0
	for u in crew:
		middle+=u.p
		fit+=int(u.hp>u.max*.34)
		if !u.get("was_near",false) and u.p.distance_squared_to(war.p)<81.:
			u.was_near=true
			if war.gate<0:o.s.assaults+=1
	middle/=crew.size()
	var foes=_blues(middle,10.)
	# Beaten: hardly half still stand and the others are more, or it walked
	# into twice its number.
	if (fit<=war.size*.55 and foes>fit) or foes>fit*2+1:
		o.trace("Party beaten, %d left against %d"%[fit,foes])
		war.driven_off+=1
		_phase("back",50.)
		return
	if war.gate>=0:
		_tell(crew,war.p,from,"attack")
		_again(crew,war.p,3.2)
		if g.gates[war.gate].own==-1 and foes==0:
			o.trace("Gate taken: "+g.gates[war.gate].name)
			war.won+=1
			if !_press(crew):_rest(crew,war.p)
			return
	else:
		var site=_target()
		if site==null:
			war.won+=1
			if !_press(crew):_phase("back",50.)
			return
		_tell(crew,site.p+site.p.direction_to(from)*(site.r+1.2),from,"attack")
		for u in crew:
			if u.id in war.todo or !o.ready(u) or u.delay>.0 or u.cast>.0:continue
			if u.role in ["guardian","slinger"]:
				var close=_blues(u.p,4.4)
				# People first, walls when nobody disputes them.
				if u.pin and u.pin_type=="site" and close and u.role=="guardian":g.combat.unpin(u)
				elif !u.pin and !u.foe and !close and u.p.distance_squared_to(site.p)<100.:g.combat.lock(u,"site",site.id)
				# Whoever chased somebody off, or was held up, comes on again.
				elif !_busy(u) and u.index>=u.route.size():war.todo.append(u.id)
			elif !_busy(u) and u.index>=u.route.size() and u.p.distance_squared_to(site.p)>(144. if u.hero else 42.):war.todo.append(u.id)
	if o.hero and o.hero.id in war.ids and o.hero.hp<o.hero.max*.42:
		war.ids.erase(o.hero.id)
		o.hero.raid_role=""
		g.combat.unpin(o.hero)
		g.order(o.hero,g.RED+g.RED.direction_to(o.hero.p)*3.,true)
	if g.elapsed<war.until:return
	# Time is up. A party that is winning gets one more minute.
	if war.kind=="siege" and fit>foes and g.elapsed<war.begun+190.:
		war.until=g.elapsed+20.
		return
	_phase("back",50.)

# The next place within reach, while the party is still strong.
func _press(crew)->bool:
	var war=o.s.war
	if crew.size()<maxi(3,ceili(war.size*.6)) or g.elapsed>war.begun+150. or g.elapsed<600. or war.pressed>=2+int(g.elapsed>ALWAYS):return false
	var next={}
	var roof=_roof(war.p,17.)
	if war.kind=="siege" or g.elapsed>ALWAYS:next=_aim(_hearth(),"siege")
	elif roof and war.gate<0:next=_aim(roof,"raid")
	else:
		var gate=_gate(war.p,30.)
		if gate>=0 and gate!=war.gate:next={"kind":"gate","gate":gate,"site":0,"p":g.gates[gate].p}
	if next.is_empty() or next.p==war.p or !w.reachable(crew[0].p,next.p):return false
	war.form=war.p
	war.pressed+=1
	for key in next:war[key]=next[key]
	o.trace("Party presses on to %s at %s"%[war.kind,war.p.round()])
	_phase("assault",70.)
	return true

func _back(crew):
	var war=o.s.war
	var home=g.RED+g.RED.direction_to(war.p)*5.
	_tell(crew,home,war.p,"home",true)
	_again(crew,home,8.)
	if _near(crew,home,11.)>=crew.size() or g.elapsed>=war.until:_rest(crew)

func _rest(crew,post=null):
	var war=o.s.war
	for u in crew:
		u.raid=false
		u.raid_role="" if post==null else "outpost"
		if post!=null:u.destination=post
		u.erase("was_near")
	war.phase="rest"
	war.ids=[]
	war.todo=[]
	war.pressed=0
	war.asked=g.elapsed+4.
