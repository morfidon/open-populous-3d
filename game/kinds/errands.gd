extends "res://kinds/base.gd"

# Several things to do, in any order. TASKS row: of [sub beats]. Every sub
# beat has its own TASKS row and kind:
#   camps   the white camp joins (as in build 44)
#   cure    ours near the sick: a Priest or Purify at once is fine, else a
#           campfire within 5 kept for `keep` seconds
#   any     a kinds/<kind>.gd with static func errand_step(v,row,id)->bool
# Rows can also be given inline: rows {id:{kind,site,...}}.
# state.sub holds the finished ones. cold[]: seconds after which a fire dies
# (one entry per sub beat), reported with event "cold" and memory cold4.
func names():return task().get("of",[])
func open():return names().filter(func(id):return id not in s().sub)
func row(id):return task().get("rows",{}).get(id,v.ScriptBook.TASKS.get(id,{}))
func spot(id):return v.locate(row(id).site)

func fire(id,what):v.tale._fire(id+":"+what)

func step():
	if s().clock%8:return
	var left=open()
	for id in left:
		if near(spot(id),6.).size()>0 and !s().aux.has("met_"+id):
			s().aux["met_"+id]=s().clock
			fire(id,"arrive")
		if _finished(id):
			s().sub.append(id)
			fire(id,"done")
			g.fx.ritual(spot(id),4,2.2)
			v.trace(["errand",id,open().size()])
	var cold=task().get("cold",[])
	for i in cold.size():
		var id=names()[i]
		if id in s().sub or s().aux.has("met_"+id) or s().aux.has("out_"+id):continue
		if s().clock-s().phase_at>cold[i]*HZ:
			s().aux["out_"+id]=s().clock
			if !s().memory.has("cold4") or s().memory.cold4==-1:
				s().memory.cold4=i
				v.tale.event("cold")

func _finished(id):
	var r=row(id)
	match r.kind:
		"camps":return int(r.site.right(1)) in s().named
		"cure":
			if !s().aux.has("met_"+id):return false
			var p=spot(id)
			var help=1 if v.fire_near(p,5.)!=null else 0
			for u in near(p,5.):
				if u.role=="mender":help=6
			s().aux["heal_"+id]=aux("heal_"+id)+help
			if s().aux["heal_"+id]>=int(r.get("keep",50))*5:
				fire(id,"cured")
				return true
			return false
	var path="res://kinds/"+r.kind+".gd"
	return ResourceLoader.exists(path) and load(path).errand_step(v,r,id)

func power(id,p):
	if id!="purify":return
	for sub0 in open():
		if row(sub0).kind=="cure" and spot(sub0).distance_to(p)<5.5:s().aux["heal_"+sub0]=100000

func done():return s().clock%8==0 and open().is_empty()
func current():
	var best=null
	var d=INF
	for id in open():
		var gap=spot(id).distance_squared_to(g.centre)
		if gap<d:
			d=gap
			best=id
	return best
func target():
	var id=current()
	return spot(id) if id!=null else spot(names().back())
func hint():
	var id=current()
	return v.ScriptBook.POINTER.get(id,"") if id!=null else ""
func progress():return "%d / %d found"%[s().sub.size(),names().size()]
func ratio():return float(s().sub.size())/maxf(1.,names().size())
