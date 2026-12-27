extends "res://kinds/base.gd"

# The last fire of mission 7. She waits until it burns, comes to sit by it,
# and tells it. The beat is over when she has finished, not before.
func lit():return aux("lit")>0

func step():
	if s().clock%8 or lit():return
	var p=v.gathering_place()
	if p==null:return
	s().aux.lit=s().clock
	v.tale.event("lit")
	var u=v._traveller()
	var z=g.council.circles.get(p)
	if u and z:
		var seats=g.council.seats(p,[u],g.council.nearby(p))
		if !seats.is_empty():g.waypoints.sentry(u,p,seats[0],z.lit)

func done():
	if !lit():return false
	var t=s().clock-aux("lit")
	return t>4*HZ and (!v.tale.talking() or t>90*HZ)

func progress():return "She's telling it" if lit() else "Light the fire"
func ratio():return .7 if lit() else 0.
func working():return lit()
func hint():return "Stay and listen." if lit() else ""
