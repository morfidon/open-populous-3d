extends "res://kinds/base.gd"

# Soldiers on a doorstep. They are driven off, the door stays shut, and then
# their friends come back up the road for the man who saw too much. He only
# comes out once somebody has stood in front of his house through that.
const KNOCK=4

func enter():
	s().foes=v.front.raid(site()+Vector2(1.58,-.32),site(),int(task().n))
	s().wave=1 if !s().foes.is_empty() else 0

func hold():return near(site(),8.).size()>=2
func step():
	if s().clock%10:return
	if s().wave==0:
		if s().clock%HZ==0:enter()
		return
	s().foes=v.front.surviving(s().foes)
	var a=s().aux
	if s().wave==1:
		if !s().foes.is_empty():return
		if aux("quiet")==0:
			a.quiet=s().clock
			v.tale.event("quiet")
			g.inform("The door stays shut. Somebody is watching from inside.",4.)
			var from=v._approach(site(),2)
			s().head=from
			g.mixbus.spot("horn",from,.4,9.,880)
			g.clickmark=from
			g.marking=1.6
		elif s().clock-aux("quiet")>=int(task().at)*HZ:
			var band=v.front.raid(s().head,site(),maxi(3,roundi(int(task().again)*v.tale.raid_scale())))
			if band.is_empty():return
			s().foes=band
			s().wave=2
			v.tale.event("raid2")
			g.inform("They've come back for him.",3.)
	elif s().foes.is_empty() and hold():
		s().timer+=10
		if s().timer==10:g.mixbus.spot("tv_timber2",site(),.4,.3,881)

func done():return s().wave==2 and s().foes.is_empty() and s().timer>=KNOCK*HZ
func target():
	var foe=v._hostile()
	if foe and g.visible_at(foe.p) and !foe.veil:return foe.p
	return site()
func progress():
	if !s().foes.is_empty():return "%d left"%s().foes.size()
	return "The door is opening" if s().wave==2 else "Stand at his door"
func ratio():return clampf((s().wave-1)*.5+.5*(1.-float(s().foes.size())/maxf(1.,task().n if s().wave<2 else task().again)),0.,1.)
func hint():
	if s().wave==1 and s().foes.is_empty():return "Stay at the door. A horn answered from up the road."
	if s().wave==2 and s().foes.is_empty():return "Bring two people to the pilot's door."
	return ""
func banner():return "Under attack" if s().wave==2 and !s().foes.is_empty() else ""
