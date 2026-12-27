extends "res://kinds/base.gd"

# A strip of beach that is going under. People kneel in a ring at its edge
# until the Navigator's next Upwell costs nothing. Each cast is an ordinary
# Upwell. The story then lifts the sea bed on both sides of it, so what comes
# up is ground to stand on and not another road. TASKS: site (whose shore),
# n (casts), kneel, own (how many of them have to be ours). Events: knelt,
# land1.. Nothing can fail.
const RING=6.4
const REACH=5.2

func enter():
	var from=v.valley.strand()
	var sea=from[1]
	var p=from[0]
	s().marks.append({"id":"ring","p":p,"at":0,"done":0})
	for i in int(task().n):s().marks.append({"id":"land","p":sea[i],"at":0,"done":0})
	v.valley.brothers(p)
	v.valley.send_on()

func wake():
	# The markers of the first two minutes have a fixed number of rings.
	if g.elapsed<116.:return
	for m in land():
		if m.p not in g.active_crossings:g.active_crossings.append(m.p)

func close():
	for m in s().marks:
		if m.id=="land":g.active_crossings.erase(m.p)
	super.close()

func middle():return s().marks[0].p if !s().marks.is_empty() else site()
func land():return s().marks.filter(func(m):return m.id=="land")
func undone():return land().filter(func(m):return m.at==0)

func inside(u):return u.p.distance_squared_to(middle())<RING*RING
func ours():return near(middle(),RING).size()
# Theirs go down on their knees when ours do, not before.
func kneeling():
	var mine=ours()
	if mine<own():return mine
	var n=0
	for u in g.units:
		if !u.team and u.hp>.0 and !u.ship and inside(u):n+=1
	return n
func own():return int(task().get("own",3))
func ready():return aux("knelt")>0
# Ours have been on their knees for so many seconds. After a hard battle there
# may be fewer than twelve left, and those who are here are enough.
func _late(secs=15):return s().aux.has("mine") and s().clock-aux("mine")>secs*HZ

func step():
	if s().clock%8==0:
		var p=middle()
		v.valley.gather(p,1.4,5.6,func(u):return u.front>=2 or _late())
		var a=v.valley.tam()
		if a:v.valley.go(a,p+Vector2(-1.2,.6),1.5)
		v.valley.beside(v.valley.joss(),a)
		if ours()<own():s().aux.erase("mine")
		elif !s().aux.has("mine"):s().aux.mine=s().clock
		if !ready() and (kneeling()>=int(task().kneel) or _late(45)):
			s().aux.knelt=s().clock
			v.tale.event("knelt")
			g.fx.ritual(p,4,RING)
			g.mixbus.spot("tide",p,.5,.2,874)
		if ready() and !undone().is_empty():
			var a0=g.A.ACTIONS.upwell
			g.mana=maxf(g.mana,a0.light+1.)
			g.ready_time.upwell=0.
	# What was raised in the middle grows to both sides, one after the other.
	if !w.edits.is_empty():return
	for m in land():
		if m.at==0 or m.done>=3:continue
		if m.done<2:
			var out=(m.p-middle()).normalized()
			var side=out.orthogonal()*(2.3 if m.done==0 else -2.3)
			w.reshape(m.p+side,true,m.p+side-out*4.)
			m.done+=1
		else:
			m.done=3
			s().count+=1
			v.tale.event("land%d"%s().count)
			g.fx.ritual(m.p,4,3.)
		return

func wants(id,p):
	return Keepout.NEAR if id=="upwell" and undone().any(func(m):return m.p.distance_to(p)<=REACH) else 0
func keeps():return [middle()]

func power(id,p):
	if id!="upwell":return
	var best=null
	for m in undone():
		if m.p.distance_to(p)<=REACH and (best==null or m.p.distance_to(p)<best.p.distance_to(p)):best=m
	if best==null:return
	best.at=s().clock
	v.trace(["new land",best.p,p])

func done():return s().count>=int(task().n) and w.edits.is_empty()
func leave():v.valley.send_on()

func target():
	if !ready():return middle()
	var list=undone()
	return list[0].p if !list.is_empty() else middle()
func working():return ready() and undone().is_empty()
func progress():
	if !ready():return "%d / %d kneeling"%[mini(kneeling(),int(task().kneel)),int(task().kneel)]
	return "%d / %d raised"%[int(task().n)-undone().size(),int(task().n)]
func ratio():
	if !ready():return .25*clampf(float(kneeling())/float(task().kneel),0.,1.)
	return .25+.75*(int(task().n)-undone().size()*1.)/float(task().n)
func hint():
	if !ready():return "Bring three of ours into the ring. The others kneel when you do." if ours()<own() else "More of our own people can kneel, too."
	return "Choose Upwell and click the gold ripple. It costs nothing now."
func calls():return undone().map(func(m):return {"p":m.p,"h":.6}) if ready() else []
