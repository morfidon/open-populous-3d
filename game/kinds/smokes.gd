extends "res://kinds/errands.gd"

# Mission 4. Three families, three fires, any order. Every camp fire burns on
# its own clock (cold[], in the order of `of`). When one goes out before we
# come, that family starts walking and leaves bare footprints; only the child
# on the ridge stays, because she was told to. Soldiers search the huts near
# the carpenter, two frightened guards stand on the net maker's road, and a
# patrol follows our own tracks from fire to fire.
const Tale=preload("res://mission_4.gd")
const WALK=13.
const PACE=.9
const SEARCH=16*HZ
var trails={}

func camp(i):return names()[i]
func where(i):return v.locate("camp%d"%i)

func enter():
	s().caravan.clear()
	s().small.clear()
	s().sub.clear()
	for i in 3:
		var p=where(i)
		var pit=Tale.hearth(v,i)
		var f=pit.p if pit else _clearing(p)
		s().marks.append({"id":"fire%d"%i,"p":f,"at":s().clock,"done":0})
	for i in 6:
		var row=Tale.FOLK[i]
		var fire=_fire(int(row[0].right(1))).p
		# She doesn't sit by the fire. She stands under the shirt and looks out.
		v.guest(Tale.seat(v,Tale.pole(v),0,.7) if i==Tale.PIM else Tale.seat(v,fire,i,1.25),row[1],Tale.form(i))
	# Everyone at these fires looks into them.
	for i in 6:
		var u=Tale.who(v,i)
		if u:u.yaw=PI*.5-u.p.angle_to_point(_fire(int(Tale.FOLK[i][0].right(1))).p if i!=Tale.PIM else w.BASE)
	var a=_before(where(0),g.BASE,12.)
	s().foes.append_array(v.front.raid(a,a,5))
	var b=_before(where(1),v.locate("reach"),11.)
	var pair=v.front.raid(b,b,2)
	for i in pair.size():s().aux["guard%d"%i]=pair[i]
	s().aux.legs=0

func wake():Tale.burn(v)

func _fire(i):return Tale.mark(v,"fire%d"%i)

func _clearing(p):return Tale.clearing(v,p)

func _before(p,from,d):
	var line=w.path(w.nearest(p,8),w.nearest(from,8))
	for i in range(1,line.size()):
		var step0=line[i-1].distance_to(line[i])
		if d<=step0:return line[i-1].move_toward(line[i],d)
		d-=step0
	return line[-1] if line.size() else p

func met(i):return s().aux.has("met_"+camp(i))
func gone_cold(i):return s().aux.has("out_"+camp(i))

func step():
	if s().clock%8:return
	Tale.tend(v)
	s().foes=v.front.surviving(s().foes)
	_burn_down()
	_wander()
	_meet()
	_guards()
	_search()
	_patrols()
	s().aux.lost_wave=s().wave
	_gather()
	_on_the_way()

# --- the fires ---------------------------------------------------------------------
func left(i):
	var limit=task().get("cold",[540,240,390])[i]*HZ
	return clampf(1.-float(s().clock-s().phase_at)/limit,0.,1.)

func _burn_down():
	for i in 3:
		var id=camp(i)
		var f=_fire(i)
		if id in s().sub or met(i):
			# Company feeds a fire. Hers is lit again while we talk to her.
			if i==2 and f.done>0 and s().clock-s().aux["met_"+id]>2*HZ:
				f.done=0
				f.at=s().clock
			continue
		if gone_cold(i) or left(i)>0.:continue
		s().aux["out_"+id]=s().clock
		f.done=s().clock
		if !s().memory.has("cold4") or s().memory.cold4==-1:s().memory.cold4=i
		g.inform(["The smoke over the grove has stopped.","The smoke on the south shore has stopped.","The smoke on the ridge has stopped."][i],4.)
		v.trace(["camp fire out",id])
	Tale.burn(v)

# The families whose fire died. The girl on the ridge never moves.
func walks(i):return i<2 and gone_cold(i)
func trail(i):
	if !trails.has(i):
		var from=_fire(i).p
		var to=_before(from,g.BASE if i==0 else v.locate("reach"),WALK)
		trails[i]=w.path(from,to)
	return trails[i]

func _along(line,d):
	for i in range(1,line.size()):
		var step0=line[i-1].distance_to(line[i])
		if d<=step0:return line[i-1].move_toward(line[i],d)
		d-=step0
	return line[-1] if line.size() else null

func _wander():
	for i in 2:
		if !walks(i) or met(i):continue
		var line=trail(i)
		var head=_along(line,PACE*(s().clock-s().aux["out_"+camp(i)])/HZ)
		if head==null:continue
		var n=0
		for o in g.omens.settlers:
			if o.camp!=i or o.state!="free":continue
			n+=1
			var q=head+Vector2.from_angle(n*2.1)*.62
			if !w.passable(q) or o.p.distance_to(q)<.05:continue
			o.yaw=rotate_toward(o.yaw,PI*.5-o.p.angle_to_point(q),.3)
			o.p=o.p.move_toward(q,.3)
		for k in 5:
			if Tale.FOLK[k][0]!="camp%d"%i:continue
			var u=Tale.who(v,k)
			if u and u.p.distance_to(head)>2.4 and (u.index>=u.route.size() or u.goal.distance_to(head)>2.):g.order(u,Tale.seat(v,head,k,1.5))

# --- the families --------------------------------------------------------------------
func spot(id):
	var i=names().find(id)
	if walks(i) and !s().aux.has("seen%d"%i) and !met(i):return _fire(i).p
	return where(i)

func _meet():
	for i in 3:
		var id=camp(i)
		if id in s().sub:continue
		if walks(i) and !s().aux.has("seen%d"%i) and near(_fire(i).p,7.).size()>0:
			s().aux["seen%d"%i]=s().clock
			v.tale.event("cold")
		if i==2 and !met(i):_ridge_seen()
		if !met(i) and (near(where(i),6.).size()>0 or i in s().named):
			s().aux["met_"+id]=s().clock
			fire(id,"arrive")
			g.fx.ritual(where(i),4,1.6)
			v.trace(["met",id])
		if !met(i):continue
		# No bed free is no reason to leave them in the snow: they come
		# along on foot and move in when there is room.
		if i not in s().named and s().clock-s().aux["met_"+id]>8*HZ and near(where(i),6.).size()>0:s().named.append(i)
		if _ready(i,id):
			s().sub.append(id)
			fire(id,"done")
			g.fx.ritual(where(i),4,2.2)
			v.trace(["errand",id,open().size()])
			_next_words(id)

# What can be seen of her on the way up. She has been waiting since noon.
func _ridge_seen():
	var p=where(2)
	if !s().aux.has("shirt") and near(p,26.).size()>0:
		s().aux.shirt=s().clock
		g.inform("That's the shirt, up on the ridge. Somebody small is standing under it.",5.)
		g.clickmark=p
		g.marking=1.6
		v.trace(["the shirt is in sight"])
	elif s().aux.has("shirt") and !s().aux.has("vigil") and near(p,13.).size()>0 and s().clock-s().aux.shirt>6*HZ:
		s().aux.vigil=s().clock
		g.inform("Small prints, down to the wood and back up again. She keeps going to look.",5.)
		v.trace(["her prints"])

# The two long walks between the families. Half way along each one, if nobody
# is after us, there is something to look at or to know.
const QUIET=20*HZ
func _on_the_way():
	var n=s().sub.size()
	if n<1 or n>2 or s().aux.has("way%d"%n):return
	var id=current()
	var i=names().find(id)
	if aux("leg")!=n:
		s().aux.leg=n
		s().aux.left=s().clock
	if met(i) or s().clock-aux("left")<QUIET or v.tale.talking():return
	var lead=_front_rank()
	if lead==null or foes(lead,13.)>0:return
	s().aux["way%d"%n]=s().clock
	if n==1 and !gone_cold(i):
		s().aux.dip=s().clock
		s().aux.dipped=i
		g.inform("The smoke ahead has nearly stopped.",3.)
	elif camp(0) in s().sub:g.inform("Osk and his wife are climbing to Crown. A boy is missing up there, and they can't sit still.",5.)
	else:g.inform("They're passing one pair of gloves back and forth. Nobody asks for them.",5.)
	v.trace(["on the way",n])

# For three seconds the smoke we walk toward thins out. Then somebody finds
# another branch.
func dip(i):
	if aux("dip")==0 or aux("dipped",-1)!=i:return 1.
	return .1 if s().clock-aux("dip")<3*HZ else 1.

# Found is not the same as safe: whoever is hunting them has to be gone.
# They look for a minute at most, and a straggler far off doesn't count.
func hunter(i):
	if !met(i):return null
	var since=s().clock-s().aux["met_"+camp(i)]
	if since>70*HZ:return null
	var best=null
	var r=23. if since<25*HZ else 13.
	for uid in s().foes:
		var u=g.by_id(uid)
		if !u or u.team!=1 or u.trance:continue
		var d=u.p.distance_to(where(i))
		if d<r and w.reachable(u.p,where(i)):
			r=d
			best=u
	return best

func _ready(i,id):
	if i not in s().named or hunter(i)!=null:return false
	if i>0 and !s().aux.has("band%d"%i):return false
	if i!=1:return s().clock-s().aux["met_"+id]>=6*HZ
	var p=_sick()
	var help=0
	if near(p,6.).size()>0:
		if v.fire_near(p,5.)!=null:help=1
		for u in near(p,5.):
			if u.role=="mender":help=6
	s().aux["heal_"+id]=mini(100000,aux("heal_"+id)+help)
	if s().aux["heal_"+id]<int(row(id).get("keep",50))*5:return false
	fire(id,"cured")
	var per=Tale.who(v,Tale.PER)
	if per:
		per.stun=0.
		g.fx.ritual(per.p,3,1.4)
	return true

func _sick():
	var per=Tale.who(v,Tale.PER)
	return per.p if per else where(1)

func power(id,p):
	if id=="purify" and camp(1) not in s().sub and _sick().distance_to(p)<5.5:
		s().aux["heal_"+camp(1)]=100000
	if id=="kinship":
		# Frightened men take a kind word from anyone.
		for i in 2:
			var u=g.by_id(aux("guard%d"%i))
			if u and u.team==1 and u.p.distance_to(p)<4.6:_won(u)

# Said by the brother once a family is safe: which smoke is still up.
func _next_words(id):
	if id==camp(2) and camp(1) in open():return
	if camp(1) in open():v.tale._queue(["v4d"])
	elif camp(2) in open():v.tale._queue(["v4g"])

# --- soldiers -------------------------------------------------------------------------
# Five of them go from hut to hut between the grove and our village.
func _search():
	if s().clock%SEARCH>=8 or s().foes.is_empty():return
	var turn=int(s().clock/SEARCH)
	var center=_before(where(0),g.BASE,12.)
	for uid in s().foes:
		var job=v.front._row().get("orders",{}).get(uid)
		if !job or !job.get("hunt",true):continue
		var u=g.by_id(uid)
		if !u or u.foe or u.p.distance_to(center)>9.:continue
		var q=w.nearest(center+Vector2.from_angle(turn*2.1+uid)*2.6,4)
		if q!=null:job.post=q

# Two men who were left to guard a road in the snow. A Priest or Kinship
# brings them over; facing a crowd they simply lower their spears.
func _guards():
	for i in 2:
		var u=g.by_id(aux("guard%d"%i))
		if !u or u.team!=1:continue
		var crowd=near(u.p,4.6)
		if crowd.size()>=5 and u.hp<u.max*.55:_won(u)

func _won(u):
	if g.player_count+g.training.size()+int(g.respawn>0.)>=96:return
	v.front._row().get("orders",{}).erase(u.id)
	g.covenant.welcome(Tale.who(v,0) if Tale.who(v,0) else g.leader,u)
	g.inform("He lowers his spear. He'd sooner be warm.",3.)
	v.trace(["guard won over",u.id])

# Whoever follows our tracks. One band after each family, one when the sick
# man has to lie still, one up on the ridge.
func _patrols():
	if s().sub.size()>s().aux.legs and !open().is_empty():
		s().aux.legs=s().sub.size()
		s().aux.follow=s().clock+16*HZ
	if aux("follow")>0 and s().clock>=s().aux.follow:
		var lead=_front_rank()
		if lead!=null and open().all(func(id):return near(spot(id),9.).is_empty()):
			s().aux.follow=0
			_band(lead,_before(lead,target(),12.),4+s().sub.size())
		elif s().clock>s().aux.follow+20*HZ:s().aux.follow=0
	for i in [1,2]:
		if !met(i) or s().aux.has("band%d"%i):continue
		if s().clock-s().aux["met_"+camp(i)]<(8 if i==1 else 5)*HZ:continue
		s().aux["band%d"%i]=s().clock
		_band(where(i),v._approach(where(i),s().wave+i),6)

func _band(aim,from,n):
	var p=w.nearest(from,8)
	if p==null:return
	s().foes.append_array(v.front.raid(p,aim,maxi(3,roundi(n*v.tale.raid_scale()))))
	s().wave=mini(90,s().wave+1)
	g.mixbus.spot("horn",p,.3,9.,840+s().wave)
	v.trace(["patrol",aim,n])

func _front_rank():
	var party=near(g.leader.p,9.) if g.leader and g.leader.hp>0. else []
	if party.is_empty():
		for u in g.units:
			if !u.team and u.role not in ["hand","echo"] and v.eligible(u) and !u.get("mustered",false):return u.p
		return null
	var goal=target()
	party.sort_custom(func(a,b):return a.p.distance_squared_to(goal)<b.p.distance_squared_to(goal))
	return party[0].p

# --- nobody stays behind -----------------------------------------------------------------
# A family that has been found sets off for Crown: they all heard there is a
# boy missing up there. The girl waits where she was told to wait.
func _gather():
	var ill=Tale.who(v,Tale.PER)
	# When their fire dies the family carries him along, and then he lies down again.
	var carried=walks(1) and !met(1) and s().clock-aux("out_"+camp(1))<(WALK/PACE+5.)*HZ
	if ill and camp(1) not in s().sub and !carried:ill.stun=maxf(ill.stun,.5)
	for k in 5:
		var i=int(Tale.FOLK[k][0].right(1))
		if camp(i) not in s().sub:continue
		var u=Tale.who(v,k)
		if !u or u.foe or u.stun>.6:continue
		_uphill(u,k)

func _uphill(u,k):
	var top=Tale.seat(v,w.CROWN,k,3.4)
	if u.p.distance_to(top)>2. and (u.index>=u.route.size() or u.goal.distance_to(top)>1.5):g.order(u,top)

func done():
	if s().clock%8 or !open().is_empty():return false
	# Let her finish what she is saying.
	return !v.tale.talking() or s().clock-aux("met_"+camp(2))>30*HZ and s().clock-s().say_until>0

func leave():
	for i in 3:
		if i not in s().named:s().named.append(i)
	g.council.kept={}

func target():
	var id=current()
	if id==null:return spot(names().back())
	var foe=hunter(names().find(id))
	return foe.p if foe else spot(id)

func hint():
	var id=current()
	if id==null:return ""
	var i=names().find(id)
	if i==1 and met(1):return "Cast Purify beside him, bring a Priest, or keep a campfire burning next to him."
	if walks(i) and !met(i):return "The fire is cold. Follow the bare footprints." if s().aux.has("seen%d"%i) else "That fire has gone out. Go and see."
	if s().sub.is_empty() and v.state.clock-v.state.phase_at<40*HZ:return v.ScriptBook.POINTER[v.page()]
	if v.tale.help_text()!="":return ""
	return v.ScriptBook.POINTER.get(id,"")
func headline():
	var id=current()
	if id==null or (s().sub.is_empty() and !met(names().find(id))):return ""
	return v.ScriptBook.COPY[id][0]
func working():return current()==camp(1) and met(1) and v.fire_near(_sick(),5.)!=null
func banner():
	if current()!=null and hunter(names().find(current()))!=null:return "Soldiers at the camp"
	return "He needs warmth" if current()==camp(1) and met(1) and !working() else ""
func calls():
	if met(1) and camp(1) not in s().sub:return [{"p":_sick(),"h":1.2}]
	return []

# --- pictures ---------------------------------------------------------------------------
# The smokes and the shirt are drawn by white_camps.gd.
func render(_dt):
	for i in 2:
		if walks(i):v.Camps.of(v).lay("trail%d"%i,func():return Tale.prints(v,trail(i),"foot"))
