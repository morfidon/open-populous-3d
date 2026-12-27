extends "res://kinds/base.gd"

# Mission 9. He shouted a name, and that told the red shields where to look.
# n soldiers in three parties: off the rocks to the north, then down the side
# gorge, then in behind us. Done when all three have come and none is left.
const Oracle=preload("res://oracle.gd")
const PARTIES=[[2.5,Vector2(-23,-17),.4],[15.,Vector2(-15,-9),.7],[28.,Vector2(-32,2),1.]]

func enter():
	s().aux.shout=s().clock

func step():
	# The name comes back off the rocks.
	if s().clock-aux("shout") in [70,112] and ResourceLoader.exists("res://sound/c45_m9_tam.ogg"):
		g.mixbus.spot("c45_m9_tam",w.nearest(PARTIES[0 if s().clock-aux("shout")==70 else 1][1],9),.34,.2,941)
	if s().clock%8:return
	s().foes=v.front.surviving(s().foes)
	if s().wave>=PARTIES.size():return
	var row=PARTIES[s().wave]
	if age()<row[0]*HZ:return
	var total=maxi(3,roundi(int(task().n)*v.tale.raid_scale()))
	var before=0. if s().wave==0 else PARTIES[s().wave-1][2]
	var n=maxi(1,roundi(total*row[2])-roundi(total*before))
	var spot=w.nearest(row[1],9)
	var band=v.front.raid(spot if spot!=null else site(),site(),n)
	if band.is_empty():return
	s().foes.append_array(band)
	s().wave+=1
	v.tale.event("raid%d"%s().wave)
	g.mixbus.spot("horn",row[1],.3,9.,842+s().wave)
	if s().wave==3:g.inform("They've come in behind us!",3.)

func done():return s().clock%8==0 and s().wave>=PARTIES.size() and s().foes.is_empty()
func leave():Oracle.lift(g)

func nearest_foe():
	var best=null
	for uid in s().foes:
		var u=g.by_id(uid)
		if u and u.hp>0. and (best==null or u.p.distance_squared_to(site())<best.p.distance_squared_to(site())):best=u
	return best
func target():
	var foe=nearest_foe()
	return foe.p if foe and foe.p.distance_to(site())<22. else site()
func progress():return "They heard you" if s().wave==0 else "Party %d / 3"%s().wave
func ratio():return clampf((s().wave-(0.5 if !s().foes.is_empty() else 0.))/3.,0.,1.)
func banner():return "Under attack" if !s().foes.is_empty() else ""
func render(_dt):Oracle.mist(g,1.-smoothstep(0.,24.,age()/float(HZ)))
