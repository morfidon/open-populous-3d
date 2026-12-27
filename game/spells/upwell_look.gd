extends RefCounted
# The water bulges in a line, a rock back breaks the surface from the near shore to
# the far one, and the sea pours off both flanks.
var life=9.
const WET=Color("8a7a62")
const FOAM=Color(.90,.96,.98)

func windup(kit,c):
	# The strait decides the line, the same way the height field does.
	var axis:Vector2=(c.p-c.origin).normalized()
	for i in 2:
		if c.p==kit.w.BRIDGES[i]:axis=(kit.w.GATES[i]-kit.w.BASE).normalized()
	var sea=kit.w.altitude(c.p)<.12
	kit.task(c.seconds,20.,func(t):
		var q=c.p+axis*kit.rnd(-5.,5.)*(.3+.7*t)+axis.orthogonal()*kit.rnd(-.5,.5)
		if kit.w.altitude(q)<.05:
			kit.card(kit.WATER,kit.at(q,.02),kit.dir(q,kit.disc(.3),.8+1.3*t),.12,.42+.4*t,kit.rnd(.4,.7),FOAM,.75,1.2,-3.)
		else:
			kit.throw(q,.03,kit.dir(q,kit.disc(.4),1.2+t),Vector3.ONE*kit.rnd(.05,.1),2.,Color("6b5236"))
			kit.card(kit.DUST,kit.at(q,.06),kit.dir(q,kit.disc(.3),.7),.14,.5,.7,Color(.36,.29,.2),.45,2.,-.2))
	if sea:
		var m=kit.mark("foam",c.p,axis.angle(),Vector2(9.8,2.3),c.seconds+1.9,c.seconds,1.6,Color.WHITE,.42,.0,1.,.0,.7)
		if !m.is_empty():
			m.grow=Vector2(.3,.6)
			m.span=c.seconds

func setup(kit,c):
	var axis:Vector2=c.dir.normalized()
	var side=axis.orthogonal()
	if !c.get("bridge",true):
		# Dry land lifts: stones shoulder through the turf in a broken ring.
		for j in kit.many(26):
			var q=c.p+Vector2.from_angle(j*2.4)*kit.rnd(1.6,4.7)
			kit.rise(q,kit.dir(q,(q-c.p).normalized()*.1,.05),Vector3(kit.rnd(.3,.75),kit.rnd(.25,.55),kit.rnd(.3,.7)),80.,(q-c.p).length()*.06,.5,.2,WET.lightened(.12))
		kit.dust_ring(c.p,16,1.2,3.2,1.3,1.8,Color(.35,.28,.19),.6)
		kit.earth_fan(c.p,12,4.2,.14,Color("6b5236"))
		return
	# Boulders ride up with the ridge and hide the straight edge of the raised strip.
	for j in kit.many(64):
		# Heaps with gaps between them, few large blocks and many small: no string of beads.
		var heap=roundf((-5.3+10.6*float(j)/63.)/1.25)*1.25
		var a=heap+kit.rnd(-.62,.62)
		var s=1. if j%2 else -1.
		var q=c.p+axis*a+side*(s*kit.rnd(.82,1.42)-.137*sin(1.48*a))
		var big=.16+.55*pow(kit.rng.randf(),2.6)
		kit.rise(q,kit.dir(q,side*s*.06,.02+kit.rnd(.0,.12)),Vector3(big*1.25,big*kit.rnd(.6,.95),big),92.,.20+clampf((a+5.)*.1,.0,1.)*1.38,.55,kit.rnd(-.2,.5),WET.lightened(kit.rng.randf()*.12))
	# Water only where the strait lies beside the strip; the banks answer with dust.
	var wet=func(a):return minf(kit.w.altitude(c.p+axis*a+side*2.1),kit.w.altitude(c.p+axis*a-side*2.1))<.08
	# The moving head: a tall torn crest of spray.
	kit.task(1.72,40.,func(t):
		var a=-5.+10.*t
		var q=c.p+axis*(a+kit.rnd(-.5,.35))+side*kit.rnd(-.9,.9)
		if !wet.call(a):
			kit.card(kit.DUST,kit.at(q,.08),kit.dir(q,axis*.4+side*kit.rnd(-1.,1.),kit.rnd(.4,1.1)),.24,kit.rnd(.7,1.2),kit.rnd(.8,1.3),Color(.36,.29,.2),.5,1.6,-.1,kit.rnd(-1.,1.))
			return
		kit.card(kit.WATER,kit.at(q,.05),kit.dir(q,axis*kit.rnd(.2,1.6)+side*kit.rnd(-1.1,1.1),kit.rnd(2.6,5.8)),.30,kit.rnd(.8,1.6),kit.rnd(.7,1.1),FOAM,.90,.7,-6.4,kit.rnd(-1.,1.))
		if kit.rng.randf()<.35:kit.throw(q,.1,kit.dir(q,axis+side*kit.rnd(-1.4,1.4),kit.rnd(2.,4.6)),Vector3.ONE*kit.rnd(.07,.16),3.,WET),.22)
	# Water runs off both flanks behind it, thinning for three seconds.
	kit.task(4.4,52.,func(t):
		var reach=minf(1.,t*2.5)
		if kit.rng.randf()<t*.75:return
		var a=-5.+10.*kit.rng.randf()*reach
		if !wet.call(a):return
		var s=1. if kit.rng.randf()<.5 else -1.
		var q=c.p+axis*a+side*(s*kit.rnd(.55,.95)-.137*sin(1.48*a))
		kit.card(kit.WATER,kit.at(q,.16),kit.dir(q,side*s*kit.rnd(1.1,2.1),kit.rnd(.2,1.)),.20,kit.rnd(.55,1.)*(1.-.35*t),kit.rnd(.45,.8),FOAM,.82,.8,-5.2,kit.rnd(-1.,1.)),.42)
	for s in [-1.,1.]:
		for j in 2:
			var q=c.p+axis*(-2.4+4.8*j)+side*s*1.9
			var m=kit.mark("foam",q,axis.angle()+kit.rnd(-.2,.2),Vector2(4.2,3.4),7.5+j,.3,4.8,Color.WHITE,.85,.0,1.,.45+.7*j,.55)
			if !m.is_empty():
				m.grow=Vector2(.6,.25)
				m.span=2.4
