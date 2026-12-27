extends "res://kinds/base.gd"

# Mission 6. Boats come for the village while two of ours stand on the
# summit. Whoever is up there sees every sail long before it lands and can
# say which beach. With nobody at Crown the first warning is a boat on the
# sand. With the second wave a red balloon rises to take the summit back.
const ROW=17            # seconds between the first sail and the sand
const CREWS=[3,5,6]
const CALM=8            # the wind drops, then the story goes on
const LONE=20           # raiders nobody can reach or meet count this long

func enter():
	s().aux.next=s().clock+3*HZ
	s().wave=0

func boats():return s().marks.filter(func(m):return m.id.begins_with("boat"))
func sailing():return boats().filter(func(m):return m.done==0)
func lookouts():return near(v.locate(task().get("seen_from","crown")),9.)
func watched():return !lookouts().is_empty()
func waves():return int(task().n)

func step():
	if s().clock%4:return
	_land()
	_air()
	if s().clock%HZ==0:
		s().foes=v.front.surviving(s().foes)
		_strays()
	if s().wave<waves() and s().clock>=aux("next") and sailing().is_empty() and s().foes.size()<=2 and !v.tale.breather():
		_launch()
	if over() and aux("calm")==0:
		s().aux.calm=s().clock
		g.inform("The wind has dropped. Nobody should fly off the summit now.",5.)
		v.trace(["the wind drops"])

func over():return s().wave>=waves() and sailing().is_empty() and s().foes.is_empty()
func done():return aux("calm")>0 and s().clock-aux("calm")>=CALM*HZ

func becalmed(c):return aux("calm")>0 and c.p.distance_to(v.locate("crown"))<12.

func _launch():
	var n=s().wave
	var beach=v.open_beach(g.BASE,n*2+1)
	# Two hulls for one crew: the player counts boats, not heads.
	for j in 1+int(CREWS[mini(n,2)]>4):
		s().marks.append({"id":"boat%d_%d"%[n,j],"p":_berth(beach,j),"at":s().clock+j*HZ,"done":0})
	s().wave=n+1
	s().head=beach
	if watched():
		v.tale.event("raid%d"%s().wave)
		_call(beach)
	if n==1:_red_balloon()
	v.trace(["sails",s().wave,beach,"seen",watched()])

func _berth(beach,j):
	var p=w.nearest(beach+Vector2(1.7,.6)*j,4)
	return p if p!=null and w.reachable(p,g.BASE) else beach

func _side(p):
	var d=p-g.BASE
	if absf(d.x)>absf(d.y):return "east" if d.x>0. else "west"
	return "south" if d.y>0. else "north"

func _call(beach):
	g.clickmark=beach
	g.marking=2.2
	g.mixbus.spot("tv_horn1",v.locate("crown"),.42,2.,884)
	g.inform("A shout from the summit. Boats, coming in on the %s side."%_side(beach),4.5)

func _land():
	for m in s().marks:
		if m.done!=0 or !m.id.begins_with("boat") or s().clock<m.at+ROW*HZ:continue
		m.done=1
		var n=s().wave-1
		var hulls=boats().filter(func(b):return b.id.begins_with("boat%d_"%n)).size()
		var crew=maxi(2,roundi(float(CREWS[mini(n,2)])/hulls*v.tale.raid_scale()))
		var band=v.front.raid(m.p,g.BASE,crew,true,"swap",v.touch_down(m.p))
		s().foes.append_array(band)
		s().muster=g.BASE
		if sailing().is_empty():
			s().aux.next=s().clock+12*HZ
			g.mixbus.spot("horn",m.p,.34,9.,820+n)
			v.trace(["landing",n+1,s().foes.size()])

# --- the red balloon ----------------------------------------------------------
func _red_balloon():
	var crown=v.locate("crown")
	var from=w.nearest(crown+crown.direction_to(g.RED)*23.+Vector2(0,-3),16)
	if from!=null and g.porter.seen(from,3.,3.):
		var away=g.porter.hidden(from,crown,2.,40.)
		if away!=null:from=away
	var room=g.fleet.landing(crown+Vector2(1.8,1.2),0,5.)
	if from==null or room==null:return
	var c=g.fleet.insert("airship",from,1)
	c.dock=from
	g.fleet.art.create(c,true)
	c.swift=clampf(from.distance_to(crown)/23.,1.,1.8)
	var row=v.front._ensure()
	row.serial+=1
	for i in 2:
		var u=g.spawn(from,1)
		if !u:continue
		v.front._dispatch(row,u,crown,-1,row.serial,false)
		u.index=u.route.size()
		u.ferry_slot=i
		g.fleet.embark(c,u)
		s().foes.append(u.id)
	c.boarding=0.
	c.delay=0.
	g.fleet.navigate(c,room,false)
	s().aux.balloon=c.id
	s().aux.rose=s().clock
	if watched():g.inform("A red balloon, coming up beside us! Hornets will force it down.",5.)
	g.mixbus.spot("ropes",from,.6,.4,885)
	v.trace(["red balloon",c.id,from])

# Empty again, it goes home. A wreck is simply gone.
func _air():
	var id=aux("balloon")
	if id==0:return
	var c=g.fleet.get_craft(id)
	if c and c.phase=="idle" and c.passengers.is_empty() and s().clock-aux("rose")>10*HZ:
		if c.p.distance_to(g.RED)>9.:g.fleet.navigate(c,g.RED+Vector2(-5,2),false)
		s().aux.balloon=0

# Someone who came down where nobody lives is no longer part of the raid.
func _strays():
	for id in s().foes.duplicate():
		var u=g.by_id(id)
		if !u:continue
		var key="lone%d"%id
		var alone=(u.ship and s().clock-aux("rose")>70*HZ) or (!u.ship and !w.reachable(u.p,g.BASE) and near(u.p,13.).is_empty())
		if !alone:
			s().aux.erase(key)
			continue
		if s().aux.size()<40 or s().aux.has(key):s().aux[key]=aux(key)+1
		if aux(key)>=LONE:
			s().foes.erase(id)
			s().aux.erase(key)
			v.trace(["stray",id,u.p])

func leave():
	s().marks.clear()

# --- the card -------------------------------------------------------------------
func target():
	var row=sailing()
	if !row.is_empty() and watched():return row[0].p
	var worst=null
	var d=INF
	for id in s().foes:
		var u=g.by_id(id)
		if !u or u.ship:continue
		var q=u.p.distance_squared_to(g.BASE)
		if q<d:
			d=q
			worst=u
	return worst.p if worst and d<360. else g.BASE

func calls():
	if !watched():return []
	return sailing().map(func(m):return {"p":m.p,"h":.5})

func headline():return "The wind has dropped" if aux("calm")>0 else ""
func progress():
	if aux("calm")>0:return "The hearth is safe"
	if s().wave==0:return "Boats on the way"
	return "Landing %d / %d"%[s().wave,waves()]
func ratio():return clampf((s().wave-int(!s().foes.is_empty() or !sailing().is_empty()))/float(waves()),0.,1.)
func hint():
	if aux("calm")>0:return "Wait for the wind to come back. Look at the stone."
	var id=aux("balloon")
	var c=g.fleet.get_craft(id) if id else null
	if c and !c.passengers.is_empty() and c.p.distance_to(v.locate("crown"))<20.:return "Select the Navigator and cast Hornets on the red balloon, or meet them on the summit."
	if !sailing().is_empty():
		if watched():return "The arrow shows the beach they are making for. Have your fighters there first."
		return "Nobody is at Crown to see where they land. Keep your people close to the hearth."
	return ""
func banner():
	if s().foes.any(func(id):
		var u=g.by_id(id)
		return u and !u.ship and u.p.distance_squared_to(g.BASE)<230.):return "Under attack"
	return "Sails" if !sailing().is_empty() and watched() else ""
