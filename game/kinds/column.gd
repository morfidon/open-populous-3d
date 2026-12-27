extends "res://kinds/base.gd"

# A line of people on a long road. by "fires": they walk only to a campfire
# that burns within `reach` ahead, and rest at each one. by "road": they walk
# by themselves while two of ours are near. TASKS: n, from, by, ambush [part
# of the way,...], size, foe "raid"|"wolves", reach (16). Nobody dies: hurt
# walkers sit down until someone stands beside them. Events: rest1..,
# raid1.., down, last.
const APART=1.3
const PACE=.62
var line=PackedVector2Array()
var total=0.

func enter():
	s().caravan.clear()
	_line()
	var at=v.locate(task().get("from","home"))
	for j in int(task().n):v.guest(at+Vector2.from_angle(j*2.4)*(.6+.35*j),task().get("children",[]).has(j),"woman" if j%3==1 else "")
	s().aux.gone=0
	s().aux.resting=0
	s().aux.stop=0

func _line():
	if line.size():return
	var from=w.nearest(v.locate(task().get("from","home")),10)
	var end=w.nearest(site(),10)
	line=w.path(from,end)
	total=0.
	for i in range(1,line.size()):total+=line[i-1].distance_to(line[i])

# Centimetres walked by the head are saved in aux.gone.
func along(d):
	d=clampf(d,0.,total)
	for i in range(1,line.size()):
		var step0=line[i-1].distance_to(line[i])
		if d<=step0:return line[i-1].move_toward(line[i],d)
		d-=step0
	return line[-1] if line.size() else site()

func people():
	var list=[]
	for id in s().caravan:
		var u=g.by_id(id)
		if u and !u.team:list.append(u)
	return list

func gone():return aux("gone")*.01

func fire_ahead():
	var best=null
	var reach=float(task().get("reach",16.))
	for z in g.council.circles.values():
		if z.lit<0:continue
		for k in 9:
			var d=gone()+reach*k/8.
			if d>total+1.:break
			if along(d).distance_to(z.p)<4.5 and d>gone()+2.5 and (best==null or d<best):best=d
	return best

func step():
	_line()
	if s().clock%8:return
	var band=people()
	if band.is_empty():return
	s().foes=v.front.surviving(s().foes)
	var a=s().aux
	var hurt=0
	for u in band:
		if u.hp<=2.:
			u.hp=1.5
			hurt+=1
			v.tale.event("down")
			u.stun=.4
			if near(u.p,2.).size()>0:
				a["up%d"%u.id]=aux("up%d"%u.id)+8
				if a["up%d"%u.id]>=3*HZ:
					u.hp=u.max*.5
					a.erase("up%d"%u.id)
		elif !u.foe:u.hp=minf(u.max,u.hp+.3)
	if hurt==band.size():
		a.sat=aux("sat")+8
		if a.sat>25*HZ:
			a.sat=0
			for u in band:u.hp=u.max*.5
			for id in s().foes:
				var foe=g.by_id(id)
				if foe:g.hurt(foe,999.,true)
	var head=along(gone())
	var guarded=near(head,9.).size()>=2
	var resting=s().clock<a.resting
	var goal=0.
	if task().get("by","road")=="fires":
		if a.stop==0:
			var next=fire_ahead()
			if next!=null:a.stop=roundi(next*100.)
		goal=a.stop*.01
		if total-gone()<float(task().get("reach",16.))*.5:goal=total
	else:goal=total
	if !resting and guarded and hurt==0 and goal>gone():
		a.gone=roundi(minf(goal,gone()+PACE*8./HZ)*100.)
		if a.gone>=roundi(goal*100.) and goal<total:
			a.resting=s().clock+12*HZ
			a.stop=0
			s().count+=1
			v.tale.event("rest%d"%s().count)
	for j in band.size():
		var u=band[j]
		if u.hp<=2. or u.stun>.5:continue
		var post=along(gone()-APART*j)
		if u.p.distance_to(post)>.7 and (u.index>=u.route.size() or u.goal.distance_to(post)>1.4):g.order(u,post)
	var share=gone()/maxf(1.,total)
	var plan=task().get("ambush",[])
	if s().wave<plan.size() and share>=plan[s().wave]:
		var front0=s().wave%2==0
		var spot=w.nearest(along(gone()+(9. if front0 else -8.-APART*band.size())),9)
		if spot!=null:s().foes.append_array(v.front.raid(spot,head,maxi(3,roundi(int(task().get("size",6))*v.tale.raid_scale()))))
		s().wave+=1
		v.tale.event("raid%d"%s().wave)
		g.mixbus.spot("horn",head,.3,9.,850+s().wave)
	if share>.86:v.tale.event("last")

func done():
	if s().clock%8:return false
	var band=people()
	return !band.is_empty() and band.all(func(u):return u.p.distance_squared_to(site())<64.)

func leave():
	for u in people():
		u.anchor=u.p
		u.goal=u.p
		u.index=u.route.size()
	s().caravan.clear()

func target():
	_line()
	if task().get("by","road")=="fires" and aux("stop")==0:return along(gone()+10.)
	return along(gone()+2.5)
func progress():
	if people().any(func(u):return u.hp<=2.):return "Someone is down"
	if s().clock<aux("resting"):return "Resting"
	return "%d%% of the way"%int(100.*gone()/maxf(1.,total))
func ratio():return gone()/maxf(1.,total)
func hint():
	if people().any(func(u):return u.hp<=2.):return "Stand beside the one who sat down. They'll get up again."
	if near(along(gone()),9.).size()<2:return "Bring two of ours to the front of the line."
	return ""
func banner():return "Under attack" if !s().foes.is_empty() else ""
