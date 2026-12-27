extends RefCounted

# Amplitude on a 900-high field, duration, cycles/s, first crest in seconds.
# Angles are calibrated from the lens. Neither the camera pivot nor the
# terrain-safe eye moves. This also keeps local hits legible at 4K.
const PROFILES={
	"shove":[6.40,.58,4.6,.062],
	"skyfire":[11.42,.51,7.1,.046],
	"fireball":[14.65,.67,5.7,.069],
	"splash":[1.25,.33,7.4,.041],
	"bridge":[6.15,1.98,2.1,.237],
	"upwell":[4.48,1.21,3.8,.14],
	"undertow":[4.21,.96,3.7,.129],
	"quake":[17.95,3.12,3.12,.112],
	"crack":[3.08,.61,4.7,.063],
	"gust":[3.48,.78,3.4,.119],
	"tempest":[4.77,.52,6.8,.047],
	"caldera":[8.74,1.38,4.2,.108],
	"collapse":[13.74,1.11,4.1,.106],
	"roof":[12.84,.93,4.9,.088],
	"launch":[.84,.24,7.2,.028],
	"breaker":[13.54,1.89,1.38,.211],
	"hull":[8.59,.94,2.76,.083],
	"landfall":[20.85,2.06,2.01,.133],
	"wash":[4.96,.79,3.33,.092]
}
const GAP={"fireball":.206,"wash":.248,"collapse":.193,"roof":.217,"launch":.18,"crack":.117,"splash":.151,"hull":.139}
const LIMIT=10
const TRANSFER=.128
const PEAK=11.9
const BANK=.0046
# Subtle, source-coloured pressure at the outer field. The HUD has
# its own layer. No additional pass, image sampling or screen capture.
# Color.TRANSPARENT is white at zero alpha. Accumulate unassociated RGB
# from black to prevent a bright bias when dividing by a small weight.
const EMPTY_EDGE=Color(.0,.0,.0,.0)
const CINDERS=Color(.193,.051,.030)
const STONE=Color(.136,.082,.038)
const BRINE=Color(.021,.103,.155)
const ARC=Color(.061,.049,.150)
const EDGE={"skyfire":ARC,"tempest":ARC,"fireball":CINDERS,"caldera":CINDERS,
	"quake":STONE,"collapse":STONE,"roof":STONE,"breaker":BRINE,"hull":BRINE,"landfall":BRINE}
var edge_ink=EMPTY_EDGE
var edge_axis=Vector2.ZERO
var g
var strength=1.
var events=[]
var displacement=Vector2.ZERO
var sway=Vector2.ZERO
var history={}
var serial=0
var roll=.0
var control=1.
var resting=true

func _init(game):
	g=game

# "Reduce motion" in Controls wins over the shake switch.
func still():
	return g.settings!=null and g.settings.calm

func clear():
	events.clear()
	history.clear()
	serial=0
	edge_ink=EMPTY_EDGE
	edge_axis=Vector2.ZERO
	roll=.0
	displacement=Vector2.ZERO
	sway=Vector2.ZERO
	control=1.
	resting=true

func gain(p):
	return (1.-smoothstep(27.,62.,g.distance))*(1.-smoothstep(.24,1.,g.world.spot(p).distance_to(g.world.spot(g.centre))/maxf(15.,g.distance*.93)))

# Project a source and (when known) its direction onto the undisturbed
# orbit, using tangent axes. A map seam must never reverse the response.
func bearing_for(p,name0,source,ph):
	var w=g.world
	var b=w.frame(g.centre).rotated(w.up(g.centre),g.yaw)
	var n=w.up(p)*w.R
	var loc=Vector2(n.dot(b.x),n.dot(b.z))
	var side=loc.x/sqrt(6.25+loc.x*loc.x)
	# Only a centered hit needs a small variation to break symmetry.
	var center=1.-smoothstep(.0,.37,absf(loc.x))
	var axis=Vector2(side+.21*sin(ph)*center,loc.y/sqrt(9.+loc.y*loc.y))
	if source is Vector2 and source.length_squared()>.00001:
		var frame=w.frame(p)
		var heading=Vector2(wrapf(source.x,-w.span*.5,w.span*.5)*cos(p.y/w.R),source.y).normalized()
		if name0=="quake":heading=Vector2(-heading.y,heading.x)
		var travel=frame.x*heading.x+frame.z*heading.y
		var front=Vector2(travel.dot(b.x),travel.dot(b.z))
		axis=front*.88+axis*.12
	return axis

# Shards report the major piece landing once. A missing impact (water,
# culled rubble, no physical roof) must not produce a delayed phantom hit.
func roof(p,kind,normalized_energy):
	if normalized_energy<=.0:return
	_start("roof",p,clampf(normalized_energy,.0,1.),kind)

func hit(name0,p,scale0=1.,source=null):
	# Wildlife reactions are simulation events, independent of camera settings.
	if g.state=="play" and !g.booting and g.flightlife:g.flightlife.impact(p,name0)
	_start(name0,p,scale0,source)

func _start(name0,p,scale0,source):
	if strength<=0. or still() or g.state!="play" or g.booting or scale0<=.0:return
	if !PROFILES.has(name0):return
	var local=gain(p)
	if local<=.014:return
	var structure=source if source is String or source is StringName else ""
	var tall=structure in ["tower","watch","lookout","lantern"]
	var stone=structure in ["spire","stone","shrine","totem","beacon","statue"]
	var cottage=structure in ["house","lodge","hall","longhouse","hearth"]
	var mass=1.
	if tall:mass=1.15
	elif stone:mass=1.09
	elif structure=="stockade":mass=.64
	var a=PROFILES[name0]
	var amp=a[0]*scale0*mass
	var since=g.elapsed-history.get(name0,-2.)
	var slot=-1
	# Keep the closest member of a volley arriving in one display frame.
	# Rendering a row of simultaneous building or hull losses must feel
	# like a single force, not a series of restarts.
	if since<GAP.get(name0,.08):
		# A reused slot is not necessarily the last one in the list.
		var latest=-1
		for i in events.size():
			if events[i].kind!=name0:continue
			if latest<0 or events[i].age<events[latest].age:latest=i
		if latest<0:return
		var other=events[latest]
		if other.age<=.0 and amp*local>other.score:slot=latest
		elif since<=.0 or amp*local<=other.score*2.6:return
	elif name0 in ["fireball","collapse","roof"]:
		amp*=.74+.26*smoothstep(.18,.48,since)
	if slot<0 and events.size()>=LIMIT:
		# A strong fresh impact may take over a weaker tail. Its first
		# sample inherits the outgoing motion, tint and damping instead of
		# dropping a visible contribution between two frames.
		var incoming=amp*local
		var weakest=incoming
		for i in events.size():
			var old=events[i]
			if old.has("carry") and old.age<TRANSFER:continue
			var shown=old.kick.length()+absf(old.twist)*900.+old.tint*36.
			var score=maxf(shown,old.score*(1.-old.age/old.life))
			if score<weakest and (shown<.72 or incoming>4.5):
				weakest=score
				slot=i
		if slot<0:return
	history[name0]=g.elapsed
	serial+=1
	var ph=serial*2.39996
	var axis=bearing_for(p,name0,source,ph)
	var event={"p":p,"amp":amp,"life":a[1],"hz":a[2],"attack":a[3],"age":.0,"phase":ph,"axis":axis,
		"cottage":cottage,"structural":name0=="collapse" and (tall or cottage),
		"kind":name0,"ink":EDGE.get(name0,EMPTY_EDGE),"tall":tall,"stone":stone,"score":amp*local,
		"kick":Vector2.ZERO,"twist":.0,"tint":.0,"demand":.0}
	if slot<0:
		events.append(event)
		return
	var prior=events[slot]
	if prior.age<=.0:
		if prior.has("carry"):event.carry=prior.carry
	else:
		event.carry={"kick":prior.kick,"twist":prior.twist,"ink":prior.ink*prior.tint,
			"axis":prior.axis*prior.tint,"demand":prior.demand}
	events[slot]=event

# Contact impulses age in presentation seconds. The broad undertow
# follows the live crest on the simulation clock, including speed changes.
func undertone(z):
	var t=z.age+minf(.025,g.step_bank)
	var env=smoothstep(.48,1.22,t)*(1.-smoothstep(z.life-2.2,z.life-.08,t))
	if env<=.001:return .0
	var power=env*gain(z.p)
	if power<=.003:return .0
	var phase=2.4*z.token
	var a=(t-.82)*TAU
	var axis=bearing_for(z.p,"breaker",z.dir,phase)
	var swell=sin(a*1.16+.17)
	var crosswind=sin(a*.79+phase)
	var x=1.26*crosswind+1.89*axis.x*swell
	var y=4.23*swell+1.17*sin(a*1.94+phase)
	sway+=Vector2(x,y)*power
	roll+=power*(.00186*crosswind+.00089*axis.x*swell)
	return power

func pulse(t,rise,end0):
	return smoothstep(.0,rise,t)*(1.-smoothstep(rise,end0,t))

# All pulses have zero slope at rest and at the end of their tail.
# The shock front, recovery and smaller echoes share one contact time.
func ground_motion(e,force):
	var s=e.age
	var t=s/e.life
	var k=e.phase
	var a=TAU*e.hz*s
	var side=e.axis.x
	var fore=e.axis.y
	var wave=Vector2.ZERO
	var bank=.0
	match e.kind:
		"quake":
			# A vertical compression arrives first. Lateral fault movement
			# follows it, broadens and surges again as the ground settles.
			var first=pulse(s,.084,.307)
			var body=pulse(s-.062,.235,2.38)
			var echo=pulse(s-1.09,.366,e.life-1.09)
			var beat=body*(.78+.22*cos(a*.41))+.51*echo
			a*=1.-.235*t
			var shear=.88*sin(a-.56)+.19*sin(1.69*a+.44)
			var knock=.38*sin(1.182*a+.49)+.13*sin(1.87*a+k)
			var axis=Vector2(side,fore*.77)
			if axis.length_squared()<.2:axis=Vector2(.94,.33)
			var across=axis.normalized()
			wave=Vector2(.28*side,-.86)*first
			wave+=(across*shear+Vector2(-across.y,across.x)*knock)*beat
			bank=.000194*beat*sin(a*.67+.23)+.000073*side*first
		"fireball":
			# The meteor slams down, kicks earth back up and rolls away.
			var strike=pulse(s,e.attack,.191)
			var recoil=pulse(s-.113,.122,.386)
			var grit=pulse(s-.177,.116,e.life-.177)*sin(a*.71-.26)
			wave=Vector2(.46*side*(strike-.68*recoil)+.094*grit,.415*recoil-1.02*strike+.129*grit)
			bank=.000146*side*(strike-.71*recoil)
		"collapse":
			# The wall loses support before the roof. A tower leans farther
			# and takes longer to fold than a lodge at the same distance.
			# Recover the small walls before the thatch touches down.
			# Leaving the wall on its upswing masks the lighter second hit.
			var hinge=.343 if e.tall else (.263 if e.stone else (.241 if e.cottage else .279))
			var lean=pulse(s,e.attack,hinge)
			var drop=pulse(s-hinge+.141,.141,.264 if e.cottage else .373)
			var lag=.017 if e.cottage else .135
			var settle=pulse(s-hinge-lag,.093 if e.cottage else .126,e.life-hinge-lag)
			var rebound=.160 if e.cottage else .359
			var tilt=.62 if e.tall else (.24 if e.stone else .40)
			wave=Vector2(side*(tilt*lean-.275*drop+.139*settle),.334*lean-drop+rebound*settle)
			bank=.000268*side*(lean-.663*drop+.16*settle)
		"roof":
			var foot=pulse(s,e.attack,.245)
			var bounce=pulse(s-.143,.124,.381)
			var tail=pulse(s-.272,.097,e.life-.272)
			var rub=sin(a*.77+k)*tail
			wave=Vector2(.38*side*(foot-.61*bounce)+.167*rub,.36*bounce-foot-.177*rub)
			bank=.000171*side*(foot-bounce+.27*rub)
		"breaker","landfall":
			# Long travelling lift, then a rolling return. The shallows
			# reverse and shorten that first motion as the front breaks.
			var shore=e.kind=="landfall"
			var drop=-1. if shore else 1.
			var front=pulse(s,e.attack,.385 if shore else .613)
			var recoil=pulse(s-(.217 if shore else .338),.244,.847)
			var foam=pulse(s-.484,.216,e.life-.484)
			a*=1.-.186*t
			var run=front-.56*recoil
			wave.x=.584*side*run+.246*sin(a*.83+k)*foam
			wave.y=drop*((.94+.137*fore)*run+.309*foam*sin(a+.33))
			bank=.000206*side*(run+.38*foam*sin(a*.62))+.000088*drop*recoil
		"hull","wash","crack":
			var sign0=1. if e.kind=="hull" else -1.
			var front=pulse(s,e.attack,e.attack*3.1)
			var tail=pulse(s-e.attack*1.72,e.attack*1.6,e.life-e.attack*1.72)
			wave=Vector2(.48*side*(front-.64*tail),sign0*(front-.48*tail))
			# Washed passengers and a hull are lifted by the same crest.
			if e.kind=="wash":wave.y=.75*front-.85*tail
			if e.kind=="hull":bank=.000243*side*(front-.73*tail)
		"skyfire","tempest":
			# Keep the crest long enough for a slower display to see the
			# electric snap before it recoils. No repeated camera triggers.
			var bolt=smoothstep(.0,e.attack,s)*(1.-smoothstep(.067,.136,s))
			var echo=pulse(s-.104,.072,.191)
			var tail=pulse(s-.113,.109,e.life-.113)*sin(a*.699)
			wave=Vector2(.38*side*(bolt-echo)+.21*tail,-.966*bolt+.459*echo+.185*tail)
			bank=.000126*side*(bolt-.78*echo)
		"shove","gust":
			var push=pulse(s,e.attack,e.attack*2.99)
			var drag=pulse(s-e.attack*1.86,e.attack*1.56,e.life-e.attack*1.86)
			var surge=push-.58*drag
			wave=Vector2(.827*side*surge,(.96-.3*absf(side))*surge)
			if e.kind=="gust":
				wave+=Vector2(.42,.24)*sin(a+.25)*drag
				bank=.00039*surge
		"caldera","bridge","upwell","undertow":
			var lift=pulse(s,e.attack,e.attack*2.84)
			var settle=pulse(s-e.attack*.93,e.attack*1.77,e.life-e.attack*.93)
			var sign0=-1. if e.kind=="undertow" else 1.
			var rolloff=settle*sin(a*(1.-.223*t))
			wave=Vector2(.32*side*(lift-settle)+.21*rolloff,sign0*(lift-.379*settle+.423*rolloff))
			bank=.000211*side*(lift-.72*settle)
		_:
			# Preserve the small launch and water-entry beats.
			var env=smoothstep(.0,e.attack,s)*pow(1.-t,1.48)
			wave.x=env*(.45*sin(a*.86+k)+.29*sin(a*1.41+k*.6))
			wave.y=env*(.82*cos(a-.68)+.29*cos(a*1.6+k))
	e.kick=wave*force
	e.twist=bank*force
	sway+=e.kick
	roll+=e.twist
	e.tint=.0
	if force>3. and e.ink.a>.0:
		e.tint=(force-3.)*.0067*pulse(s,e.attack*1.16+.061,e.life*.857)
		edge_ink+=e.ink*e.tint
		edge_axis+=e.axis*e.tint
	var share=minf(1.,force*.1)
	e.demand=share*share*smoothstep(.0,e.attack*.33,s)*(1.-smoothstep(.22,.87,t))
	if s>=TRANSFER or !e.has("carry"):return e.demand
	var fade=1.-smoothstep(.0,TRANSFER,s)
	sway+=e.carry.kick*fade
	roll+=e.carry.twist*fade
	edge_ink+=e.carry.ink*fade
	edge_axis+=e.carry.axis*fade
	return e.demand+e.carry.demand*fade

# Preserve the visible slope of a strong first hit. Only the upper part of
# a combined crest is compressed, with a continuous first derivative.
func soft_peak(value,shoulder,ceiling):
	if value<=shoulder:return value
	var room=ceiling-shoulder
	var over=value-shoulder
	return shoulder+room*over/(room+over)

func control_gain():
	if g.drag!=null:return .074
	if g.armed!="":return .119
	if g.rotating:return .39
	var pan=g.centre.distance_squared_to(g.focus)
	var turn=absf(angle_difference(g.yaw,g.bearing))
	var zoom=absf(g.distance-g.zoom)
	var travel=maxf(smoothstep(.058,2.4,pan),maxf(smoothstep(.021,.18,turn),smoothstep(.38,3.8,zoom)))
	return 1.-.39*travel

func advance(dt):
	edge_ink=EMPTY_EDGE
	edge_axis=Vector2.ZERO
	displacement=Vector2.ZERO
	sway=Vector2.ZERO
	roll=.0
	if strength<=0. or still():
		if !events.is_empty():clear()
		resting=true
		return
	var has_zones=is_instance_valid(g.rites) and !g.rites.zones.is_empty() and g.distance<62.
	if events.is_empty() and !has_zones:
		resting=true
		return
	var demand=.0
	for i in range(events.size()-1,-1,-1):
		var e=events[i]
		# Only the folding wall follows the debris clock. Impulses at
		# contact, including the roof, stay in presentation seconds.
		e.age+=minf(.1,dt)*g.settings.speed if e.structural else dt
		if e.age>=e.life:
			events.remove_at(i)
			continue
		e.score=e.amp*gain(e.p)
		demand+=ground_motion(e,e.score)
	var has_wave=false
	if has_zones:
		var hits=sway
		var strike_roll=roll
		var water=.0
		for z in g.rites.zones:
			if z.id=="tsunami":
				water+=undertone(z)
				has_wave=true
		# Several nearby crests share one rolling sea. Ease toward a
		# weighted average of that motion alone, so a fresh hull strike,
		# shore break or spell can still come through at full strength.
		if water>1.:
			var excess=water-1.
			var keep=1./(1.+.69*excess*excess/(.25+excess))
			sway=hits.lerp(sway,keep)
			roll=lerpf(strike_roll,roll,keep)
	if events.is_empty() and !has_wave:
		resting=true
		return
	var target=control_gain()
	if resting:control=target
	else:control=lerpf(control,target,1.-exp(-dt*(24. if target<control else 7.5)))
	resting=false
	var weight=clampf(strength,.0,1.)*control
	if edge_ink.a>.00001:
		var tint=edge_ink.a
		edge_ink/=tint
		edge_axis/=tint
		edge_ink.a=weight*soft_peak(tint,.094,.145)
	# In a very busy fight, reduce rapid changes of direction before
	# compressing the peak. A single shock never reaches this threshold.
	if demand>1.35:
		var damping=1./sqrt(1.+.76*(demand-1.35))
		sway*=damping
		roll*=damping
	var power=sway.length()
	if power>9.35:sway*=soft_peak(power,9.35,PEAK)/power
	sway*=weight
	displacement=sway
	roll=signf(roll)*soft_peak(absf(roll),.00307,BANK)*weight

# The lens is rebuilt from the unmodified orbit each frame. Every
# profile rotates about that solved eye, including high-frequency spells.
func apply(dt):
	if g.state!="play":return
	advance(dt)
	if displacement==Vector2.ZERO and absf(roll)<=.000001:return
	var span=2.*tan(deg_to_rad(g.cam.fov)*.5)
	var tilt=Vector3(displacement.y,-displacement.x,.0)*(span/900.)+Vector3.FORWARD*roll
	var angle=tilt.length()
	if angle>.000001:g.cam.rotate_object_local(tilt/angle,angle)
