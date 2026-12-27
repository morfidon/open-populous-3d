extends "res://kinds/base.gd"

# Conducting an evacuation. One ring stops every boat where it is, lamp
# out. Two rings send them. Only a moving boat can be seen. Two red skiffs
# circle the narrows, two burning rafts drift through, and soldiers keep
# landing to take the rope. The rope needs someone beside it.
# marks b1..b12: p berth, at launch tick, done 0 waiting or under way,
# 1 through, 2 lost. aux: p<k> centimetres made good, h<k> tick of a hit.
const Shore=preload("res://m08_shore.gd")
const ROPE=4.
const EVERY=12          # seconds between two launches
const TURN=48           # a ring takes 1.2 s
const SIGHT=2.5
const AFLOAT=4         # never more than this many under way at once
const RAFTS=[60,130]
const RAFT_TIME=26
const FOUNDER=4.        # and then she burns through and goes down
const ORDER=[0,0,0,0,1,2,1,2,2,1,1,2]   # the last one comes the longest way
const APART=5.          # metres of water between two hulls
const PATROLS=[[Vector2(36.,14.),Vector2(4.,3.),40.],[Vector2(28.5,35.),Vector2(7.5,2.4),44.]]
const RAIDS=[3,4,4,5,5,6]
const PATIENCE=22       # the keeper rings twice himself after this long
const TRUST=45          # and this long once we have rung for ourselves

func total():return int(task().n)
func through():return s().count+s().lost
func path(k):return Shore.PATHS[ORDER[k]]

func enter():
	s().marks.clear()
	for k in total():s().marks.append({"id":"b%d"%(k+1),"p":Shore.BERTHS[ORDER[k]],"at":0,"done":0})
	s().flag=false
	s().aux.next_raid=s().clock+24*HZ
	s().aux.stood=0
	if s().memory.get("saved5","both") in ["men","both"]:s().aux.shield=1
	Shore.keeper(v,site())

func made(k):return aux("p%d"%k)*.01
func manned():return near(Shore.bell(v),ROPE).size()>0
func going():return s().flag

func place(k,ahead=0.):
	if s().marks[k].at==0:return Shore.moored(ORDER[k],slot(k))
	return Shore.under_way(ORDER[k],slot(k),made(k)+ahead)

func slot(k):
	var n=0
	for j in k:
		if ORDER[j]==ORDER[k]:n+=1
	return n%4

# Way left to the open sea. The channel is the same for all three moorings,
# so this is also the order in which boats pass through it.
func ahead(k):return Shore.length(path(k))-made(k)

func moving(k):
	var m=s().marks[k]
	if m.done or m.at==0:return false
	if k==total()-1:
		if aux("gone")==0 and made(k)>=_step_mark(k):return false
		if !s().flag and aux("gone")==0:return false
	elif !s().flag:return false
	# Nobody runs into the stern of the boat in front.
	var mine=ahead(k)
	if mine>Shore.length(Shore.PATHS[1]):return true
	for j in total():
		var o=s().marks[j]
		if j==k or o.done or o.at==0:continue
		var gap=mine-ahead(j)
		if gap<APART and (gap>0. or gap==0. and j<k):return false
	return true

func skiff_at(i,clock):
	var row=PATROLS[i]
	var t=TAU*clock/(row[2]*HZ)*(1. if i==0 else -1.)
	return [row[0]+Vector2(cos(t),sin(t))*row[1],Vector2(-sin(t),cos(t))*row[1]*(1. if i==0 else -1.)]
func patrolling(i):return s().clock>=aux("away%d"%i)
func drive_off(i):
	s().aux["away%d"%i]=s().clock+25*HZ
	s().aux["seen%d"%i]=0
	g.inform("That patrol is pulling away. It'll be back.",3.)

func raft_began(i):return v.state.phase_at+RAFTS[i]*HZ
func raft_at(i,clock):
	var t=(clock-raft_began(i))/float(RAFT_TIME*HZ)
	if t<0. or t>1.:return null
	return Shore.along(Shore.RAFT,t*Shore.length(Shore.RAFT))

func press(own=true):
	if through()>=total() or aux("turn")>0 or aux("back")>0:return
	if !manned():
		g.inform("Nobody's at the rope.",2.)
		return
	s().aux.turn=s().clock+TURN
	s().aux.stood=0
	if own:s().aux.own=1
	s().aux.rung=s().clock
	Shore.toll(v,1)
	if !s().flag:s().aux.second=s().clock+20

func click(screen,_p):
	if through()>=total() or !g.visible_at(Shore.bell(v)):return false
	for h in [.25,.65,1.05,1.45]:
		if g.position2(Shore.bell(v),h).distance_to(screen)<30.:
			press()
			return true
	return false

func button():
	if through()>=total() or aux("back")>0:return {}
	return {"id":"bell","label":"Ring once: stop  (R)" if s().flag else "Ring twice: go  (R)","on":!s().flag}

func power(id,p):
	if id not in ["skyfire","firestorm","tempest","gale"]:return
	for i in 2:
		if patrolling(i) and skiff_at(i,s().clock)[0].distance_to(p)<4.:drive_off(i)

func step():
	var a=s().aux
	if aux("second")>0 and s().clock>=a.second:
		a.second=0
		Shore.toll(v,1)
	_keeper()
	if s().clock%4:return
	_rope()
	_archers()
	for i in 2:
		if s().clock-raft_began(i) in range(0,4):
			g.inform("A burning raft on the current. Stop them until it's past.",5.)
			g.mixbus.spot("horn",Shore.RAFT[1],.36,9.,870+i)
			v.tale.event("raft%d"%(i+1))
	if s().flag or aux("back")>0:_sail()
	# After the boats have made their last few inches, so none jumps back.
	if aux("turn")>0 and s().clock>=a.turn:
		a.turn=0
		s().flag=!s().flag
		v.tale.event("go" if s().flag else "stop")
	if s().clock%HZ==0:_raid()

func _keeper():
	var u=Shore.keeper(v)
	if aux("gone")>0:return
	if !u:
		if s().clock%HZ==0:u=Shore.keeper(v,site())
		if !u:return
	var post=Shore.STEP if aux("back")>0 else Shore.bell(v)+Vector2(-.55,-.5)
	if aux("back")>0 and (u.p.distance_to(Shore.STEP)<1.9 or s().clock-aux("back")>34*HZ):
		s().aux.gone=s().clock
		Shore.embark(v,u)
		return
	if s().clock%20==0 and u.p.distance_to(post)>1.2 and u.index>=u.route.size():
		var q=w.nearest(post,5)
		if q!=null:g.order(u,q)

func _rope():
	var a=s().aux
	if manned():
		a.bare=0
		# He knows what to do if we stand there and stare.
		if !s().flag and aux("turn")==0:
			a.stood=aux("stood")+4
			if a.stood>=(TRUST if aux("own")>0 else PATIENCE)*HZ and _quiet_water():press(false)
		return
	a.bare=aux("bare")+4
	if a.bare==15*HZ and s().flag:
		s().flag=false
		g.inform("Nobody's at the bell. The boats have stopped by themselves.",4.)

func _quiet_water():
	for i in 2:
		if raft_at(i,s().clock)!=null:return false
	return true

# Two bows on the shore are enough to spoil a patrol's evening.
func _archers():
	for i in 2:
		if !patrolling(i):continue
		var at=skiff_at(i,s().clock)[0]
		var bows=0
		for u in near(at,9.5):
			if u.role=="slinger":bows+=1
		var key="seen%d"%i
		s().aux[key]=aux(key)+4 if bows>=2 else maxi(0,aux(key)-2)
		if s().aux[key]>=2*HZ:drive_off(i)

func _sail():
	var a=s().aux
	var waiting=true
	var afloat=s().marks.filter(func(m):return m.at>0 and m.done==0).size()
	for k in total():
		var m=s().marks[k]
		if m.done:continue
		if m.at==0:
			if waiting and s().flag and s().clock>=aux("slip") and afloat<AFLOAT:
				m.at=s().clock
				a.slip=s().clock+EVERY*HZ
				v.trace(["boat out",k+1])
				if k==total()-1 and s().memory.get("homes7",0)>0:g.inform("The families from the reeds are rowing the last boat.",4.)
			waiting=false
			continue
		var last=k==total()-1
		if last and _turns_back(k):continue
		if !moving(k):continue
		a["p%d"%k]=aux("p%d"%k)+roundi(Shore.SPEED*10.)
		if made(k)>=Shore.clear_at(path(k)):
			m.done=1
			m.at=s().clock   # from here on: when she came through
			s().count+=1
			a.when=s().clock
			g.mixbus.spot("splash",place(k)[0],.4,.3,8810)
			v.tale.event("count%d"%s().count)
			v.trace(["boat through",s().count,s().lost])
			continue
		if last and aux("gone")>0:continue
		_danger(k,m)

# The last crew has counted heads, and they are one short.
func _turns_back(k):
	if aux("gone")>0:return false
	if made(k)<_step_mark(k):return false
	# She lies off the point, dark, until the others are clear.
	if through()<total()-1:return true
	if aux("back")==0:
		s().aux.back=s().clock
		for i in 2:s().aux["away%d"%i]=maxi(aux("away%d"%i),s().clock+25*HZ)
		v.tale.event("last")
	return true

func _step_mark(k):
	var way=path(k)
	return Shore.length(way.slice(0,way.find(Shore.NARROWS[0])+1))-.3

func _danger(k,m):
	if s().lost>=total()-int(task().least):return
	var p=place(k)[0]
	var hit=""
	for i in 2:
		if patrolling(i) and skiff_at(i,s().clock)[0].distance_to(p)<SIGHT:hit="patrol"
		var r=raft_at(i,s().clock)
		if r!=null and r[0].distance_to(p)<2.5:hit="raft"
	if hit=="":return
	var key="h%d"%k
	if aux("shield")>0:
		s().aux.shield=0
		s().aux[key]=0
		s().aux.ward=s().clock
		g.inform("The pilot's men put their own hull in the way. That one's safe.",4.)
		g.mixbus.spot("shatter",p,.6,.2,884)
		g.fx.burst(p,g.FIRE,.9)
		return
	if s().clock-aux("ward")<6*HZ and aux("ward")>0:return
	if aux(key)==0:
		s().aux[key]=s().clock
		g.fx.burst(p,g.FIRE,.8)
		g.mixbus.spot("shatter",p,.6,.2,884)
		g.inform("They've seen a boat. She won't take another. Ring once to stop them.",3.5)
		v.trace(["boat hit",k+1,hit])
	elif s().clock-aux(key)>3*HZ:
		m.done=2
		s().lost+=1
		s().aux.when=s().clock
		s().aux[key]=s().clock
		g.fx.burst(p,g.FIRE,1.3)
		g.mixbus.spot("shatter",p,.9,.2,885)
		g.inform("She's gone. The crew's swimming for East, swearing.",4.)
		v.trace(["boat lost",k+1,hit])

func living():
	s().foes=v.front.surviving(s().foes)
	return s().foes.size()

func _raid():
	var alive=living()
	if through()>=total() or aux("back")>0 or s().clock<aux("next_raid") or alive>=8 or v.tale.breather():return
	var n=s().wave
	var from=v._approach(site(),n)
	var band=v.front.raid(from,site(),maxi(3,roundi(RAIDS[mini(n,5)]*v.tale.raid_scale())),false,"sea")
	if band.is_empty():return
	s().foes.append_array(band)
	s().wave+=1
	s().head=from
	s().muster=site()
	s().aux.next_raid=s().clock+38*HZ
	g.mixbus.spot("horn",from,.3,9.,830+n)
	v.tale.event("raid%d"%s().wave)

func done():
	if through()<total():return false
	return s().foes.is_empty() or s().clock-aux("when")>20*HZ

func leave():
	s().memory.boats8=clampi(s().count,int(task().least),12)
	var u=Shore.keeper(v)
	if u:Shore.embark(v,u)
	s().caravan.clear()

func target():return Shore.STEP if aux("back")>0 and aux("gone")==0 else Shore.bell(v)
func working():return s().flag
func progress():return "%d through%s"%[s().count,"" if s().lost==0 else ", %d lost"%s().lost]
func ratio():return float(through())/total()
func hint():
	if through()>=total():return "The channel is empty. Clear the last of them from East."
	if aux("back")>0:return "The last boat has turned round for the keeper."
	if !manned():return "Bring someone back to the bell. The boats won't move without it."
	if !s().flag:return "The boats are lying still, lamps out. Ring twice when the way is clear."
	return "Moving boats can be seen. Ring once before a patrol or a raft gets near them."
func banner():
	for i in 2:
		if raft_at(i,s().clock)!=null:return "A burning raft in the channel"
	return "Under attack" if !s().foes.is_empty() and foes(site(),9.)>0 else ""
func calls():return [{"p":Shore.bell(v),"h":1.85}] if !s().flag and aux("turn")==0 and through()<total() and aux("back")==0 else []

# --- pictures -------------------------------------------------------------------
# Deep water near the way out, clear of every hull that passes.
var station=null
func _station():
	if station!=null:return station
	var best=INF
	station=Vector2(17.,31.)
	for x in range(8,30):
		for y in range(27,42):
			var p=Vector2(x,y)
			if (p-PATROLS[1][0]).length()<4. or absf(((p-PATROLS[1][0])/PATROLS[1][1]).length()-1.)*PATROLS[1][1].y<2.4:continue
			var clear=99.
			for way in [Shore.PATHS[1],Shore.RAFT]:
				for i in range(1,way.size()):clear=minf(clear,p.distance_to(Geometry2D.get_closest_point_to_segment(p,way[i-1],way[i])))
			if clear<3.2 or w.altitude(p)>-.2:continue
			var deep=true
			for k in 8:deep=deep and w.altitude(p+Vector2.from_angle(TAU*k/8.)*2.2)<-.08
			if deep and p.distance_to(Vector2(23.,31.))<best:
				best=p.distance_to(Vector2(23.,31.))
				station=p
	return station

# The ways of all these boats as [place, heading]: no raider moors in them
# (arrivals_gate.gd).
func lanes():
	var list=[]
	var done0=[]
	for k in total():
		var line=path(k)
		if line in done0:continue
		done0.append(line)
		for d in range(0,int(Shore.length(line))+1,2):
			var at=Shore.along(line,float(d))
			list.append([at[0],-at[1].angle()])
	return list

func boats(now):
	var list=[]
	# They are moved every fourth tick; the picture fills in between.
	var part=now-(s().clock-s().clock%4)
	for k in total():
		var m=s().marks[k]
		if m.done==2:
			var t=(now-aux("h%d"%k))/HZ
			if t<6.:list.append(place(k)+[false,.0,t*.3])
			continue
		if m.done==1:
			# Out past the point and into the dark.
			var beyond=made(k)+(now-m.at)*Shore.SPEED/HZ
			var at=Shore.under_way(ORDER[k],slot(k),beyond)
			if beyond<Shore.length(path(k)) and k>=s().count+s().lost-2:list.append(at+[false,1.2,.0])
			continue
		var at=place(k,part*Shore.SPEED/HZ if moving(k) else 0.)
		list.append(at+[false,(1.5 if s().flag else .12) if m.at>0 else .5,.0])
	# The pilot's men lie off the mouth of the channel until they are needed.
	if aux("shield")>0 or aux("ward")>0:
		var t=(now-aux("ward"))/HZ if aux("shield")==0 else 0.
		if t<6.:list.append([_station(),Vector2(.8,-.6),false,1.2 if t<=0. else .0,t*.3])
	for i in 2:
		var gone=aux("away%d"%i)-now
		var at=skiff_at(i,now)
		if gone>0.:
			# Off to sea, and back again in time for the next pass.
			var far=sin(clampf(gone/(25.*HZ),0.,1.)*PI)
			at[0]+=(Vector2(9.,1.) if i==0 else Vector2(-3.,8.))*minf(1.,far*1.6)
		list.append(at+[true,1.1,.0])
	return list

# Two burning rafts: [p, heading, 0..1 how far she is lit, 0..1 how far sunk].
func rafts(now):
	var list=[]
	for i in 2:
		var t=(now-raft_began(i))/float(HZ)
		if t<0. or t>RAFT_TIME+FOUNDER:
			list.append(null)
			continue
		var at=Shore.along(Shore.RAFT,minf(t/RAFT_TIME,1.)*Shore.length(Shore.RAFT))
		list.append([at[0],at[1],smoothstep(0.,2.4,t),smoothstep(0.,FOUNDER,t-RAFT_TIME)])
	return list

func swing():
	var since=(s().clock-aux("rung"))/float(HZ) if aux("rung")>1 else 9.
	return .55*exp(-since*.7)*sin(since*6.5) if since<6. else .02*sin(g.elapsed)

