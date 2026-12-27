extends RefCounted
# Lamp light spreads from a hand at chest height; every person it welcomes takes a spark
# from the heart to the hand and carries it for a while.
var life=4.
const GOLD=Color(1.35,.70,.16)

func windup(kit,c):
	kit.mark("glow",c.p,.0,Vector2.ONE*3.6,c.seconds+.9,c.seconds,.8,Color("ffb75a"),1.,.42,30.)
	var l=kit.light(kit.at(c.p,.9),Color("ffbe6a"),4.2,2.2,c.seconds,.1,.8)
	l.flick=.15
	kit.task(c.seconds,14.,func(t):
		var d=Vector2.from_angle(kit.rng.randf()*TAU)
		var q=c.p+d*kit.rnd(.5,2.4)
		kit.card(kit.GLOW,kit.at(q,kit.rnd(.1,.6)),kit.dir(q,-d*.5,.35),.10,.06,1.2,GOLD,.5+.4*t,.6,.1))

func setup(kit,c):
	var p=c.p
	var r=c.r
	var m=kit.mark("glow",p,.0,Vector2.ONE*r*2.5,2.4,.10,1.6,Color("ffb556"),1.,.34,3.)
	if !m.is_empty():
		m.grow=Vector2.ONE*.16
		m.span=1.15
	kit.light(kit.at(p,1.1),Color("ffc071"),r*1.9,2.2,.22,.45,1.9)
	# Two gold ropes plaited into one ring open to the true reach.
	var ring=kit.edge("plait",p,r,2.9,2.1,3.2,.06,1.1,Color.WHITE,.0,kit.rng.randf()*TAU,.22)
	if !ring.is_empty():
		ring.grow=Vector2.ONE*.18
		ring.span=.6
	# The wave itself: warm motes at chest height, no ring.
	for j in kit.many(30):
		var d=Vector2.from_angle(j*2.39996)
		var q=p+d*.2
		kit.card(kit.GLOW,kit.at(q,kit.rnd(.30,.75)),kit.dir(q,d*kit.rnd(1.6,5.2),kit.rnd(-.05,.35)),kit.rnd(.08,.14),.05,kit.rnd(1.,2.3),GOLD*kit.rnd(.6,1.1),.9,1.5,.10,.0,.0,kit.rng.randf()*.22)
	# Lamp sparks climb out of the crowd, above the trees, and drift off with the wind.
	# They rise from those who join, so they point at somebody.
	var joined=c.get("people",[])
	kit.task(1.6,5.,func(_t):
		if joined.is_empty():return
		var q=joined[kit.rng.randi()%joined.size()]+kit.disc(.25)
		kit.card(kit.GLOW,kit.at(q,kit.rnd(.3,.8)),kit.dir(q,kit.disc(.25),kit.rnd(.8,1.4)),kit.rnd(.09,.14),.05,kit.rnd(1.1,1.7),GOLD*kit.rnd(.7,1.2),.9,.55,.15),.12)
	kit.dust_ring(p,12,.4,3.2,.6,1.2,Color(.50,.41,.27),.34)
	var people=c.get("people",[])
	var dye=Color(.30,.62,2.3) if c.side==0 else Color(2.3,.45,.18)
	for j in people.size():
		var q=people[j]
		kit.light(kit.at(q,.6),Color("ffc887"),2.2,1.7,.3,.9,1.4,.25)
		if j<6:
			# Who joins: two ribbons wind up around the person, then the cloth takes the new colour.
			var turn=kit.rng.randf()*TAU
			kit.coil(kit.at(q),.46,.95,1.7,2.1,.055,GOLD*1.5,1.,.85,.12)
			var foot=kit.edge("plait",q,.75,2.4,2.4,3.,.10,.9,Color.WHITE,.2,turn)
			if !foot.is_empty():foot.grow=Vector2.ONE*.3
		kit.card(kit.GLOW,kit.at(q,.42),kit.dir(q,Vector2.ZERO,.12),.50,.95,.6,dye,.9,.6,.0,.0,.0,1.15)
		kit.sparks(q,.5,10,2.2,Color(dye.r*.4,dye.g*.4,dye.b*.4),.04,.6,1.2)
		kit.task(1.5,16.,func(_t):
			kit.card(kit.GLOW,kit.at(q+kit.disc(.2),kit.rnd(.05,.4)),kit.dir(q,kit.disc(.15),.75),.085,.04,1.,GOLD,.9,.5),.25)
