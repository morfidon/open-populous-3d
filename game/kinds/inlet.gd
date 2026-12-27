extends "res://kinds/base.gd"

# The morning after, on foot, with an old woman who knows the way. The rules
# of an escort, with one rest at the top of the road. If the soldiers rowed
# home at first light there is one patrol out here that never saw the fires.
# If they didn't, there are two.
const REST=7

func enter():
	v._set_out()
	s().wave=0
	s().aux.stop=0

func most():return 1 if s().memory.get("truce7",true) else 2

func step():
	# The escort sends its own ambushes. Hold them back until she has rested,
	# and never more than this morning has earned.
	if v._traveller()!=null and (s().leg==0 or s().wave>=most()):s().next_spawn=s().clock+HZ
	if s().leg==1 and aux("stop")==0:
		s().aux.stop=s().clock
		s().horn=s().clock+REST*HZ
		v.tale.event("stop1")
	if s().wave>aux("seen"):
		s().aux.seen=s().wave
		if s().wave<most():s().next_spawn=s().clock+12*HZ
		g.mixbus.spot("horn",s().head,.3,9.,760+s().wave)
		g.inform("A red patrol on the road. Not the ones from the beach." if most()==1 else "They didn't all go home.",4.)
	if s().clock%20==0:s().foes=v.front.surviving(s().foes)

func done():return v._escort()

func leave():
	var u=v._traveller()
	if !u:return
	g.waypoints.cancel(u)
	u.anchor=u.p
	u.goal=u.p
	u.index=u.route.size()
	u.order=false
	u.hp=u.max

func resting():return aux("stop")>0 and s().clock<aux("stop")+REST*HZ
func target():
	var u=v._traveller()
	return v._guide_post(u) if u else s().head
func progress():
	if resting():return "Resting"
	return "Needs 3 escorts" if s().reached<v._companions() else "To Reach"
func hint():
	if resting():return "She's getting her breath back. She won't say so."
	if s().horn>s().clock:return "Stay beside her until she can walk again."
	if s().reached<v._companions():return "Bring three people to the woman in green. She won't walk alone."
	return ""
func banner():return "Under attack" if !s().foes.is_empty() else ""
func ratio():return float(s().leg)/2.
