extends "res://kinds/base.gd"

# n people do one job side by side for secs. Work stands still while anyone
# is missing or an enemy is in the ring, and never runs backwards. TASKS:
# n, secs, r (ring, 2.6), pose (council gesture name), raid [size,...] at raid_at.
func ring():return float(task().get("r",2.6))
func crew():return near(site(),ring())
func secs():return int(task().secs)
func working():return crew().size()>=int(task().n) and foes(site(),3.)==0

func step():
	if working():
		s().timer+=1
		var t=s().timer
		if t%HZ==0:v.tale.event("work%d"%(t/HZ))
		if t==secs()*HZ/2:v.tale.event("half")
		# People with their hands full don't walk off after a passer-by.
		if t%20==0:
			for u in crew():
				if u.auto_chase:g.combat.unpin(u)
	var raids=task().get("raid",[])
	var due=task().get("raid_at",[])
	if s().wave<raids.size() and s().wave<due.size() and s().timer>=due[s().wave]*HZ:
		var from=v._approach(site(),s().wave+v.index)
		s().foes.append_array(v.front.raid(from,site(),maxi(2,roundi(raids[s().wave]*v.tale.raid_scale())),false,"sea"))
		s().wave+=1
		v.tale.event("raid%d"%s().wave)
		g.mixbus.spot("horn",from,.34,9.,845+s().wave)

func done():return s().timer>=secs()*HZ
func progress():
	var here=mini(crew().size(),task().n)
	return "%d / %d here"%[here,task().n] if here<int(task().n) else "%d%%"%int(100.*ratio())
func ratio():return clampf(float(s().timer)/maxf(1.,secs()*HZ),0.,1.)
func banner():return "Clear the ring" if foes(site(),3.)>0 else ""
