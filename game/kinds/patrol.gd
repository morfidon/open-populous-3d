extends "res://kinds/base.gd"

# At least n of ours walk between two places until morning. Reads the real
# Alt + right-click patrols, whoever set them up and in whatever order.
func ends():
	return task().get("between",["home",task().site]).map(func(k):return v.locate(k))

func walking():
	var both=ends()
	var list=[]
	for id in g.waypoints.owners:
		var u=g.by_id(id)
		if !u or u.team or u.hp<=.0 or u.role in ["hand","echo"]:continue
		var plan=u.chain
		if plan.is_empty() or !plan.get("loop",false) or plan.has("fire"):continue
		var hit=[false,false]
		for p in [plan.origin]+plan.marks:
			for i in 2:
				if p.distance_squared_to(both[i])<81.:hit[i]=true
		if hit[0] and hit[1]:list.append(u)
	return list

# Whoever simply walks to the far end takes the walk from there, back and forth.
func _set_off():
	if walking().size()>=int(task().n):
		s().aux.erase("wait")
		return
	var here=g.units.filter(func(u):return fit(u,1) and u.index>=u.route.size() and !u.foe and u.chain.is_empty())
	if here.size()<int(task().n):
		s().aux.erase("wait")
		return
	if !s().aux.has("wait"):s().aux.wait=s().clock
	if s().clock-s().aux.wait<3*HZ:return
	s().aux.erase("wait")
	var kept=g.chosen.duplicate()
	_go(here.slice(0,int(task().n)),0)
	g.chosen=kept

func _go(pair,to):
	g.chosen=pair
	g.waypoints.command(ends()[to],true)

func step():
	if s().clock%8:return
	_set_off()
	var far=ends()[1]
	for u in walking():
		var key="far%d"%u.id
		if u.p.distance_squared_to(far)<30. and !s().aux.has(key) and s().aux.size()<40:
			s().aux[key]=s().clock
			if arrived()==1:g.fx.ritual(far,4,1.6)

func arrived():
	var n=0
	for u in walking():n+=int(s().aux.has("far%d"%u.id))
	return n

func fit(u,end=0):
	return u.hp>.0 and !u.team and !u.hero and !u.get("mustered",false) and u.role not in ["hand","echo"] and v.eligible(u) and u.p.distance_squared_to(ends()[end])<81.

func button():
	return {} if walking().size()>=int(task().n) else {"id":"patrol","label":"Walk the ridge","on":false}

# The mouse way: the selected people by the hearth take the walk, or the two
# who are nearest when nobody fitting is selected.
func press():
	for end in 2:
		var pair=g.chosen.filter(fit.bind(end))
		if pair.size()<int(task().n):
			var list=g.units.filter(fit.bind(end))
			var at=ends()[end]
			list.sort_custom(func(a,b):return a.p.distance_squared_to(at)<b.p.distance_squared_to(at))
			pair=list.slice(0,int(task().n))
		if pair.size()>=int(task().n):
			_go(pair,1-end)
			return
	g.inform("Bring two fighters to the hearth or to the far end first.",3.)

func done():return s().clock%8==0 and arrived()>=int(task().n)
func leave():
	for key in s().aux.keys():
		if key.begins_with("far"):s().aux.erase(key)

func progress():
	var n=walking().size()
	return "%d / %d walking"%[mini(n,task().n),task().n] if n<int(task().n) else "To "+str(task().site).capitalize()
func hint():return "They're on their way. Let them walk." if walking().size()>=int(task().n) else ""
func working():return walking().size()>=int(task().n)
func ratio():return .5*minf(1.,walking().size()/float(task().n))+.5*minf(1.,arrived()/float(task().n))
