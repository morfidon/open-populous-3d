extends "res://kinds/base.gd"

# Mission 4. Two of ours light a fire at Reach, and then the seven come and
# sit down, one after another. Whoever's fire went out first in the snow sits
# down last. TASKS: n people at the fire. Nobody can hold supper up for ever.
const Tale=preload("res://mission_4.gd")
const EACH=2*HZ
const LONG=50*HZ
# Once the last one is down there is a moment to look round the fire.
const MOMENT=7*HZ
func place():return v.gathering_place()

func step():
	if s().clock%8:return
	Tale.tend(v)
	var p=place()
	if p==null:return
	if aux("lit")==0:
		s().aux.lit=s().clock
		s().head=p
		v.tale.event("lit")
	var band=Tale.band(v)
	s().count=0
	var turn=(s().clock-aux("lit"))/EACH
	for j in band.size():
		var u=band[j]
		if u.p.distance_to(p)<4.6 and u.get("chain",{}).has("fire") and u.index>=u.route.size():s().count+=1
		elif j<=turn and !u.foe and u.stun<=0. and (u.get("chain",{}).is_empty() or u.chain.fire!=p):
			var slots=g.council.seats(p,[u],g.council.nearby(p))
			if !slots.is_empty():g.waypoints.sentry(u,p,slots[0],g.council.circles[p].lit)
	_sat()

func _sat():
	if s().count<Tale.band(v).size() or s().clock-aux("lit")<8*HZ:s().aux.full=0
	elif aux("full")==0:s().aux.full=s().clock

func done():
	if s().clock%8 or aux("lit")==0:return false
	var since=s().clock-aux("lit")
	return since>LONG or (aux("full")>0 and s().clock-aux("full")>MOMENT)

func leave():
	s().caravan.clear()
func hint():return "" if aux("lit")==0 else "Stay a moment. They're coming to the fire."
func progress():return "Light the fire" if aux("lit")==0 else "%d / %d at the fire"%[s().count,maxi(1,Tale.band(v).size())]
func ratio():return float(s().count)/maxf(1.,Tale.band(v).size())
func working():return aux("lit")>0
