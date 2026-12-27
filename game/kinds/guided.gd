extends "res://kinds/base.gd"

# Mission 9. Walking with one person. They go when at least two of ours are
# beside them and wait when we fall behind.
# TASKS: who "runner"|"tam", from, site, via [..], stop (part of the road at
# which they let us go on alone), raids [part,..], size, kin (how many of
# Green walk along behind).
# caravan: the guide first. In v9e the man with the lamp stands second: he is
# already up there.
const Oracle=preload("res://oracle.gd")
var line=PackedVector2Array()
var total=1.
var pair=[]
var mark

func _line():
	if line.size():return
	var a=v.locate(task().get("from","home"))
	line=PackedVector2Array()
	for key in task().get("via",[])+[task().site]:
		var part=Oracle.road(w,a,v.locate(key))
		if line.size() and part.size():part.remove_at(0)
		line.append_array(part)
		a=v.locate(key)
	total=maxf(1.,Oracle.measure(line))

func wake():_line()

func enter():
	_line()
	var tam=_first()
	s().aux.far=0
	if task().who=="tam":
		if !tam:v.guest(line[0]+Vector2(1.2,.8))
		s().aux.tam=s().caravan[0] if !s().caravan.is_empty() else 0
		return
	if !tam:tam=v.guest(v.locate("crown")+Vector2(.4,2.6))
	s().caravan.clear()
	v.guest(Oracle.along(line,2.))
	if tam:
		s().caravan.append(tam.id)
		s().aux.tam=tam.id

func _first():return g.by_id(s().caravan[0]) if !s().caravan.is_empty() else null
func guide():
	var u=_first()
	return u if u and !u.team else null
func tam():
	var u=g.by_id(aux("tam"))
	return u if u and !u.team else null
func part():return clampf(aux("far")*.01/total,0.,1.)
func let_go():return task().has("stop") and part()>=float(task().stop)
func company():return near(guide().p,8.5).size() if guide() else 0

func step():
	_line()
	if s().clock%8:return
	s().foes=v.front.surviving(s().foes)
	var u=guide()
	if !u:
		if s().clock%(2*HZ)==0:
			var rest=s().caravan.slice(1)
			s().caravan.clear()
			v.guest(Oracle.along(line,aux("far")*.01))
			s().caravan.append_array(rest)
			if task().who=="tam" and guide():s().aux.tam=guide().id
		return
	for id in s().caravan:
		var one=g.by_id(id)
		if !one:continue
		if one.hp<=2.:
			one.hp=2.
			one.stun=.5
			s().aux.rest=s().clock+3*HZ
			one.hp=one.max*.25
		Oracle.tend(one)
	var up=tam()
	if up and task().who!="tam":
		var post=w.nearest(v.locate("crown")+Vector2(.4,2.6),6)
		if post!=null and up.p.distance_to(post)>1.6:Oracle.walk(g,up,post,1.2)
	if let_go():
		if aux("told")==0:
			s().aux.told=s().clock
			v.tale.event("stop1")
			g.inform("The runner stops here. The last steps are yours.",4.)
		Oracle.halt(u)
	elif company()>=2 and s().clock>=aux("rest"):
		# Always a few steps ahead of where they are, along the real road.
		var here=aux("far")*.01
		while here<total and u.p.distance_to(Oracle.along(line,here))<2.4:here+=.2
		s().aux.far=maxi(aux("far"),roundi(minf(here,total)*100.))
		Oracle.walk(g,u,Oracle.along(line,here),.5)
	elif !u.foe:Oracle.halt(u)
	_trouble()
	if s().clock%(2*HZ)==0:_kin(u)

func _trouble():
	var plan=task().get("raids",[])
	if s().wave>=plan.size() or part()<plan[s().wave]:return
	var goal=site()
	var spot=w.nearest(goal+goal.direction_to(g.RED)*13.,9)
	if spot==null or !w.reachable(spot,goal):spot=v._approach(goal,s().wave)
	var mark=tam().p if tam() else goal
	var band=v.front.raid(spot,mark,maxi(3,roundi(int(task().get("size",5))*v.tale.raid_scale())))
	if band.is_empty():return
	s().foes.append_array(band)
	s().wave+=1
	v.tale.event("raid%d"%s().wave)
	g.mixbus.spot("horn",spot,.32,9.,860+s().wave)
	g.inform("They've seen his lamp. Get up there!",4.)

# His neighbours walk home with him.
func _kin(u):
	var most=int(task().get("kin",0))
	if most<=0:return
	var list=g.units.filter(func(o):return !o.team and o.has("front") and o.hp>0. and !o.trance and !o.foe and !o.order and o.p.distance_squared_to(u.p)<26.*26.)
	list.sort_custom(func(a,b):return a.p.distance_squared_to(u.p)<b.p.distance_squared_to(u.p))
	var back=aux("far")*.01-3.4
	for j in mini(most,list.size()):
		var p=w.nearest(Oracle.along(line,maxf(0.,back-.9*(j>>1)))+Vector2.from_angle(list[j].id*2.4)*.7,4)
		if p!=null:Oracle.walk(g,list[j],p,1.6)

func done():
	if s().clock%8:return false
	if task().who=="tam":
		var u=guide()
		return u!=null and u.p.distance_squared_to(site())<20. and near(site(),8.).size()>=2
	if !let_go() or s().wave<task().get("raids",[]).size():return false
	# They came for him. Not while any of them is still about.
	if foes(site(),8.)>0 or (!s().foes.is_empty() and s().clock-aux("told")<60*HZ):return false
	return near(tam().p if tam() else site(),3.4).size()>=int(task().n)

func leave():
	var up=tam()
	s().caravan.clear()
	if up:
		up.hp=up.max
		s().caravan.append(up.id)

func target():
	if let_go():return tam().p if tam() else site()
	var u=guide()
	if !u:return Oracle.along(line,aux("far")*.01) if line.size() else site()
	return u.p if company()<2 else Oracle.along(line,aux("far")*.01+1.2)
func hint():
	if let_go():
		if !s().foes.is_empty():return "Drive them away from the stone. He's right there."
		return "Go up to him. The lamp is under the stone."
	if company()<2:return "Bring two of ours to %s."%("your brother" if task().who=="tam" else "the runner in green")
	return ""
func progress():
	if let_go():return "Go up to him"
	if company()<2:return "Needs 2 beside him"
	return "%d%% of the way"%int(100.*part())
func ratio():return part()*.9
func banner():return "They've seen his lamp" if !s().foes.is_empty() else ""
func render(dt):
	if pair.is_empty():
		pair=Oracle.make_lamp(g)
		nodes.append_array(pair)
	Oracle.hold_lamp(g,pair,tam())
	mark=Oracle.sign(self,mark,dt,tam())
