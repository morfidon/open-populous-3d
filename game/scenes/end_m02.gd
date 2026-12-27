extends RefCounted
# "Everybody wants to see out". The morning after the storm, told from far away: a
# girl runs along the foam, something small begins to shine on the sand, and a light
# goes for a walk along the edge of the sea to seven children round a fire.
#   1 low along the foam, she runs    2 from the water: a light wakes up
#   3 above the light, down to it     4 up over the fire: seven, one can count them
#   5 the sun comes, and sails on the rim of the sea that are not ours: where we go next
const S=preload("res://stagecraft.gd")
const B=preload("res://broll.gd")
const E=preload("res://early_shots.gd")
const Home=preload("res://stage_home.gd")
const Terrace=preload("res://terrace.gd")
const STILLS=[1.,3.5,6.,8.4,11.,13.,15.,17.6,19.6,22.,24.,26.,28.,30.,32.]
static func run(c):
	# A level beach, whatever the coast looks like after this mission.
	var bay=Terrace.strand(c,c.g.gates[3].p if c.g.gates.size()>3 else c.g.BASE)
	var sea:Vector2=bay.sea
	var side:Vector2=bay.side
	Home.clear(c,bay.p,14.)
	c.light("first",0,{"night":.40,"sunset":.72,"exposure":1.})
	S.place(c,"amb_shore_night",.16)
	c.music("mu_end_m02",.5,3.)
	c.fill(.8)
	# Along the beach toward the light, where the sea is open.
	var s0=1.
	var ahead=func(k:float)->float:
		var d:Vector2=(side*k+sea*.35).normalized()
		return B.skyline(c,E.sand(c,bay,-4.*k),1.2,d,3.,26.,.35)*.12-d.dot(B.sun_side(c))
	if ahead.call(-1.)<ahead.call(1.):s0=-1.
	var on=func(x:float,y:float)->Vector2:return E.off(c,E.sand(c,bay,x*s0,.04),side,.0,sea,y)
	# Everybody who came over the water, round a fire up the beach.
	var hearth=Terrace.lawn(c,bay.p-sea*6.,2.3,8.)
	Home.clear(c,hearth,10.)
	S.flatten(c,hearth,c.dir_yaw(sea),Vector2(4.4,3.8))
	var blaze=c.fire(hearth,.55)
	if blaze:
		blaze.view.light.shadow_bias=.02
		blaze.view.light.shadow_normal_bias=.2
	var cloth=[Color(.42,.07,.05),Color(.06,.22,.24),Color(.5,.33,.06),Color(.13,.2,.07),Color(.5,.47,.4),Color(.1,.13,.34),Color(.34,.13,.28)]
	var toward=sea
	var across=B.left(sea)
	var kids=[]
	for i in 7:
		var a=deg_to_rad(-129.+43.*i)
		var q=hearth+toward*cos(a)*1.25+across*sin(a)*1.3
		kids.append(c.actor("child",0,q,{"face":hearth,"pose":"sit","size":.176+.008*(i%4),"cloth":cloth[i]}))
	var mother=c.actor("mother",0,hearth-toward*1.75+across*.2,{"face":hearth})
	var ferry=c.actor("elder",0,hearth+across*2.5-toward*.4,{"face":hearth})
	# The two on the sand, and the boat they all came in.
	var girl=c.actor("child",0,on.call(3.4,-.10),{"cloth":Color(.05,.30,.34),"face":-side*s0})
	var joss=c.actor("brother",0,on.call(.9,-1.15),{"face":side*s0})
	var hull=c.boat(on.call(4.6,.35),(-sea+side*s0*.35).normalized(),{"size":1.05,"sail":.0,"lantern":false})
	S.stars(c)
	# 1. Low over the last of the foam. A child runs to him from the boat, with
	# something in her hands. He stands higher up the sand, so that the lens has them
	# side by side: she is the one who speaks.
	var h=B.hands(c)
	h.own(Home.prints(c,[on.call(4.,-.16),on.call(3.,-.08),on.call(2.,-.13),on.call(1.2,-.10)],.2))
	E.gulls(c,h,on.call(1.5,4.5),(side*s0+sea*.25).normalized(),13.,7.5,2.3,4)
	c.hand(.3)
	c.focus(joss,0,.03)
	c.walk(girl,on.call(.3,-.10),true)
	c.look(joss,girl)
	c.look(girl,joss)
	var bright=soft_glint(c,.3)
	c.cam(E.from_to(c,on.call(-8.6,1.1),.75,on.call(.2,2.9),.75,{"fov":35}),E.from_to(c,on.call(-8.2,2.6),1.9,on.call(.8,3.1),.55,{"fov":35}),6.3,"inout")
	await c.wait(2.4)
	c.say("e2_1")
	await c.wait(3.9)
	# 2. From the water, gliding past them. They kneel over it, and it wakes up.
	bright.on=false
	h=B.hands(c)
	var spot:Vector2=on.call(.42,-.40)
	E.set_at(c,joss,on.call(.78,-.50),spot,"kneel")
	E.set_at(c,girl,on.call(.08,-.46),spot,"kneel_low")
	var shell=S.shell_house(c,spot,c.dir_yaw(sea),.42)
	var crab=S.crab(c,on.call(1.,.0),c.dir_yaw(side),.46)
	var shine={"now":c.w.spot(spot,.2)}
	var lamp={"now":shine.now,"h":.22}
	var warm=c.glow(lamp,.0,Color("ffae58"),.0,3.2,.6)
	S.drive(c,crab.body,func():
		shine.now=c.w.spot(crab.p,.22)
		lamp.now=c.w.spot(crab.p,lamp.h))
	c.focus(girl,0,.03)
	c.cam(E.from_to(c,on.call(-4.6,8.2),.8,on.call(-2.3,.0),.75,{"fov":33}),E.from_to(c,on.call(2.6,8.6),1.7,on.call(-2.2,-.3),.55,{"fov":33}),7.2,"linear")
	c.say("wonv2")
	S.scuttle(c,crab,spot,.4)
	await c.wait(3.)
	crab.token+=1
	crab.p=spot
	S.house_crab(c,crab,shell)
	crab.yaw=c.dir_yaw(sea)
	crab.inside=1.
	await c.wait(.7)
	crab.goal=1.
	warm.energy=1.5
	await c.wait(.8)
	c.pose(girl,"stand",.5)
	await c.wait(.6)
	c.pose(girl,"clap",.5)
	c.pose(joss,"stand",.9)
	await c.wait(2.1)
	# 3. Straight above it. Then the lens comes down behind it, until it goes along
	# before the whole sea.
	h=B.hands(c)
	# Awake it is a small lamp, not a fire: the shell has to be seen inside the light.
	crab.p=on.call(-.9,-.22)
	dim(c,crab,warm,.5,.32,2.2)
	S.scuttle(c,crab,on.call(-3.6,-.30),.36,-PI*.5)
	E.show([joss],false)
	E.set_at(c,girl,on.call(1.4,-1.5),crab.p)
	c.look(girl,shine)
	c.walk(girl,on.call(-1.1,-1.55),false,.36)
	var yaw3=c.behind((-side*s0+sea*.5).normalized())
	var low={"p":shine,"h":.05,"yaw":yaw3,"pitch":14.,"d":8.8,"fov":31,"side":-.26*s0,"rise":-.10}
	c.focus(shine,0,.05)
	await c.cam({"p":shine,"h":.05,"yaw":yaw3+.9*s0,"pitch":72.,"d":10.5,"fov":31,"side":.0},low,4.8,"inout")
	# 4. Over the ferns, up, until all seven can be counted. The crab's tune has holes
	# right where the words come: a held piece carries the counting and the red sails.
	c.music("m_still_hope",.55,.8)
	h=B.hands(c)
	crab.token+=1
	crab.p=hearth+toward*2.9-across*2.2
	dim(c,crab,warm,.35,.15,1.5)
	S.scuttle(c,crab,hearth+toward*1.95-across*.5,.26,-PI*.5)
	E.set_at(c,joss,hearth+toward*2.5+across*1.9,hearth)
	E.set_at(c,girl,hearth+toward*2.3+across*1.3,hearth)
	c.look([girl,kids[3],kids[2]],shine)
	var yaw4=c.behind(sea)
	yaw4=c.open_yaw(hearth,yaw4+.5,9.,14.)
	var a4={"p":hearth,"h":.3,"yaw":yaw4-.35,"pitch":13.,"d":10.6,"fov":34,"side":.0,"rise":.0}
	B.foreground(c,"fern",-.9,{"shot":a4,"dist":2.2,"angle":.40,"hands":h})
	c.focus(hearth,0,.03)
	c.cam(a4,{"yaw":yaw4+.75,"pitch":66.,"d":12.5},6.2,"inout")
	await c.wait(.4)
	c.say("e2_2")
	# A calm walk: at half a metre a second nobody runs who counts sleepy children.
	E.around(c,mother,hearth,1.8,.42*PI,4.9)
	for i in 3:
		await c.wait(1.1)
		c.look(kids[2*i+1],mother)
	await c.wait(2.5)
	# 5. The sun. The lens leaves them, over the beach and out, and there on the rim
	# of the sea are three sails, and they are red.
	h=B.hands(c)
	c.light("dawn",5.,{"night":.12,"sunset":.62,"spring":.2,"exposure":.95})
	c.music("m_still_dread",.78,1.)
	var out=E.clear_side(c,hearth,4.,sea)
	# Our own boat lies behind the hill's edge: its sail would stand among theirs.
	hull.node.visible=false
	var reds=[]
	for i in 3:
		# On the open water left of the gate, coming nearer.
		var q=E.off(c,hearth,B.left(out),20.9+4.5*i,out,13.6+.3*(i%2))
		var o=c.boat(q,-B.left(out),{"red":true,"size":1.05,"sail":1.})
		# One man at the oar and one before the mast.
		for seat in [2,0]:c.board(c.actor("guardian",1,q),o,seat)
		reds.append(o)
		E.voyage(c,o,q,E.off(c,hearth,B.left(out),18.2+4.5*i,out,10.2+.3*(i%2)),30.)
	E.gulls(c,h,E.off(c,hearth,B.left(out),-7.,out,6.),(B.left(out)+out*.5).normalized(),18.,9.,3.4,5)
	# The girl sees it first and points. One after another they turn, the whole body,
	# and the mother is on her feet. The smallest still look at the shell.
	alarm(c,reds[1],[[girl,.0,"point"],[joss,.3,"step"],[mother,.35,"stand"],[ferry,.4,""],[kids[4],.3,""],[kids[1],.5,""],[kids[5],.6,""]])
	c.focus(null,0,.0)
	c.card("Seven children are warm by the fire.",["A mother and her seven","The ferryman's daughter"])
	c.cam(E.from_to(c,E.off(c,hearth,B.left(out),-1.,out,-9.2),3.,E.off(c,hearth,B.left(out),1.7,out,.6),.3,{"fov":35,"side":.06}),E.from_to(c,E.off(c,hearth,B.left(out),1.2,out,-9.4),11.,E.off(c,hearth,B.left(out),5.5,out,6.8),.3,{"fov":36,"side":.12}),9.4,"out")
	# The red sails say it before the words do.
	await c.wait(.9)
	await c.next("next_2")
	await c.wait(1.2)

# Row by row: who turns to `what`, how long after the one before, and what he does.
static func alarm(c,what,rows:Array):
	for row in rows:
		if row[1]>.0:await c.wait(row[1])
		if c.dead:return
		var who=row[0]
		var way:Vector2=B.bear(c,who.p,what.p)
		c.look(who,what)
		if row[2]=="step":c.walk(who,B.go(c,who.p,way,.9))
		else:
			c.face(who,way)
			if row[2]!="":c.pose(who,row[2],.6)

# The road of the sun on the water, k times as bright: waves stay visible in it, and
# so do words that lie on it. After the climate has had its say, before the draw.
static func soft_glint(c,k:float)->Dictionary:
	var row={"on":true}
	var world=weakref(c.w)
	var sky=weakref(c.g.climate)
	# The light itself draws a second, broader mirror of the sun on the same water.
	var sun=weakref(c.g.sun)
	var was:float=c.g.sun.light_specular
	c.g.sun.light_specular=was*k*.5
	var call0=func():
		if !row.on and sun.get_ref():sun.get_ref().light_specular=was
		var w=world.get_ref()
		var cl=sky.get_ref()
		if !row.on or !w or !cl or !cl.grade:return
		var key=cl.grade.now.key*cl.grade.now.power
		w.sea_mat.set_shader_parameter("sea_glint",Vector3(key.r,key.g,key.b)*k)
	RenderingServer.frame_pre_draw.connect(call0)
	c.stage.tree_exiting.connect(func():
		row.on=false
		if sun.get_ref():sun.get_ref().light_specular=was
		if RenderingServer.frame_pre_draw.is_connected(call0):RenderingServer.frame_pre_draw.disconnect(call0),CONNECT_ONE_SHOT)
	return row

# On a cut: a weaker lamp at once, redder and hung higher, so that it makes a soft
# round on the ground and no white patch. house: how bright the windows are.
static func dim(c,crab,row,house:float,energy:float,reach:float):
	crab.goal=house
	crab.lit=house
	if row==null:return
	row.target.h=.5
	row.target.now=c.w.spot(crab.p,.5)
	row.energy=energy
	row.now=energy
	row.node.omni_range=reach
	row.node.light_color=Color("ff9a4a")

# The dark right under somebody's feet, on whatever slope he stands.
static func ground(c,who):
	var o=S.node(c,Transform3D.IDENTITY)
	var m=MeshInstance3D.new()
	m.mesh=PlaneMesh.new()
	m.mesh.size=Vector2(1.7,1.3)*who.size
	m.material_override=S.shade_mat(.7)
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.add_child(m)
	S.drive(c,o,func():
		var x:Vector3=c.w.spot(who.p+Vector2(.08,0))-c.w.spot(who.p-Vector2(.08,0))
		var z:Vector3=c.w.spot(who.p+Vector2(0,.08))-c.w.spot(who.p-Vector2(0,.08))
		var y=z.cross(x).normalized()
		if y.dot(c.w.up(who.p))<.0:y=-y
		x=x.slide(y).normalized()
		o.transform=Transform3D(Basis(x,y,x.cross(y)).rotated(y,who.yaw),c.w.spot(who.p,.012)))

static func crab_eye(_c,crab):
	return crab.p

# They turn with it as it walks by, all of them, all the time.
# Who kneels only turns his head.
static func heed(c,crab,who:Array,kneels:Array):
	var at={"now":c.w.spot(crab.p,.1)}
	c.look(who+kneels,at)
	while c.running() and !crab.halt:
		at.now=c.w.spot(crab.p,.1)
		for a in who:
			if !a.moving:c.face(a,crab.p)
		await c.beat

# From which side the lens looks at the fire: as wanted, unless a gate stands
# behind it there. Half a gate over seven children is all anybody would see.
static func aside_gate(c,hearth:Vector2,want:Vector2)->Vector2:
	var best=INF
	var out=want
	for i in 27:
		var dir=want.rotated((i+1)/2*.12*(1. if i%2 else -1.))
		var from=hearth+dir*4.
		var cost=absf(dir.angle_to(want))*.5
		for q in c.g.gates:
			var to:Vector2=q.p-from
			# As wide as the picture, and the width of a gate more.
			var off=absf(to.angle_to(-dir))-atan2(2.,to.length())
			cost+=2.*(1.-smoothstep(.42,.6,off))*(1.-smoothstep(16.,26.,to.length()))
		for q in c.w.occupied:
			var to:Vector2=q[0]-from
			cost+=1.*(1.-smoothstep(.3,.6,absf(to.angle_to(-dir))-atan2(q[1],to.length())))*(1.-smoothstep(12.,18.,to.length()))
		if cost<best:
			best=cost
			out=dir
	if OS.get_cmdline_user_args().has("--test-run"):print("STAGE fire seen from ",out," wanted ",want," cost ",snappedf(best,.01))
	return out

static func follow_crab(c,crab,path:Array):
	for q in path:
		if crab.halt:return
		if !c.running():
			crab.p=q
			continue
		await S.scuttle(c,crab,q,.2,-PI*.5)
