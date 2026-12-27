extends RefCounted
# The cloud glows, burning stones fall on slanted paths with standing smoke behind
# them, every hit is flash, earth and a crater, and the field smokes for a while after.
var life=12.
var k
const COAL=Color(.050,.042,.040)
const SOIL=Color("5b4229")

func windup(kit,c):
	k=kit
	cloud(kit,c.p,c.seconds,11,.85)
	var l=kit.light(kit.at(c.p,6.2),Color("ff7a2e"),10.5,6.,c.seconds,.5,1.4)
	l.flick=.3
	kit.mark("glow",c.p,.0,Vector2(12.,12.),c.seconds+1.6,c.seconds,1.4,Color("ff8a3c"),1.,.34,40.)
	kit.task(c.seconds,12.,func(_t):
		var q=c.p+kit.disc(4.)
		kit.card(kit.SPARK,kit.at(q,kit.rnd(5.,8.)),kit.dir(q,Vector2(-.6,.2),-4.5),.05,.02,kit.rnd(.7,1.3),Color(5.,1.5,.22),.9,.1,-1.))

static func cloud(kit,p,secs,n,dense):
	for j in kit.many(n):
		var q=p+Vector2.from_angle(j*2.4)*(.4+4.4*sqrt(float(j)/n))
		kit.card(kit.SOOT,kit.at(q,kit.rnd(7.6,9.4)),kit.dir(q,kit.disc(.4),.05),2.2,kit.rnd(4.2,5.8),secs+kit.rnd(3.6,5.),Color(.115,.088,.082),dense,1.,.0,kit.rnd(-.10,.10),.0,kit.rnd(.0,secs*.45))

func setup(kit,c):
	k=kit
	cloud(kit,c.p,1.2,8,.8)
	var l=kit.light(kit.at(c.p,6.),Color("ff6e26"),10.,5.,.3,3.2,1.5)
	l.flick=.45
	# Three burning places keep smoking. Uneven on purpose.
	for j in 3:
		var q=c.p+Vector2.from_angle(j*2.2+c.p.x)*kit.rnd(1.2,3.3)
		var size=[1.6,1.2,.9][j]
		kit.task(7.6-j*.9,2.5,func(t):
			var o=q+kit.disc(.3)
			kit.card(kit.SOOT,kit.at(o,.35),kit.dir(o,kit.disc(.2),2.1*size),.45*size,2.5*size,kit.rnd(3.6,4.8),COAL,.82*(1.-.45*t),.55,.62,kit.rnd(-.35,.35)),1.1+j*.75)
		kit.task(6.4-j,17.,func(t):
			var o=q+kit.disc(.55*size)
			kit.card(kit.FIRE,kit.at(o,.16),kit.dir(o,kit.disc(.15),kit.rnd(.7,1.5)),.34*size,.62*size*(1.-.5*t),kit.rnd(.40,.70),COAL,.9,1.2,1.4,.0,.34),1.15+j*.75)

static func meteor(kit,f):
	if !kit.near(f.q):return
	kit.refresh()
	var t=maxf(.0,f.age)
	var v=(f.to-f.from)/f.duration
	var s=.30+.20*fposmod(f.serial*.618,1.)
	kit.trail(f.from,f.to,f.duration,s*1.15,.42+s*.55,kit.rnd(1.4,2.2),t)
	kit.put(kit.DIVE,f.from,v,Vector3(s,s*.85,s*.92),f.duration,f.duration,.0,9.,Color("2a201c"),6.,-t)
	kit.card(kit.GLOW,f.from+v*t,v,s*5.,s*5.,maxf(.05,f.duration-t),Color(1.1,.30,.04),.8,.05)

static func strike(kit,p,h):
	if !kit.near(p):return
	kit.refresh()
	var big=.78+.5*kit.rng.randf()
	if h>.6:
		# A roof: fire and splinters, no crater.
		burst(kit,p,h,big*.8)
		return
	if kit.w.altitude(p)<.07:
		for j in 9:
			kit.card(kit.WATER,kit.at(p,.05),kit.dir(p,kit.disc(1.3),kit.rnd(2.,4.6)),.25,kit.rnd(.8,1.5),kit.rnd(.7,1.1),Color(.9,.96,.98),.9,.6,-6.)
		return
	burst(kit,p,h,big)
	kit.earth_fan(p,9,5.6*big,.17*big,SOIL,1.1)
	kit.dust_ring(p,7,.25,4.2*big,1.05*big,1.25,Color(.27,.20,.145),.72)
	kit.sparks(p,.15,11,5.4,Color(1.,.42,.07),.045,.9)
	if kit.rng.randf()<.62:
		kit.mark("crater",p,kit.rng.randf()*TAU,Vector2(kit.rnd(2.2,3.),kit.rnd(2.2,3.))*big,kit.rnd(62.,88.),.05,16.,Color.WHITE,.96,4.*kit.rng.randf(),kit.rnd(4.,8.))

static func burst(kit,p,h,big):
	kit.card(kit.GLOW,kit.at(p,h+.4),Vector3.ZERO,4.6*big,3.*big,.15,Color(1.9,.80,.22),1.,1.)
	for j in 5:
		var d=kit.disc(1.5)
		kit.card(kit.FIRE,kit.at(p+d*.12,h+.24),kit.dir(p,d,kit.rnd(1.2,3.1)*big),.62*big,kit.rnd(1.35,1.95)*big,kit.rnd(.85,1.35),COAL,.95,2.4,.9,kit.rnd(-1.4,1.4),.42)
	kit.light(kit.at(p,h+.8),Color("ff8a35"),5.4*big,8.5*big,.012,.07,.62)
