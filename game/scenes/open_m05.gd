extends RefCounted
# "You have to bring it back". The only cheerful morning there is.
#   1  0.0  with the gulls over bright water, home
#   2  5.2  her coast in the cold ashes; the lens sinks, and there is the real sea
#   3 10.2  a lamp comes running along the beach, with somebody under it
#   4 16.6  past a palm on the bank: a boat half planked on trestles, the empty water
#           before it, and the rock out there. The order: a skiff, in this cove
# Nobody sails yet. The first skiff of this story is the one the player builds.
const S=preload("res://stagecraft.gd")
const B=preload("res://broll.gd")
const X=preload("res://broll_sd.gd")
const D=preload("res://stage_drawing.gd")
const Paint=preload("res://launch_paint.gd")
const Coast=preload("res://scenes/end_m04.gd")
const STILLS=[1.,4.8,5.6,9.8,11.,15.6,17.,20.,24.]
static func run(c):
	var bay=S.stage_shore(c,c.g.BASE)
	var sea:Vector2=bay.sea
	var side:Vector2=bay.side
	S.clear(c,bay.p,11.)
	c.clear(bay.p,24.,false)
	X.no_towers(c,bay.p,16.)
	# One palm on the lip of the bank, where the beach of this scene cuts the ground away.
	c.clear(bay.p-side*12.77-sea*1.64,1.)
	c.light("day",0,{"spring":.5,"sunset":.30,"exposure":.92})
	c.music("m_open_soft",.55,.8)
	S.place(c,"amb_harbour",.16)
	var berth:Vector2=bay.berth+sea*.75+side*.7
	# Where the carpenter builds: high on the sand, the bow to the water.
	var yard:Vector2=bay.edge-sea*2.2+side*4.7
	var keel:Vector2=(sea+side*.55).normalized()
	var p=bay.crest.lerp(bay.p,.6)-side*.5
	S.Ground.beach(c,[[p,p-sea*4.4-side*1.3,1.],[p-sea*.95+side*.6,p-sea*.95+side*1.7,1.2],[bay.p-side*6.,bay.p,1.6],[yard-keel*1.3,yard+keel*1.3,1.5]])
	var joss=c.actor("brother",0,p,{"face":side-sea*.8})
	var pim=c.actor("child",0,bay.p-side*6.6-sea*.7,{"cloth":Color(.62,.58,.47),"face":side,"size":.178})
	# Small and turned low: one sees who carries it, and who takes it.
	var lamp=c.give(pim,.26)
	lamp.lit=.5
	lamp.flame=.5
	var art=ashes(c,p-sea*.95+side*1.15,c.behind(-sea))
	stocks(c,yard,keel)
	var beam=B.left(keel)
	var crew=[]
	for row in [["person",-.95,.62,{"cloth":Color(.19,.20,.05)}],["woman",.35,.66,{}],["villager",.95,-.64,{}],["person",-.35,-.70,{}]]:
		var q:Vector2=yard+keel*row[1]+beam*row[2]
		row[3].face=yard+keel*row[1]*.8
		crew.append(c.actor(row[0],0,q,row[3]))
	for i in 4:hammer(c,crew[i],i)
	S.stars(c,crew+[joss,pim])
	# 1. In from the sea with the gulls.
	var h=B.hands(c)
	var land=bay.yaw+PI
	B.pass_by(c,h,B.go(c,bay.p,sea,13.),{"dir":-sea,"sign":1.,"seed":0,"secs":5.6},10.,5,2.9)
	c.hand(.3)
	c.focus(null,0,.02)
	c.cam({"p":B.go(c,bay.p,sea,6.5),"yaw":land+.38,"pitch":9,"d":13.,"h":.7,"fov":36},{"p":B.go(c,bay.p,sea,.8),"yaw":land+.08,"pitch":22,"d":15.5,"h":.4},5.2,"linear")
	await c.wait(.7)
	c.say("o5_1")
	await c.wait(4.5)
	# 2. The same coast twice.
	c.pose(joss,"look_down",.1)
	c.look(joss,art.p)
	c.cam({"p":art.p,"yaw":bay.yaw+.62,"pitch":58,"d":6.4,"h":.0,"fov":34},{"p":art.p.lerp(berth,.62),"yaw":bay.yaw+.10,"pitch":14,"d":15.,"h":.5},5.,"inout")
	c.focus(null,0,.02)
	await c.wait(5.)
	# 3. Along the water with her.
	c.look(joss,pim)
	c.pose(joss,"stand",.1)
	c.face(joss,-side)
	c.walk(pim,p-side*.46+sea*.06,true,1.42)
	var low={"p":pim,"yaw":c.behind(side)-.95,"pitch":10,"d":12.5,"h":.6,"fov":34,"side":-.30}
	var front=B.hands(c)
	B.foreground(c,"fern",.9,{"shot":low,"dist":1.7,"angle":.42,"tall":.6,"hands":front})
	c.focus(pim,0,.04)
	c.cam(low,{"yaw":c.behind(side)-.32,"pitch":15,"d":13.6,"side":-.22},6.2,"linear")
	await c.wait(1.9)
	c.say("o5_2")
	await c.until(func():return !pim.moving,3.4)
	c.pose(joss,"kneel",.6)
	c.pose(pim,"offer",.5)
	await c.wait(.5)
	c.poses["keep"]={"la":Vector3(.14,-.93,.34),"lf":Vector3(-.28,-.4,1.),"ra":Vector3(.14,-.93,.34),"rf":Vector3(-.28,-.4,1.)}
	c.also(joss,"keep",.5)
	# The lamp has to be in her new hands before the cut, or it flies after them.
	await S.pass_lamp(c,lamp,joss,.55)
	await c.wait(.3)
	# 4. What is still missing. From the bank, past a tree, over the unfinished boat to the cove.
	art.node.visible=false
	Coast.stand_by(c,joss,bay.edge-sea*.45+side*1.7,bay.edge+sea*6.+side*1.7)
	Coast.stand_by(c,pim,bay.edge-sea*.62+side*1.28,bay.edge+sea*6.+side*1.4)
	c.also(joss,"keep",.0)
	joss.snap_pose()
	# What the drawing promised stands at the edge of the world.
	var ahead=B.go(c,bay.edge+side*2.,(sea+side*.10).normalized(),15.)
	X.no_towers(c,ahead,16.)
	if c.w.altitude(ahead)<-.25:X.tooth(c,ahead,1.15,2.3)
	var gulls=B.hands(c)
	B.pass_by(c,gulls,bay.edge+side*2.,{"dir":sea,"sign":-1.,"seed":0,"secs":9.},8.,3,1.6)
	var mid:Vector2=yard.lerp(bay.edge+side*1.7,.5)
	# In front of the roofs of the village: their tips stood blurred at the lower edge.
	var bank={"p":mid+sea*1.7,"yaw":bay.yaw+.34,"pitch":15,"d":16.7,"h":.4,"fov":37.5,"side":.24}
	var tree=B.hands(c)
	B.foreground(c,"palm",-.9,{"shot":bank,"dist":8.5,"angle":.80,"tall":2.6,"hands":tree})
	c.focus(null,0,.03)
	c.cam(bank,{"p":mid+sea*2.6,"yaw":bay.yaw-.10,"pitch":19,"d":16.8,"fov":40.5,"side":.24},9.4,"linear")
	await c.wait(.3)
	await c.task("v5a")
	await c.wait(1.2)

# A boat that is only begun, on two low trestles: keel, stem, ribs and the lowest
# three planks of each side. They run up to the stem and carry it: without them the
# carved head stood in the air before the ribs. No mast, no sail. The paints are those
# of the game's own skiff under construction (launch_paint.gd).
static func stocks(c,q:Vector2,keel:Vector2):
	var o=S.node(c,S.at(c,q,-keel.angle(),.27))
	var art=c.g.climate.draw_asset("skiff",q,1.,.0,false,.098)
	art.reparent(o,false)
	art.transform=Transform3D(Basis.IDENTITY.scaled(Vector3(1.94,1.71,2.5)),Vector3.ZERO)
	var skin=art.get_child(0)
	skin.set_instance_shader_parameter("reef",.0)
	Paint.boot(c.g)
	var plain=skin.material_override
	var paint=Paint.coat("hull",plain)
	skin.mesh=Paint.hull_mesh
	skin.material_override=paint
	# A number of planks in between leaves one of them on its way: here every plank is
	# home, and those above the third are left out.
	var few=Shader.new()
	few.code=paint.shader.code.replace("if(t<=0.)hidden_away=1.;","if(t<=0.||(kind<.5&&number>17.5))hidden_away=1.;")
	paint.shader=few
	for row in [["keel",1.01],["stem",1.],["planks",99.],["seats",.0],["rail",.0],["gear",.0],["stay",.0],["swing",1.17],["fan",.0],["haul",.0]]:paint.set_shader_parameter(row[0],row[1])
	if skin.get_child_count():skin.get_child(0).visible=false
	var bones=null
	if c.g.craft.meshes.has("keel_ribs") and c.g.craft.meshes.has("slipway0"):
		var dyes=c.g.craft.meshes.slipway0.get_meta("paints")[0]
		var ribs=c.g.craft.spawn(skin,"keel_ribs")
		bones=Paint.coat("ribs",dyes)
		ribs.material_override=bones
		bones.set_shader_parameter("raised",3.)
	S.drive(c,o,func():
		paint.set_shader_parameter("climate",plain.get_shader_parameter("climate"))
		paint.set_shader_parameter("time",plain.get_shader_parameter("time"))
		if bones:bones.set_shader_parameter("climate",plain.get_shader_parameter("climate")))
	for x in [-.8,.8]:S.trestle(c,q+keel*x,c.dir_yaw(keel)+PI*.5,.17,.06)
	S.shadow(c,q,c.dir_yaw(keel),Vector2(1.1,3.2),.3)

# Everybody has a beat and a job of their own.
static func hammer(c,who,i:int):
	await c.wait(.23*i+.1)
	while c.running():
		c.pose(who,["bow","offer","kneel","raise"][i],.45+.07*i)
		await c.wait(.9+.31*i)
		c.pose(who,["offer","hold","kneel_offer","offer"][i],.38+.06*i)
		await c.wait(.7+.23*((i*3)%4))

# Pim's picture from the night before (scenes/end_m04.gd), smaller, and cold.
static func ashes(c,p:Vector2,yaw:float)->Dictionary:
	var lines=[]
	for row in Coast.BEACH+Coast.TOOTH+Coast.SHORE+Coast.BOAT+Coast.SEA:lines.append({"pts":row.pts.map(func(q):return q*.62),"w":row.get("w",1.)})
	var art=D.lay(c,p,yaw,lines,{"half":Vector2(1.02,.60),"width":.036,"seed":3.})
	art.lights.clear()
	art.air.clear()
	art.gain=.0
	art.drawn=1.06
	S.flatten(c,p,yaw,Vector2(2.2,1.4))
	return art
