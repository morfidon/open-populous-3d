extends "res://kinds/base.gd"
const Looks=preload("res://looks.gd")

# Mission 6. The stone on the summit. Two people wake the beacon, then the
# cloud lifts one third at a time and shows what the carved sails point at:
# the high road, the sea with somebody's sails on it, and the shut valley.
const PAUSE=5
const FIND=["west","shore","red"]
const SAID=["The cloud lifts in the west. The high road runs all the way round behind us.",
	"Open sea to the south. Those sails aren't ours.",
	"And there. Every little sail on the stone points at that valley. Two lookouts, and all its shutters closed."]

# Without the drawn cloud nobody may talk about it.
const CLEAR="West first. The high road runs all the way round behind us."
func clouded():return Looks.on("cloud_sea")

func lit():return v.secure(2)

func step():
	if aux("woke")==0:
		if lit():
			s().aux.woke=s().clock
			g.fx.ritual(site(),4,3.2)
			v.trace(["the stone wakes"])
		return
	var n=aux("shown")
	if n<3 and s().clock-aux("woke")>=(n*PAUSE+1)*HZ:
		s().aux.shown=n+1
		var p=_place(n)
		g.clickmark=p
		g.marking=2.4
		g.mixbus.spot("tv_paper%d"%(1+n%3),site(),.4,.3,880+n)
		g.inform(SAID[n] if n>0 or clouded() else CLEAR,4.8)
		v.trace(["third",n+1,p])

func _place(n):
	if n==1:return v.open_beach(g.BASE,1)
	if n==2 and !s().posts.is_empty():return s().posts[0].p
	return v.locate("west")

# How far each third of the cloud has opened, for the pictures.
func thirds(now):
	if aux("woke")==0:return Vector3.ZERO
	var t=(now-aux("woke"))/float(HZ)-1.
	return Vector3(smoothstep(0.,2.6,t),smoothstep(PAUSE,PAUSE+2.6,t),smoothstep(2.*PAUSE,2.*PAUSE+2.6,t))

func done():return aux("woke")>0 and s().clock-aux("woke")>=(3*PAUSE+1)*HZ
func working():return aux("woke")>0
func target():return site() if aux("shown")==0 else _place(aux("shown")-1)
func headline():return "" if aux("woke")==0 else "The cloud is lifting" if clouded() else "The stone is awake"
func progress():
	if aux("woke")>0:return ("%d / 3 of the sky" if clouded() else "%d / 3 sails read")%aux("shown")
	return "Crown   %d%%"%roundi(100.*maxf(0.,g.gates[2].v))
func ratio():return .5*maxf(0.,g.gates[2].v)+aux("shown")/6.
func hint():return "Look where the sails point." if aux("woke")>0 else ""
