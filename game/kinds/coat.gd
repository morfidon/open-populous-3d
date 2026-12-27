extends "res://kinds/base.gd"

# The pilot walks up to the stones and one of ours goes with him. No marker,
# no enemy, no hurry. Everybody else can wait at Crown.
const STAND=9

func pilot():
	return v._traveller()

func company_at():return near(site(),2.9)
func enter():
	s().timer=0
	_bring_him()

# He is always there. If the road was hard he has only just caught up.
func _bring_him():
	if !pilot():
		s().caravan.clear()
		var p=w.nearest(w.CROWN+w.CROWN.direction_to(site())*3.,8)
		if p!=null:v.guest(p)

func step():
	if s().clock%8:return
	_bring_him()
	var u=pilot()
	if !u:return
	u.hp=u.max
	var side=site()+site().direction_to(w.CROWN).rotated(.6)*1.5
	if u.p.distance_to(side)>1. and u.index>=u.route.size() and !u.foe:g.order(u,w.nearest(side,6))
	_step_back(u)
	if !company_at().is_empty() and (u.p.distance_to(site())<3.2 or s().clock-s().phase_at>45*HZ):s().timer+=8
	else:s().timer=0

# Nobody stands on it. Whoever was sent to the very spot takes a step back
# and stops beside it, across from him.
func _step_back(him):
	var away=site().direction_to(him.p) if him.p.distance_to(site())>.3 else Vector2.RIGHT
	var n=0
	for u in near(site(),1.5):
		if u==him or u.foe or u.index<u.route.size():continue
		for turn in [2.3,-2.3,PI,1.5,-1.5]:
			var q=site()+away.rotated(turn+.35*n)*1.85
			if !w.passable(q):continue
			g.order(u,q)
			break
		n+=1

func done():return s().timer>=STAND*HZ
func leave():
	var u=pilot()
	if u:
		u.goal=u.p
		u.anchor=u.p
		u.index=u.route.size()

# Up there nothing points at anything. The reason has been given by then.
func silent():
	var u=pilot()
	return age()>9*HZ and u!=null and u.p.distance_to(site())<4. and !near(site(),4.).is_empty()
func progress():return "Go up with him"
func ratio():return clampf(float(s().timer)/(STAND*HZ),0.,1.)
func hint():return "Just one of you. The others can wait at Crown." if near(site(),11.).size()>3 else ""
