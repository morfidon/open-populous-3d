extends RefCounted
# The grass sickens first. Then a corroded edge glows at the true reach, a low bank of
# sour fog rolls round it, and thinner fog lies inside so that the poisoned stay readable.
var life=10.
const OLIVE=Color(.30,.36,.03)
const PALE=Color(.62,.78,.12)
const ACID=Color(.62,1.05,.10)
var over=false
var rim
var k
var turn=0

# Even cover without holes: every new bank lands where the last ones are not.
func even(r)->Vector2:
	turn+=1
	return Vector2.from_angle(fposmod(turn*.5698403,1.)*TAU)*r*sqrt(fposmod(turn*.7548777,1.))

func windup(kit,c):
	var r=kit.g.A.ACTIONS.miasma.radius
	kit.mark("sour",c.p,c.p.y,Vector2.ONE*r*2.2,c.seconds+2.5,c.seconds,2.2,Color.WHITE,.8)
	kit.task(c.seconds,18.,func(t):
		var q=c.p+kit.disc(r*.85)
		kit.card(kit.FOG,kit.at(q,.10),kit.dir(q,kit.disc(.2),.15),.2,.9+.5*t,1.3,OLIVE,.34+.3*t,1.))

func setup(kit,c):
	k=kit
	var r=c.r
	var p=c.p
	var left=c.life-c.age
	life=c.life+3.
	# Fog that only takes moonlight goes grey: at night it carries its own sick light.
	var night=Color(1.,1.,1.).lerp(Color(1.05,1.40,1.10),kit.dark())
	kit.mark("sour",p,p.y,Vector2.ONE*r*2.35,68.,.35,20.,Color.WHITE,1.,.7,18.)
	rim=kit.edge("blight",p,r,left,.80-.25*kit.dark(),.0,.18,1.2,Color.WHITE,.0,kit.rng.randf()*TAU,.035)
	if !rim.is_empty():
		rim.grow=Vector2.ONE*.35
		rim.span=.45
	var l=kit.light(kit.at(p,.7),Color("b9d63a"),r*1.6,4.+2.5*kit.dark(),.3,left-1.5,1.2)
	l.flick=.18
	# First belch: it runs from the middle to the rim.
	for j in kit.many(20):
		var d=Vector2.from_angle(j*2.4)
		var q=p+d*.35
		kit.card(kit.FOG,kit.at(q,.28),kit.dir(q,d*kit.rnd(2.2,6.),.25),.7,kit.rnd(1.8,2.8),kit.rnd(1.6,2.4),OLIVE.lerp(PALE,.3+kit.rng.randf()*.5)*night,.55,1.5,-.02,.0,.0,kit.rng.randf()*.15)
	# The bank on the rim: slow rolls that never leave the edge.
	var roll=func(back):
		kit.orbit(kit.at(p,kit.rnd(.12,.34)),r*kit.rnd(.76,.88),kit.rnd(.08,.20),.05,.0,.7,kit.rnd(1.3,2.0),kit.rnd(2.2,3.2)-back,OLIVE.lerp(PALE,kit.rnd(.35,1.))*night,.46)
	for j in kit.many(20):roll.call(.0)
	kit.task(maxf(.1,left-1.8),14.,func(_t):
		if !over:roll.call(.0),.25)
	kit.task(maxf(.1,left-1.7),20.,func(_t):
		if over:return
		var q=p+even(r*.74)
		var d=(q-p).normalized()
		kit.card(kit.FOG,kit.at(q,kit.rnd(.10,.28)),kit.dir(q,d*.30+kit.disc(.25),.02),.9,kit.rnd(2.0,3.2),kit.rnd(2.3,3.3),OLIVE.lerp(PALE,.25+.7*kit.rng.randf())*night,(kit.rnd(.42,.58) if q.distance_to(p)<r*.6 else kit.rnd(.34,.46))*kit.knob("miasma",1.),.8,.0)
		if kit.rng.randf()<.5:
			var o=p+kit.disc(r*.9)
			kit.card(kit.GLOW,kit.at(o,kit.rnd(.05,.3)),kit.dir(o,kit.disc(.2),kit.rnd(.4,.9)),kit.rnd(.10,.17),.05,kit.rnd(1.1,1.8),ACID,.8,.5,.08)
		if kit.rng.randf()<.3:
			# A fat bubble bursts in the wet soil.
			kit.card(kit.WATER,kit.at(q,.05),kit.dir(q,kit.disc(.4),kit.rnd(.8,1.5)),.10,.36,.45,Color(.55,.70,.12),.8,1.2,-3.))
	# Whom it holds: sour motes climb off every poisoned body.
	kit.task(maxf(.1,left-.6),3.,func(_t):
		if over:return
		var n=0
		for u in kit.g.units:
			if u.ship or u.team==c.side or n>13:continue
			var q:Vector2=kit.g.bodies.target_point(u)
			if q.distance_squared_to(p)>r*r:continue
			n+=1
			kit.card(kit.GLOW,kit.at(q+kit.disc(.12),kit.rnd(.25,.5)),kit.dir(q,kit.disc(.15),.85),.17,.06,.8,ACID,.95,.6),.25)
	kit.task(maxf(.1,left-1.),14.,func(_t):
		if over:return
		var q=p+kit.disc(r*.8)
		kit.card(kit.SOOT,kit.at(q,kit.rnd(.3,.95)),kit.dir(q,kit.disc(1.9),kit.rnd(-.4,.6)),.045,.05,kit.rnd(.5,.9),Color(.02,.022,.008),1.,.6))

func release():
	over=true
	if rim and !rim.is_empty() and rim.get("turn",.0)==.035:rim.end=minf(rim.end,k.now+1.2)
