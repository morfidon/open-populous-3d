extends RefCounted
# Dust jumps in a line, the turf tears open, plates tilt up along both lips and a
# curtain of dust stands in the crack. The heat stays deep down. No wall of lava.
var life=8.
const SOIL=Color("6b4d30")

func windup(kit,c):
	var axis=c.dir.orthogonal()
	kit.task(c.seconds,26.,func(t):
		var a=kit.rnd(-5.,5.)*(.25+.75*t)
		var q=c.p+axis*a+c.dir*kit.rnd(-.35,.35)
		if kit.w.altitude(q)<.15:return
		kit.card(kit.DUST,kit.at(q,.08),kit.dir(q,kit.disc(.3),.9+t),.14,.42+.3*t,kit.rnd(.5,.9),Color(.36,.28,.19),.5+.2*t,2.4,-.6)
		if kit.rng.randf()<.5:kit.throw(q,.03,kit.dir(q,kit.disc(.5),1.3+1.2*t),Vector3.ONE*kit.rnd(.05,.10),2.,SOIL))

func setup(kit,c):
	var axis=c.dir
	var m=kit.mark("fault",c.p,axis.angle(),Vector2(11.2,5.6),95.,.10,20.,Color.WHITE,1.,3.4,11.,.0,4.6)
	if !m.is_empty():
		m.grow=Vector2(.12,.7)
		m.span=.85
	kit.dust_ring(c.p,10,.4,3.4,1.1,1.3,Color(.33,.26,.18),.6)

static func crack(kit,q):
	if !kit.near(q):return
	kit.refresh()
	var f=kit.w.sea_mat.get_shader_parameter("fault_axis")
	var axis=Vector2(f.z,f.w) if f is Vector4 else Vector2.RIGHT
	var side=axis.orthogonal()
	var mid=Vector2(f.x,f.y) if f is Vector4 else q
	for j in kit.many(8):
		var a=(q-mid).dot(axis)+kit.rnd(-.6,.6)
		var s=1. if j%2 else -1.
		# The same bend the height field uses, so plates sit on the real lip.
		var bend=-(.28*sin(a*2.7)+.15*sin(a*6.))
		var e=clampf(1.-absf(a)/5.6,.1,1.)
		var o=mid+axis*a+side*(bend+s*(.42+.62*e*kit.rng.randf()))
		if kit.w.altitude(o)<.2:continue
		var z=Vector3(kit.rnd(.34,.92),kit.rnd(.22,.46),kit.rnd(.30,.72))*(.55+.5*e)
		kit.rise(o,kit.dir(o,side*s*kit.rnd(.10,.26),kit.rnd(.10,.24)),z,85.,kit.rng.randf()*.12,kit.rnd(.22,.45),-kit.rnd(.22,.62),SOIL.darkened(kit.rng.randf()*.25),-1.)
	kit.earth_fan(q,8,4.8,.15,SOIL,.0)
	for j in kit.many(6):
		var o=q+axis*kit.rnd(-.6,.6)
		kit.card(kit.DUST,kit.at(o,.0),kit.dir(o,side*kit.rnd(-.7,.7),kit.rnd(1.6,3.4)),.55,kit.rnd(1.5,2.4),kit.rnd(2.,3.6),Color(.35,.27,.185),.74,1.7,.2,kit.rnd(-.5,.5),.0,kit.rng.randf()*.15)
	kit.sparks(q,-.1,5,3.6,Color(1.,.40,.08),.035,1.)
	if absf((q-mid).dot(axis))<3.4 and posmod(roundi((q-mid).dot(axis)),2)==0:
		var l=kit.light(kit.at(q,-.12),Color("ff6a22"),2.7,3.1,.25,2.2,5.)
		l.flick=.35
