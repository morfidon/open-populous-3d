extends "res://kinds/base.gd"

# Mission 6. A borrowed coat. Raise the Dye House, train one person with a
# straight face. Where the match runs without spies the beat gives way and
# the lookouts are passed under Veil.
const A=preload("res://catalogue.gd")
const ROLE="turncoat"
const HOUSE="dyehouse"

func enter():
	# The story needs this coat, so the stores can always pay for it.
	var need=18+(0 if g.village.halls[0] else int(A.ACTIONS.hall.get("wood",0)))
	if g.village.wood[0]<need:
		g.village.wood[0]=need
		g.village.update_pile(0)
	g.mana=maxf(g.mana,46.)

func offered():return A.ACTIONS.has(ROLE) and A.allowed(ROLE) and v.why(ROLE)==""

func ready():
	var n=0
	for u in g.units:
		if !u.team and u.role==ROLE and u.hp>.0:n+=1
	return n

func house():
	for x in g.village.sites:
		if !x.team and x.kind==HOUSE and x.hp>.0 and x.state!="ruin":return x
	return null

func in_training():return g.training.any(func(j):return j.role==ROLE)
func done():
	if !offered():return age()>2*HZ
	return ready()>=int(task().n)

func working():
	var h=house()
	return in_training() or (h!=null and h.state=="building")

func target():
	var h=house()
	return h.p if h else g.BASE

func progress():
	var h=house()
	if in_training():return "The coat is being fitted"
	if h==null:return "Raise a Dye House"
	if h.state=="building":return "Dye House   %d%%"%roundi(100.*clampf(h.progress/maxf(.1,h.duration),0.,1.))
	return "%d / %d in a red coat"%[ready(),task().n]

func ratio():
	if ready()>=int(task().n):return 1.
	if in_training():return .7
	var h=house()
	if h==null:return .05
	return .1+.5*clampf(h.progress/maxf(.1,h.duration),0.,1.) if h.state=="building" else .62

func hint():
	var h=house()
	if h==null:
		if !g.village.halls[0]:return "Build a Hall first. The dyers work from its stores."
		return "Choose Dye House in Build and click flat ground near the hearth."
	if h.state=="building":return "Builders are on the Dye House. Fly the balloon home while you wait. U lets everyone out."
	if in_training():return "The coat is nearly dry. Then walk it out past West."
	if g.player_count+g.training.size()>=g.limit:return "A Spy needs a free bed. Expand a lodge or build another."
	return "Choose Spy in Train. Left alone for two seconds, a Spy puts on their colours."
