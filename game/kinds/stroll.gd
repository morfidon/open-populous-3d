extends "res://kinds/base.gd"

# A walk with one person who stops where there is something to say. He waits
# for us, we wait for him. TASKS: doors n (round the village, whoever lives
# there comes out), or via [sites] and stops [sites]; n = how many of ours
# walk along. Events: stop1.., near. Nobody attacks and nothing can fail.
# marks: {id door/via/stop/end, p, at = when he got there, done = went on}.
# lamps n: people beside the road put out a lamp as the two of them come by.
# names n: a row of small lamps at the last stop, for the ones who drowned.
# He blows one of them out himself.
const PAUSE=5
const STUCK=6
const PASS=7.5
const HOUSE=[["Nell"],["Osk"],["Hild","Per"],["Jory"],["Bren","Dov"],["Hanne"]]
const FORM={"Nell":"woman","Hild":"woman","Hanne":"woman","Jory":"child"}

func enter():
	var from=v.valley.tam()
	var at=from.p if from else (g.BASE+Vector2(2.2,2.4))
	v.valley.brothers(at)
	v.valley.send_on()
	s().hits=0
	s().muster=v.valley.tam().p if v.valley.tam() else at
	var n=int(task().get("doors",0))
	if n>0:
		for p in doors(n):s().marks.append({"id":"door","p":p,"at":0,"done":0})
	else:
		for key in task().get("via",[]):s().marks.append({"id":"via","p":w.nearest(v.locate(key),10),"at":0,"done":0})
		for key in task().get("stops",[]):s().marks.append({"id":"stop","p":w.nearest(v.locate(key)+Vector2(2.2,1.4),10),"at":0,"done":0})
		s().marks.append({"id":"end","p":w.nearest(site()+Vector2(2.2,1.9),10),"at":0,"done":0})
		if v.page()=="v10h":g.inform("Everyone slept on the new shore till evening. Then he asked to go home.",6.)
	_lamps_out(int(task().get("lamps",0)),int(task().get("names",0)))

# In front of the houses round the hearth, in the order you would walk them.
func doors(n):
	var spots=[]
	var homes=g.village.sites.filter(func(b):return !b.team and b.kind!="hearth" and b.hp>.0 and b.p.distance_to(g.BASE)<14.)
	homes.sort_custom(func(a,b):return a.id<b.id)
	for b in homes:
		var q=w.nearest(b.p.move_toward(g.BASE,b.r+1.),4)
		if q!=null and w.reachable(g.BASE,q) and spots.all(func(o):return o.distance_to(q)>3.4):spots.append(q)
	for r in [8.2,6.8,9.6,5.6]:
		for i in 14:
			if spots.size()>=n:break
			var q=g.BASE+Vector2.from_angle(i*2.39996)*r
			if w.passable(q) and w.altitude(q)>.3 and w.reachable(g.BASE,q) and spots.all(func(o):return o.distance_to(q)>5.):spots.append(q)
	while spots.size()<n:spots.append(w.nearest(g.BASE+Vector2.from_angle(spots.size()*1.1)*4.5,8))
	spots.resize(n)
	var first=(s().muster-g.BASE).angle()
	spots.sort_custom(func(a,b):return wrapf((a-g.BASE).angle()-first,0.,TAU)<wrapf((b-g.BASE).angle()-first,0.,TAU))
	return spots

# Lamps have their place from the start. done=1 keeps them out of the walk.
func _lamps_out(n,names):
	if n>0:
		var road=PackedVector2Array([s().muster])
		for m in s().marks.duplicate():road.append_array(w.path(road[-1],m.p))
		var all0=0.
		for i in range(1,road.size()):all0+=road[i-1].distance_to(road[i])
		for j in n:
			var d=all0*(j+.7)/(n+.5)
			var p=road[-1]
			var dir=Vector2.RIGHT
			for i in range(1,road.size()):
				var step0=road[i-1].distance_to(road[i])
				if d<=step0:
					p=road[i-1].move_toward(road[i],d)
					dir=road[i-1].direction_to(road[i])
					break
				d-=step0
			var q=w.nearest(p+dir.orthogonal()*(1.5 if j%2 else -1.5),3)
			if q!=null:s().marks.append({"id":"glow","p":q,"at":0,"done":1})
	for m in s().marks.duplicate():
		if m.id!="stop":continue
		if names==0:continue
		for q in _row(m.p,names):s().marks.append({"id":"name","p":q,"at":1,"done":1})

# The lamps with the names stand in one shallow bow across the view, where no
# tree, wall or slope comes between them and the eye.
const APART=.8
func _row(at,n):
	var best=[]
	var merit=-INF
	var tall=w.props.filter(func(o):return !o.small and o.kind in [w.trees,w.oak,w.rocks] and !o.get("cleared",false) and o.p.distance_squared_to(at)<256.)
	for i in 240:
		var mid=at+Vector2.from_angle(TAU*(i%24)/24.)*(1.8+.8*((i/24)%5))
		# One long row, or two short ones where the ground is narrow.
		var wide=n if i<120 else ceili(n*.5)
		var row=[]
		for j in n:
			var line0=j/wide
			var count=mini(wide,n-line0*wide)
			var x=j%wide-(count-1)*.5
			var q=mid+Vector2(APART*x,-.05*x*x-.85*line0)
			if w.passable(q) and w.altitude(q)>.15:row.append(q)
		var value=row.size()*4.-mid.distance_to(at)*.7-(.8 if wide<n else 0.)
		for q in row:
			value-=absf(w.altitude(q)-w.altitude(at))*.8
			for o in tall:
				var d=o.p-q
				if d.y>-.6 and d.y<4.6 and absf(d.x)<1.3:value-=2.
			for b in w.occupied:
				var d=b[0]-q
				if d.y>-.4 and d.y<5. and absf(d.x)<b[1]+.4:value-=1.5
			if q.distance_to(at)<1.3:value-=1.5
		if value>merit:
			merit=value
			best=row
	return best

func index0():
	for i in s().marks.size():
		if s().marks[i].done==0:return i
	return s().marks.size()

func stops_made():
	var n=0
	for m in s().marks:n+=int(m.at>0 and m.id in ["door","stop"])
	return n

func company():
	var u=v.valley.tam()
	return near(u.p,close()).size() if u else 0

# Among the houses there is always somebody about. There it takes someone who
# came to him: TASKS close.
func close():return float(task().get("close",8.5))

func here():return company()>=int(task().n)

func step():
	var u=v.valley.tam()
	if !u:return
	if s().clock%8==0:
		v.valley.beside(v.valley.joss(),u,1.1)
		for m in s().marks:
			if m.id=="glow" and m.at==0 and m.p.distance_to(u.p)<PASS:
				m.at=s().clock
				g.mixbus.spot("tv_paper%d"%(1+s().clock%3),m.p,.55,.2,880)
				v.tale.event("lamp%d"%s().marks.filter(func(o):return o.id=="glow" and o.at>0).size())
		# "You don't leave a lamp burning in an empty house."
		if "v10h:stop1" in s().fired and aux("mine")==0 and index0()<s().marks.size() and s().marks[index0()].at>0 and s().clock-s().marks[index0()].at>PAUSE*HZ and v.state.say in ["","w_out"] and s().talk.is_empty():
			var mine=s().marks.filter(func(m):return m.id=="name")
			if mine.size():
				s().aux.mine=s().clock
				# The one beside him.
				mine.sort_custom(func(a,b):return a.p.distance_squared_to(u.p)<b.p.distance_squared_to(u.p))
				mine[0].at=0
				g.mixbus.spot("tv_paper2",u.p,.4,.2,881)
	var i=index0()
	if i>=s().marks.size():return
	var m=s().marks[i]
	if aux("push")>0:_push(u,m.p)
	if s().clock%8:return
	if m.at>0:
		_pause(u,m)
		return
	if !here():
		s().hits=0
		if !v.valley.idle(u):v.valley.stand(u)
		return
	if s().clock%24==0:_along(u)
	if m.id=="door" and u.p.distance_to(m.p)<6.5:_come_out(i,m)
	if m.id=="end" and u.p.distance_to(m.p)<14.:v.tale.event("near")
	if u.p.distance_to(m.p)<(1.5 if m.id!="via" else 3.6):
		m.at=s().clock
		s().aux.push=0
		s().hits=0
		if m.id in ["door","stop"]:
			s().count+=1
			v.tale.event("stop%d"%s().count)
			g.mixbus.spot("board",m.p,.3,.4,870+i)
		return
	if v.valley.idle(u) and u.delay<=.0 and u.stun<=.0:g.order(u,m.p)
	_unstick(u,m.p)

# As long as the people here are talking, and never less than a breath.
func _pause(u,m):
	var t=s().clock-m.at
	if !v.valley.idle(u):v.valley.stand(u)
	if m.id in ["via","end"] or (t>=PAUSE*HZ and (!v.tale.talking() or t>24*HZ)):
		m.done=s().clock
		if m.id=="door":_go_in(index0()-3)

func _come_out(i,m):
	if aux("out",0)>i:return
	s().aux.out=i+1
	for j in HOUSE[i%HOUSE.size()].size():
		if s().caravan.size()>=8:return
		var name0=HOUSE[i%HOUSE.size()][j]
		var p=w.nearest(m.p+m.p.direction_to(g.BASE).rotated(PI*.5)*(.9+.9*j),3)
		var u=v.valley.fresh(p if p!=null else m.p,-1,FORM.get(name0,""))
		if u:s().aux["d%d%d"%[i,j]]=u.id

func _go_in(i):
	for name0 in s().aux.keys():
		var key=String(name0)
		if key.length()==3 and key.begins_with("d") and int(key.substr(1,1))<=i:
			v.valley.indoors(g.by_id(s().aux[key]))
			s().aux.erase(key)

# He has not moved for six seconds: another way to the same place. Twelve
# seconds: he walks straight through whoever is standing there.
func _unstick(u,goal):
	if u.p.distance_to(s().muster)>.5:
		s().muster=u.p
		s().hits=0
		return
	s().hits=mini(200,s().hits+1)
	if s().hits==STUCK*HZ/8:
		for angle in [.9,-.9,1.7,-1.7,2.6]:
			var q=w.nearest(goal+goal.direction_to(u.p).rotated(angle)*1.2,3)
			if q!=null and g.order(u,q):break
		v.trace(["he takes another way",u.p])
	elif s().hits>=2*STUCK*HZ/8:
		s().aux.push=s().clock
		s().hits=0
		v.trace(["he walks through them",u.p])

func _push(u,goal):
	if s().clock-aux("push")>3*HZ or u.p.distance_to(goal)<1.:
		s().aux.push=0
		if v.valley.idle(u):g.order(u,goal)
		return
	var road=w.path(u.p,goal) if s().clock%20==0 or v.valley.idle(u) else u.route
	if road.is_empty():return
	if road!=u.route:
		u.route=road
		u.index=0
	var next=u.route[mini(u.index,u.route.size()-1)]
	u.p=u.p.move_toward(next,.02)
	g.place_unit(u)

# Whoever has nothing else to do comes along. A given order always wins.
func _along(u):
	for ally in g.units:
		if ally.team or ally.role=="hand" or ally.get("mustered",false) or !v.eligible(ally):continue
		if ally.order or ally.foe or ally.pin or ally.auto_chase or ally.transport or !ally.chain.is_empty():continue
		if ally.cast>0. or ally.delay>0. or ally.index<ally.route.size():continue
		var d=ally.p.distance_to(u.p)
		if d>close()+.5 or d<minf(2.6,close()-1.):continue
		var spot=u.p+Vector2.from_angle(ally.id*2.4)*1.7
		# Nobody stands among the lamps with the names.
		for m in s().marks:
			if m.id=="name" and m.p.distance_to(spot)<1.5:spot=m.p+m.p.direction_to(u.p)*1.6
		var q=w.nearest(spot,4)
		if q!=null:g.order(ally,q)

func done():return index0()>=s().marks.size()

func leave():
	_go_in(99)
	v.valley.send_on()

func target():
	var u=v.valley.tam()
	if !u:return site()
	if !here():return u.p
	var i=index0()
	return s().marks[i].p if i<s().marks.size() and s().marks[i].p.distance_to(u.p)<9. else u.p

func working():return here()
func progress():
	if !here():return "He's waiting for you"
	if int(task().get("doors",0))>0:return "Door %d / %d"%[mini(stops_made()+int(s().marks[mini(index0(),s().marks.size()-1)].at==0),int(task().doors)),int(task().doors)]
	return "Walking home"
func hint():
	return "" if here() else "He won't go without you. Bring someone to stand beside him."
func stages():return maxi(1,s().marks.filter(func(m):return m.id not in ["glow","name"]).size())
func ratio():return minf(1.,float(index0())/stages())
func calls():
	var u=v.valley.tam()
	return [{"p":u.p,"h":1.35}] if u and !here() else []

# --- pictures --------------------------------------------------------------------

var bulbs=[]
func wake():
	if !v.valley.paints():return
	for m in s().marks:
		if m.id not in ["glow","name"]:continue
		var node=v.valley.lamp(.085 if m.id=="glow" else .075,4.2 if m.id=="glow" else 1.9)
		node.scale=Vector3.ONE*(.001 if m.at==0 else 1.)
		nodes.append(node)
		bulbs.append([node,m,1. if m.at>0 else 0.])

func render(dt):
	for row in bulbs:
		var m=row[1]
		row[2]=move_toward(row[2],1. if m.at>0 else 0.,dt*(1.1 if m.at>0 else 2.6))
		var node=row[0]
		var p=m.p
		var high=.62 if m.id=="glow" else .3
		node.visible=row[2]>.002
		if !node.visible:continue
		var k=smoothstep(0.,1.,row[2])
		node.transform=Transform3D(w.frame(p).scaled(Vector3.ONE*(.3+.7*k)),w.up(p)*(w.R+maxf(0.,w.altitude(p))+high))
		var beat=.92+.05*sin(g.elapsed*7.1+p.x*3.)+.03*sin(g.elapsed*12.3+p.y*5.)
		node.get_child(0).light_energy=(2.1 if m.id=="glow" else .8)*k*beat
