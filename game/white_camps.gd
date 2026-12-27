extends RefCounted

# Mission 4, what stays in the picture from one beat to the next: the shirt
# and the scarf on the ridge, three smokes, prints in the snow, what the boy
# dropped, and the lamps somebody at Reach puts out along the last of the
# road. Rules live in kinds/smokes, tracks, firewalk and supper. Nothing here
# decides anything, and nothing here vanishes when a beat ends.
const Tale=preload("res://mission_4.gd")
const HZ=40
const LAMPS=6
const BETWEEN=44       # ticks from one lamp to the next
var owner_ref
var v:
	get:return owner_ref.get_ref()
var g
var w
var flag
var smoke=[]
var fume=[0.,0.,0.]
var laid={}
var ember
var glow=0.
var coals
var lamps=[]

func _init(mission):
	owner_ref=weakref(mission)
	g=mission.g
	w=g.world

static func of(v0):
	if !v0.has_meta("camps"):v0.set_meta("camps",load("res://white_camps.gd").new(v0))
	return v0.get_meta("camps")

# Once per name, and there until the mission ends.
func lay(id,make:Callable):
	if !laid.has(id):laid[id]=make.call()

func at(id):return v.route.find(id)

func render(dt):
	_ridge()
	_hearths()
	_smokes(dt)
	_ember(dt)
	_road()
	_children()

# The ending sets its own lights on this beach.
func bow():
	if g.get("cinema") and g.cinema.active():
		for o in lamps:o.node.visible=false

func _ridge():
	if !flag:
		flag=Tale.shirt(v,Tale.pole(v))
		lay("watch",func():return Tale.prints(v,Tale.vigil(v),"foot",0.,.3))
	for shade in flag.get_meta("shades"):
		shade.set_shader_parameter("now",g.elapsed)
		shade.set_shader_parameter("night",g.climate.state.x)
		shade.set_shader_parameter("flour",clampf(g.climate.state.z*.8,0.,.75))

# A family's fire goes out with their smoke, and nobody leaves one burning
# behind them. "wet" is what the climate calls a fire that is out.
func _hearths():
	if v.state.phase<at("v4s"):return
	var job=v.scene_job() if v.page()=="v4s" else null
	for i in 3:
		var pit=Tale.hearth(v,i)
		if !pit:continue
		var out=v.state.phase>at("v4s") and (i<2 or v.state.phase>at("v4k"))
		if job:out=job._fire(i).done>0
		if out:pit.wet=1.
		elif pit.get("wet",0.)>0. and pit.wet<=1.:pit.wet=0.

func _smokes(dt):
	var job=v.scene_job() if v.page()=="v4s" else null
	if smoke.is_empty():
		if v.state.phase<at("v4s") or v.state.phase>at("v4k"):return
		for i in 3:
			var pit=Tale.hearth(v,i)
			var node=Tale.prop(v,pit.p if pit else v.locate("camp%d"%i))
			var plume=g.climate.cloud(4,3,node,1.)
			# Above the flames, where the fire's own thin smoke ends.
			plume.position.y=.75
			smoke.append(plume)
			fume[i]=0.
	for i in 3:
		var want=0.
		if i==2 and v.page()=="v4k":want=.45
		if job and job._fire(i).done==0:want=.3+.7*(1. if job.met(i) else job.left(i))*job.dip(i)
		fume[i]=move_toward(fume[i],want,dt*.3)
		var k=fume[i]
		smoke[i].visible=k>.01
		smoke[i].set_instance_shader_parameter("density",1.1*k)
		smoke[i].scale=Vector3(.7+.9*k,1.2+1.9*k,.7+.9*k)

# The two of them wear what one grandmother knitted: red wool, like the mitten
# and the scarf on the pole. It is how you find them on a white hill. A child
# in a cap keeps a rig of its own, so the crowd must have copied its people
# from bare heads first.
var capped={}
func _children():
	if !g.crowd or !g.crowd.banks[0]:return
	# state.small holds the net maker's girl first, then Pim, then Jory.
	for id in v.state.small.slice(1,3):
		var u=g.by_id(id)
		if u and !u.ragdoll and is_instance_valid(u.model) and !is_instance_valid(capped.get(id)):capped[id]=Tale.cap(g,u)

func _ember(dt):
	var job=v.scene_job() if v.page()=="v4k" else null
	if !ember:
		if !job:return
		ember=OmniLight3D.new()
		ember.light_color=Color("ff6a2c")
		ember.omni_range=2.6
		ember.shadow_enabled=false
		g.board.add_child(ember)
		coals=Tale.coals(g)
		g.board.add_child(coals)
	if job:
		var p=job.site()+Vector2(.5,.35)
		ember.position=w.up(p)*(w.R+w.altitude(p)+.34)
		coals.set_meta("at",p)
		coals.transform=Transform3D(w.frame(p),w.up(p)*(w.R+w.altitude(p)+.02))
	glow=move_toward(glow,1. if job else 0.,dt*.8)
	ember.visible=glow>.01
	coals.visible=glow>.01
	var beat=1.+.2*sin(g.elapsed*2.3)+.1*sin(g.elapsed*5.1)
	ember.light_energy=glow*1.75*beat
	coals.get_meta("heat").emission_energy_multiplier=glow*2.2*beat
	coals.get_meta("flame").scale=Vector3.ONE*maxf(.001,.90*glow*(.92+.08*beat))

# --- the lamps --------------------------------------------------------------------
# They are lit from the fire at Reach outward, one after another.
func _road():
	var began=v.state.aux.get("lamps",0) if v.page()=="v4l" else (1 if v.state.phase>at("v4l") else 0)
	if began==0:return
	if lamps.is_empty():
		for p in Tale.lamp_spots(v,LAMPS):lamps.append(_lamp(p))
	var t=float(v.state.clock-began)+minf(1.,g.step_bank/.025)
	var dark=clampf(g.climate.state.x*1.5,.18,1.)
	for i in lamps.size():
		var k=1. if v.page()!="v4l" else smoothstep(0.,22.,t-i*BETWEEN)
		var o=lamps[i]
		o.node.visible=k>.0
		if k<=.0:continue
		# Set down in the snow first, lit a moment later.
		var lit=1. if v.page()!="v4l" else smoothstep(14.,40.,t-i*BETWEEN)
		o.node.scale=Vector3.ONE*1.1*(.7+.3*k)
		var beat=.93+.05*sin(g.elapsed*7.+i*2.3)+.03*sin(g.elapsed*13.7+i)
		o.light.light_energy=lit*dark*3.*beat
		# By day a small flame behind the horn, after dark the whole lamp.
		Tale.Art.light(o.glass,lit*(.12+.95*smoothstep(.25,.7,dark))*beat)

# The post with its arm along x. Returns where the lantern hangs from.
var hook
func _post(node):
	var art=Tale.Art.weather(g,Tale.Kit.model(g,"lamp_post",1,1.2,-.05),"lamp_post",.13)
	# The arm of the model points along z. Its far end belongs over the
	# lantern, and the lowest point out there is what that hangs on.
	art.rotation.y=PI*.5-.08
	var box=art.transform*(art.get_child(0).transform*art.get_child(0).get_aabb())
	art.position.x=.27-box.end.x
	node.add_child(art)
	if hook==null:
		var low=Tale.Kit.span(art,Vector2(.25,0),.07,.75,1.2)
		hook=Vector3(.25,low.x+.02 if low!=null else 1.045,0)
	return hook

func _lamp(p):
	var root=Tale.prop(v,p,p.angle_to_point(v.locate("reach"))*-1.)
	var node=Node3D.new()
	root.add_child(node)
	Tale.Art.open_view(w,p,.75,2.6)
	Tale.Art.open_view(w,p,.25,1.3,true)
	var hang=_post(node)
	var glass=Tale.Art.lantern(g,node,hang,.29)
	var light=OmniLight3D.new()
	light.light_color=Color("ffab52")
	light.omni_range=3.6
	light.omni_attenuation=1.2
	light.shadow_enabled=false
	light.position=hang-Vector3(-.10,.18,0)
	node.add_child(light)
	return {"node":node,"light":light,"glass":glass}
