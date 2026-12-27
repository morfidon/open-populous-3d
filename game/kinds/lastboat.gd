extends "res://kinds/base.gd"

# A watchfire for the last boat. She turns for the light once two of ours
# sit beside it, and the beat is over when her keel touches.
const ROW=11
func lit():return v.gathering_place()
func step():
	if s().clock%8:return
	if lit()!=null:
		if s().timer==0:
			s().timer=s().clock
			v.tale.event("lit")
	elif s().timer>0 and s().clock-s().timer<ROW*HZ:
		# The fire went out: she waits off the beach.
		s().timer=0
func done():return s().timer>0 and s().clock-s().timer>=ROW*HZ
func target():return site()
func hint():return "She has seen it. Keep the fire going till she lands." if s().timer>0 else ""
func progress():return "She's coming in" if s().timer>0 else "Light the fire"
func ratio():return clampf(float(s().clock-s().timer)/(ROW*HZ),0.,1.) if s().timer>0 else 0.
func working():
	for z in g.council.circles.values():
		if z.p.distance_squared_to(site())<=v.SIGNAL_DIST*v.SIGNAL_DIST and z.members.size()>=2:return true
	return false
# Our own skiff lies on that beach. She takes the free water beside it.
func _berth(shore,out,side):
	var best=0.
	var value=-INF
	for off in [4.,-4.,5.2,-5.2,3.2,-3.2]:
		var p=shore+out*2.4+side*off
		var room=minf(.5,-w.altitude(p))+minf(.5,-w.altitude(p+out*2.))-(0. if absf(off)>3.5 else .2)
		if room>value+.02:
			value=room
			best=off
	return best

func boats(now):
	var shore=g.fleet.expedition_shore()
	var out=shore.direction_to(g.BASE)
	var side=out.orthogonal()
	shore+=side*_berth(shore,out,side)
	if s().timer==0:
		var t=now/HZ*.16
		var p=shore+out*13.+side*4.*sin(t)
		return [[p,side*cos(t),false,1.1,0.]]
	var k=smoothstep(0.,1.,(now-s().timer)/(ROW*HZ))
	var from=shore+out*13.
	return [[from.lerp(shore+out*2.2,k),-out,false,1.6,0.]]
