extends RefCounted
# One push: a wall of dust leaves the point in all directions, harder ahead of the hand.
var life=2.
const TAN=Color(.46,.385,.265)

func setup(kit,c):
	var p=c.p
	var ahead=c.dir.normalized()
	if c.age>.2:return
	kit.light(kit.at(p,.6),Color("ffe2b4"),4.4,4.,.001,.06,.40)
	# Reach and direction: a golden front that runs to the true radius, brightest ahead.
	var front=kit.edge("shock",p,c.r,.85,3.8,3.,.005,.42,Color.WHITE,.0,ahead.angle())
	if !front.is_empty():
		front.grow=Vector2.ONE*.14
		front.span=.35
	# The front has height: a low golden wall that stops on the same line.
	for j in kit.many(30):
		var d=Vector2.from_angle((j+kit.rng.randf()*.5)*TAU/30.)
		var strong=.55+.45*maxf(.0,d.dot(ahead))
		kit.card(kit.GLOW,kit.at(p+d*.2,.16),kit.dir(p,d*(c.r-.2)*5.4,.35),.14,.26,.55,Color(1.05,.50,.10)*strong,.8,5.2)
	for ring in 2:
		for j in kit.many(20-6*ring):
			var d=Vector2.from_angle((j+kit.rng.randf()*.7)*TAU/(20-6*ring))
			var push=.5+.9*maxf(.0,d.dot(ahead))
			kit.card(kit.DUST,kit.at(p+d*.22,.20+.26*ring),kit.dir(p,d*kit.rnd(6.4,8.6)*push,kit.rnd(.3,1.+1.4*ring)),.40,kit.rnd(.9,1.4),kit.rnd(.7,1.15),TAN.lightened(.1*ring),.60,3.4,.2,kit.rnd(-1.2,1.2),.0,ring*.03)
	# The blow itself: a short warm flash and streaks that outrun the dust.
	kit.card(kit.GLOW,kit.at(p,.45),Vector3.ZERO,.8,1.5,.17,Color(.75,.52,.27),.45,1.)
	# The burst has a shape: bands of light arch out to the true reach, longest ahead of the hand.
	for j in kit.many(13):
		var d=Vector2.from_angle(ahead.angle()+(j+kit.rnd(-.25,.25))*TAU/13.)
		var push=.58+.42*maxf(.0,d.dot(ahead))
		kit.streak(kit.at(p+d*.25,.10),kit.dir(p,d*(c.r-.25)*push),kit.rnd(.42,.56),.052,Color(1.9,.92,.20),.95,.65,kit.rnd(.45,.85)*push)
	for j in kit.many(34):
		var d=Vector2.from_angle((j+kit.rng.randf()*.8)*TAU/34.)
		var push=.62+.75*maxf(.0,d.dot(ahead))
		kit.card(kit.SPARK,kit.at(p+d*.3,kit.rnd(.08,.5)),kit.dir(p,d*kit.rnd(9.,13.)*push,kit.rnd(.1,1.2)),.045,.02,kit.rnd(.22,.42),Color(3.2,2.3,1.2),.9,3.)
	# Who is thrown: gold off the chest and dust from under the heels.
	var n=0
	for u in kit.g.units:
		if u.ship or u.team==c.side or n>11:continue
		var q:Vector2=kit.g.bodies.target_point(u)
		if q.distance_squared_to(p)>c.r*c.r:continue
		n+=1
		# One mark each: a gold band under the feet and a streak along the throw.
		var fly=(q-p).normalized()
		kit.streak(kit.at(q-fly*.25,.02),kit.dir(q,fly*1.9),.80,.055,Color(2.,.85,.14),1.,.8,.0,.03)
		kit.coil(kit.at(q,.03),.46,.08,.62,.80,.050,Color(2.,.85,.14),1.,1.,.02)
		var d=(q-p).normalized()
		for j in 7:kit.card(kit.SPARK,kit.at(q,kit.rnd(.2,.5)),kit.dir(q,d*kit.rnd(2.,5.)+kit.disc(1.4),kit.rnd(.4,2.4)),.040,.02,kit.rnd(.22,.45),Color(3.6,2.3,.9),1.,2.,-2.)
		for j in 3:kit.card(kit.DUST,kit.at(q,.08),kit.dir(q,d*(2.4+j),.35),.18,.6,.8,TAN,.5,2.4,.1,.0,.0,j*.06)
	kit.earth_fan(p,16,5.,.11,Color("6b5236"),.0,ahead*.35)
	for j in kit.many(16):
		var d=Vector2.from_angle(kit.rng.randf()*TAU)
		kit.leaf(p+d*.3,.1,kit.dir(p,(d+ahead*.5)*kit.rnd(2.5,6.),kit.rnd(1.2,3.4)),kit.rnd(.08,.15),Color(["5f7d2b","7f9438","b08a45"][j%3]),kit.rnd(1.6,2.8))
	kit.mark("swept",p,ahead.angle(),Vector2.ONE*c.r*3.1,27.,.10,9.,Color.WHITE,1.)
