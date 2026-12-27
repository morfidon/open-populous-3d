extends "res://kinds/trail.gd"

# Mission 4. A boy led the soldiers away from his sister. We walk his way
# through the wood: a mitten, a burnt torch, prints, and what came after him.
# At the end he sits by a red ember with four wolves round it. Fighters, a
# campfire or Skyfire drive them off. TASKS: via, chart points off the road.
const Tale=preload("res://mission_4.gd")
const PATIENCE=75*HZ
var ways={}

func enter():
	Tale.embolden(v,true)
	while s().caravan.size()>Tale.JORY:s().caravan.pop_back()
	while s().caravan.size()<Tale.JORY:
		if !v.guest(Tale.seat(v,v.locate("camp2"),s().caravan.size()),s().caravan.size()>=4,Tale.form(s().caravan.size())):break
	var at=_ember()
	s().aux.wolves=0
	v.guest(at,true)
	points()
	# Whoever stayed with the girl keeps a fire for her.
	var pim=Tale.who(v,Tale.PIM)
	if pim:
		# The camp fire she stood at simply goes on burning.
		var z=Tale.lit_near(v,pim.p,8.)
		var spot=z.p if z else w.nearest(pim.p+Vector2(1.1,.9),4)
		if spot!=null:s().marks.append({"id":"fire0","p":spot,"at":z.lit if z else s().clock,"done":0})
	wake()

func wake():
	Tale.embolden(v,true,false)
	Tale.burn(v)
	_respect()

func leave():
	s().aux.clear()

# Out in the dark below Crown, on the side his prints come from. Close to the
# shrine its two great fires would hide him, and nobody freezes beside those.
func _ember():
	var via=task().get("via",[])
	var side=w.CROWN.angle_to_point(Vector2(via[-1][0],via[-1][1])) if !via.is_empty() else .9
	for room in [1.1,.5]:
		for r in [6.2,5.6,6.8]:
			for k in 9:
				var q=w.CROWN+Vector2.from_angle(side+ceilf(k*.5)*(.26 if k%2 else -.26))*r
				if w.passable(q) and w.reachable(w.CROWN,q) and w.altitude(q)>.25 and Tale.bare(w,q,room):return q
	return Tale.seat(v,w.CROWN,0,3.)

func jory():return Tale.who(v,Tale.JORY)
func site():
	var u=jory()
	return u.p if u else v.destination()

func points():
	if s().marks.any(func(m):return m.id=="end"):return clues()
	var n=0
	for p in task().get("via",[]):
		n+=1
		var q=w.nearest(Vector2(p[0],p[1]),8)
		s().marks.append({"id":"clue%d"%n,"p":q if q!=null else site(),"at":0,"done":0})
	s().marks.append({"id":"end","p":site(),"at":0,"done":0})
	return clues()

func clues():return s().marks.filter(func(m):return !m.id.begins_with("fire"))
func following():
	for m in clues():
		if m.done==0:return m
	return null

func _respect():Tale.wary(v,[Vector3(site().x,site().y,1.3)])
func arrived():
	var m=following()
	return m!=null and m.id=="end"

func step():
	super.step()
	if aux("sent")>0:
		var pim=Tale.who(v,Tale.PIM)
		if pim:pim.veil=true
	if s().clock%8:return
	Tale.tend(v)
	Tale.tidy(v)
	s().foes=v.front.surviving(s().foes)
	_respect()
	var boy=jory()
	if boy:boy.stun=maxf(boy.stun,.3)
	_pack()
	if s().count>=1 and !s().aux.has("hunt"):
		# The soldiers he was leading away are still looking for him.
		s().aux.hunt=s().clock
		var to=clues()[1].p
		var from=w.nearest(to+Vector2(-1.5,9.),8)
		if from!=null:
			s().foes.append_array(v.front.raid(from,to,maxi(3,roundi(6*v.tale.raid_scale()))))
			g.mixbus.spot("horn",from,.3,9.,848)
	_go_back()
	_thaw()
	for k in Tale.JORY-1:
		var u=Tale.who(v,k)
		if u and !u.foe and u.stun<=0.:_up(u,k)

# With the boy almost in reach, some of them turn round and go for the girl.
# Both can be saved, in either order. She hides and nobody finds her, but we
# can't leave with soldiers at her fire. After a while they give up.
const TIRED=100*HZ
func reds():
	var list=[]
	for i in 6:
		var u=g.by_id(aux("red%d"%i))
		if u and u.team==1 and u.hp>0. and !u.trance and u.id in s().foes:list.append(u)
	return list

func _go_back():
	var pim=Tale.who(v,Tale.PIM)
	if !pim:
		s().aux.back=maxi(1,aux("back"))
		s().aux.sent=0
		return
	if aux("back")==0:
		if s().count<3:return
		s().aux.back=s().clock
		var aim=w.nearest(pim.p+pim.p.direction_to(v.locate("east"))*4.6,5)
		if aim==null:aim=pim.p
		var from=v._approach(pim.p,s().count+2)
		var ids=v.front.raid(from,aim,maxi(3,roundi(6*v.tale.raid_scale())))
		for i in mini(6,ids.size()):s().aux["red%d"%i]=ids[i]
		s().foes.append_array(ids)
		s().aux.sent=1
		g.mixbus.spot("horn",pim.p,.42,9.,849)
		g.inform("Red shields on the ridge. They've gone back for the girl.",5.)
		v.tale.event("back")
		return
	if aux("sent")>0 and reds().is_empty():
		s().aux.sent=0
		g.fx.ritual(pim.p,4,2.)
		v.trace(["the girl is safe"])
	elif aux("sent")>0 and s().clock-aux("back")>TIRED:
		for u in reds():
			var job=v.front._row().get("orders",{}).get(u.id)
			if job:job.post=g.RED
			s().foes.erase(u.id)

func girl_safe():return aux("back")>0 and aux("sent")==0

func _up(u,k):
	# They wait on the near side until the wolves are gone.
	var top=Tale.seat(v,v.locate("west") if !clear() else w.CROWN,k,3.4)
	if u.p.distance_to(top)>2. and (u.index>=u.route.size() or u.goal.distance_to(top)>1.5):g.order(u,top)

func _pack():
	var home=site()
	# He sits only a few steps from the camp we start at, but the story finds
	# him at the end of his tracks. Until then the pack only watches him: with
	# the old rule it fought our people in the first seconds, or lost patience
	# and left, long before anybody had followed the trail.
	if !s().aux.has("near"):
		for a in Tale.wolves(v):
			if a.hp>=a.max:a.look=16
	if aux("wolves")<4:
		var k=aux("wolves")
		if Tale.wolf_at(v,home+Vector2.from_angle(.5+k*TAU/4.)*4.1,k):s().aux.wolves=k+1
		elif s().clock-s().phase_at>30*HZ:s().aux.wolves=k+1
		return
	if arrived() and !s().aux.has("near") and near(home,11.).any(func(u):return u.id not in s().caravan):
		s().aux.near=s().clock
		v.tale.event("near")
		Tale.howl(v,home)
	if clear():return
	if s().aux.has("near"):
		var warm=false
		for z in g.council.circles.values():
			if z.lit>=0 and z.p.distance_to(home)<8. and z.p not in g.council.kept:warm=true
		if warm or s().clock-s().aux.near>PATIENCE:Tale.scatter(v)
	if Tale.wolves(v).is_empty():
		s().aux.clear=s().clock
		g.fx.ritual(home,4,1.8)
		v.trace(["wolves gone"])

func clear():return s().aux.has("clear")
# His ember is nearly out and he can't feel his feet. A real fire, and a
# while beside it. Whoever drove the wolves off with one has done it already.
const THAW=12*HZ
func warm():return aux("warm")>=THAW
func _thaw():
	if !s().aux.has("near") or warm():return
	var z=null
	for c in g.council.circles.values():
		if c.lit>=0 and c.p.distance_to(site())<6.:z=c
	if z:
		s().aux.warm=aux("warm")+8
		if warm():g.fx.ritual(site(),3,1.3)

func power(id,p):
	if id in ["skyfire","firestorm"] and p.distance_to(site())<7.:Tale.scatter(v)

func done():
	if s().clock%8 or !arrived() or !clear() or !girl_safe() or !warm():return false
	if near(site(),7.).size()<mini(int(task().n),2):return false
	return !v.tale.talking() or s().clock-s().aux.clear>20*HZ

func target():
	if arrived():return Tale.who(v,Tale.PIM).p if clear() and !girl_safe() and Tale.who(v,Tale.PIM) else site()
	var m=following()
	if m==null:return site()
	var wide=2.5+minf(4.,.1*(s().clock-m.at)/HZ)
	return m.p+Vector2.from_angle(float(s().count)*2.4+v.index)*(6.5-wide)
func progress():
	if arrived():return "Wolves round the boy" if !clear() else ("Now the girl" if !girl_safe() else ("He's freezing" if !warm() else "He's safe"))
	return "%d / %d found"%[s().count,clues().size()-1]
func working():return aux("warm")>0 and !warm()
func ratio():return float(s().count)/maxf(1.,clues().size())
func hint():
	if arrived() and !clear():return "Attack the wolves or strike them with Skyfire."
	if clear() and girl_safe() and !warm():return "He can't feel his feet. Bring two people to him. They make him a fire."
	if clear() and girl_safe():return "Keep two people beside the boy."
	if clear() and !girl_safe():return "He's all right. Now go back and clear the soldiers from her fire."
	return ""
func banner():
	if s().aux.has("near") and !clear():return "Wolves"
	return "Soldiers at the girl's fire" if aux("sent")>0 else ""
func calls():
	var list=[{"p":site(),"h":1.15}] if arrived() and !(clear() and warm()) else []
	if aux("sent")>0 and Tale.who(v,Tale.PIM):list.append({"p":Tale.who(v,Tale.PIM).p,"h":1.15})
	return list

# --- pictures -----------------------------------------------------------------------
# What he dropped stays where it lies. The ember is drawn by white_camps.gd.
func render(_dt):
	var camps=v.Camps.of(v)
	var last=w.nearest(v.locate("camp2"),8)
	var row=clues()
	for i in row.size():
		var m=row[i]
		if m.done>0 or m.id=="end" and s().count>=i:
			camps.lay(m.id,func():
				var list=[]
				if m.id=="clue1":list.append(Tale.mitten(v,m.p))
				if m.id=="clue2":list.append(Tale.torch(v,m.p))
				var line=w.path(last,m.p)
				list.append(Tale.prints(v,line,"foot"))
				# What walked over his prints.
				if m.id in ["clue3","end"]:list.append(Tale.prints(v,line,"paw",.17,.27))
				return list)
		last=m.p
