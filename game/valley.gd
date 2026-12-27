extends RefCounted

# Mission 10, The Third Lantern: what stays true from the first door to the
# last lamp. The two brothers walk with us through every beat (caravan slots
# 0 and 1). When the mountain splits, nobody in the valley is an enemy any
# more: truce() is a pure function of the beat, so a load agrees with it.
# Everybody keeps the coat they had on. Rules only, no pictures.
const HZ=40
const TRUCE="v10r"
const COATS=[0,2,1,3]   # cloth of front 0..3: blue, green, red, gold
var owner_ref
var v:
	get:return owner_ref.get_ref()
var g
var w
var since=-1
var cloth_done={}

func _init(mission):
	owner_ref=weakref(mission)
	g=mission.g
	w=g.world
	since=mission.route.find(TRUCE)

func truce():return since>=0 and v.state.phase>=since

# --- the two of them ----------------------------------------------------------

func who(slot):
	var c=v.state.caravan
	var u=g.by_id(c[slot]) if slot<c.size() else null
	return u if u and !u.team and u.hp>.0 else null

func tam():return who(0)
func joss():return who(1)

# form: "woman" or "child" by the story (people.gd).
func fresh(p,slot=-1,form=""):
	var list=v.state.caravan.duplicate()
	v.state.caravan.clear()
	var u=v.guest(p,form=="child",form)
	v.state.caravan.clear()
	if u:
		if slot>=0 and slot<list.size():list[slot]=u.id
		elif list.size()<8:list.append(u.id)
	v.state.caravan.append_array(list)
	return u

func brothers(p):
	if v.state.caravan.is_empty():fresh(p+Vector2(.5,.3))
	elif !tam():fresh(p,0)
	if v.state.caravan.size()<2:fresh(p+Vector2(-.6,.5))
	elif !joss():fresh(p+Vector2(-.6,.5),1)
	return tam()

# Only the brothers go on to the next beat.
func send_on():
	var list=v.state.caravan
	while list.size()>2:list.pop_back()
	for id in v.state.small.duplicate():
		if !g.by_id(id):v.state.small.erase(id)

func stand(u):
	u.anchor=u.p
	u.goal=u.p
	u.index=u.route.size()
	u.order=false

func idle(u):return u.index>=u.route.size()

# Someone who walks with us goes to p, and stays put when already there.
func go(u,p,slack=.9):
	if !u or u.ship or u.transport or u.garrison or u.foe or u.debark>.0 or u.stun>.0 or u.air>.0:return
	if u.p.distance_to(p)<=slack:return
	if !idle(u) and u.goal.distance_to(p)<=maxf(slack,.8):return
	var spot=w.nearest(p,5)
	if spot!=null and u.p.distance_to(spot)>.35:g.order(u,spot)

func beside(u,lead,gap=1.25):
	if u and lead and u.p.distance_to(lead.p)>gap+.5:go(u,lead.p+lead.p.direction_to(u.p)*gap,.8)

# In through a door: gone from the field, nobody hurt.
func indoors(u):g.porter.leave(u,"door")

# --- the truce ------------------------------------------------------------------

func make_peace():
	var turned=0
	for u in g.units.duplicate():
		if u.get("home_team",u.team)!=1 or u.role=="echo":continue
		if u.hero or u.role=="hand" or u.garrison or u.ship or u.drown>.0:
			if !u.ship and u.drown<=.0:indoors(u)
			continue
		g.omens.stop(u)
		u.trance=0
		u.erase("home_team")
		u.team=0
		u.mustered=true
		if !u.has("front") or u.front<2:u.front=2
		u.raid=false
		u.stun=0.
		u.hp=maxf(u.hp,u.max*.5)
		turned+=1
	for u in g.units:
		if u.team==0 and (u.foe or u.pin):
			g.combat.unpin(u)
			g.combat.stop_attack(u)
	for t in g.climate.towers:t.lock=0
	v.state.foes.clear()
	v.state.orders.clear()
	g.tide.rival.s.trains.clear()
	cloth_done.clear()
	v.trace(["the fighting stopped",turned])

func survivors():return g.units.filter(func(u):return !u.team and u.get("mustered",false) and u.has("front") and u.hp>.0)

# Those who are nobody's soldiers now walk to where people are needed.
func gather(p,low,high,test:Callable):
	# Asked every eighth tick only, so the sixteen turns count in eighths.
	var slice=(v.state.clock>>3)%16
	for u in g.units:
		if (u.id&15)!=slice or u.team or !u.get("mustered",false) or !u.has("front") or !test.call(u):continue
		if u.order or !idle(u) or u.ragdoll or u.delay>.0 or u.cast>.0:continue
		var spread=low+(high-low)*sqrt(float((u.id*37)%64)/64.)
		var q=p+Vector2.from_angle(u.id*2.39996)*spread
		if !w.passable(q):
			q=w.nearest(q,5)
			if q==null or q.distance_to(p)>high+.8:continue
		if u.p.distance_to(q)<1.6:continue
		g.order(u,q)

func wear(u,coat):
	var cloth=People.cloth(g,u,coat) if !u.ship and u.debark<=.0 else null
	if !cloth or u.body.material_override==cloth:return
	u.body.material_override=cloth
	g.craft.recolor(u,coat)

func _cloth():
	var b=joss()
	if b:wear(b,0)
	if !truce():return
	for u in g.units:
		if !u.team and u.get("mustered",false) and u.has("front"):wear(u,COATS[u.front])
	for i in range(5,v.state.caravan.size()):
		var u=who(i)
		if u and v.action()=="lava":wear(u,1)

# --- every tick -----------------------------------------------------------------

func step():
	var s=v.state
	if s.end:return
	if truce():
		g.hp=maxf(g.hp,96.)
		s.foes.clear()
	if s.clock%8:return
	for id in s.caravan:
		var u=g.by_id(id)
		if u and !u.foe and u.hp<u.max:u.hp=minf(u.max,u.hp+(.9 if u.hp>30. else .3))
	if s.clock%HZ==0:_cloth()
	var a=tam()
	if !a or !joss():
		if s.clock%(2*HZ)==0:brothers(g.BASE+Vector2(1.8,2.6))
		return
	match v.action():
		"guardian","defend":
			# Beside the hearth, out of the doorways.
			go(a,g.BASE+Vector2(2.6,2.2),1.6)
			beside(joss(),a)
		"front":
			# With Green at the centre. Hurt, he sits down behind the line.
			var rear=w.CROWN+Vector2(-8.6,1.2)
			if a.hp<34.:
				if a.foe:g.combat.unpin(a)
				a.stun=maxf(a.stun,.3)
			else:go(a,rear,2.)
			go(joss(),rear+Vector2(-.4,1.6),1.8)
		"fire","lamps":
			var fire=v.fire_near(g.BASE)
			go(a,(fire if fire!=null else g.BASE+Vector2(1.6,-1.6))+Vector2(1.5,.9),1.1)
			beside(joss(),a)

# --- places ---------------------------------------------------------------------

# Red's last strip of beach and the three places in front of it where the
# sea bed will come up, straight out over the most open water.
func strand():
	var best=null
	var merit=-INF
	for i in 48:
		for r in [6.,8.5,11.,13.5]:
			var p=g.RED+Vector2.from_angle(TAU*i/48.)*r
			if !w.passable(p) or !w.reachable(g.BASE,p) or absf(p.y)>w.span*.25-10.:continue
			for k in 24:
				var out=Vector2.from_angle(TAU*k/24.)
				var wet=0.
				for d in range(1,9):
					if w.altitude(p+out*d*.5)<.05:
						wet=d*.5
						break
				if wet==0.:continue
				var sea=[]
				for j in 3:
					var q=((p+out*(wet+1.7+4.6*j))*2.).round()*.5
					if w.altitude(q)<-.1 and absf(q.x)<w.span*.5-6. and absf(q.y)<w.span*.25-11. and g.fleet.deep.DOMAIN.has_point(Vector2i((q*2).round())):sea.append(q)
				if sea.size()<3 or w.occupied.any(func(b):return sea.any(func(q):return b[0].distance_to(q)<b[1]+3.)):continue
				var room=0
				for a in 12:
					for rr in [2.,4.,5.6]:room+=int(w.passable(p-out*2.4+Vector2.from_angle(TAU*a/12.)*rr))
				var value=room-r*.3-absf(out.angle_to(p-g.RED))*2.
				if value>merit:
					merit=value
					best=[w.nearest(p-out*2.4,4),sea]
	if best==null or best[0]==null:
		var p=v.open_beach(g.RED,0)
		var lane=v.sea_lane(p)
		var out=(lane[1]-lane[0]).normalized()
		best=[p,[p+out*3.5,p+out*8.,p+out*12.5]]
	return best

# --- pictures shared by the beats -------------------------------------------------

# Nothing is drawn without a screen, unless a test asks for the code to run.
var dry=false
func paints():return dry or DisplayServer.get_name()!="headless"

# A small paper light on the ground or in a boat: child 0 light, child 1 paper,
# child 2 the soft air around it, only where it has to be seen from far away.
static var paper_skin:GradientTexture2D
const People=preload("res://people.gd")
var seats={}
func lamp(size,reach,halo=.0):
	var node=Node3D.new()
	node.name="ValleyLamp"
	g.board.add_child(node)
	var light=OmniLight3D.new()
	light.light_color=Color("ffb35a")
	light.omni_range=reach
	light.omni_attenuation=1.2
	light.shadow_enabled=false
	node.add_child(light)
	var bulb=MeshInstance3D.new()
	var paper=CylinderMesh.new()
	paper.top_radius=size*.82
	paper.bottom_radius=size
	paper.height=size*2.5
	paper.radial_segments=8
	paper.rings=2
	bulb.mesh=paper
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	# Paper with the flame low behind it, dark at both rims.
	if !paper_skin:
		var fade=Gradient.new()
		fade.offsets=PackedFloat32Array([.0,.05,.09,.30,.40,.46,.5,1.])
		fade.colors=PackedColorArray([Color(.16,.07,.03),Color(.20,.09,.04),Color(.72,.46,.27),Color(1.,.86,.62),Color(.92,.68,.42),Color(.24,.11,.05),Color(.9,.6,.3),Color(.9,.6,.3)])
		paper_skin=GradientTexture2D.new()
		paper_skin.gradient=fade
		paper_skin.fill_to=Vector2(0.,1.)
		paper_skin.width=4
		paper_skin.height=128
	mat.albedo_texture=paper_skin
	mat.albedo_color=Color(1.75,1.05,.46)
	bulb.material_override=mat
	bulb.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(bulb)
	if halo>.0:
		var air=MeshInstance3D.new()
		var quad=QuadMesh.new()
		quad.size=Vector2.ONE*halo
		air.mesh=quad
		var soft=StandardMaterial3D.new()
		soft.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		soft.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		soft.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
		soft.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
		# Fog on a clear corner would draw the square it sits on.
		soft.disable_fog=true
		soft.depth_draw_mode=BaseMaterial3D.DEPTH_DRAW_DISABLED
		var ramp=Gradient.new()
		# Black before the rim, so the corners of the square add nothing.
		ramp.offsets=PackedFloat32Array([.0,.16,.44,.70,.88,1.])
		ramp.colors=PackedColorArray([Color(1.,.72,.36),Color(.5,.26,.08),Color(.12,.05,.012),Color(.028,.011,.002),Color.BLACK,Color.BLACK])
		var disc=GradientTexture2D.new()
		disc.gradient=ramp
		disc.fill=GradientTexture2D.FILL_RADIAL
		disc.fill_from=Vector2(.5,.5)
		disc.fill_to=Vector2(1.,.5)
		disc.width=96
		disc.height=96
		soft.albedo_texture=disc
		air.material_override=soft
		air.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(air)
	return node

# The last families come in with a lamp at the mast while the beach is held.
# How many depends on the night with the bell.
# The village stands too far from the water for the nearest shore to be found
# by looking round the hearth, so they use the raiders' map of open beaches.
func haven():
	v.open_beach(g.BASE,0)
	var list=v.beaches[g.BASE]
	return v.sea_lane(list[-1] if !list.is_empty() else v.open_beach(g.BASE,3))

func _hulls():return clampi(int(v.state.memory.get("boats8",12))/3,2,4)
func _beside(lane,i,n):return (lane[0]-lane[1]).orthogonal().normalized()*(i-.5*(n-1))*2.3

# Where the family boats of this beat come to lie, as [place, heading]. No red
# boat goes there (arrivals_gate.gd).
func stops(props):
	var list=[]
	if v.page()!="v10b" or !props:return list
	var n=_hulls()
	var lane=haven()
	for i in n:
		var side=_beside(lane,i,n)
		if w.altitude(lane[1]+side)<=-.14:list.append([props.landing(lane[0]+side,lane[1]+side),-(lane[0]-lane[1]).angle()])
	return list

func boats(props):
	if v.page()!="v10b":return
	var n=_hulls()
	var lane=haven()
	var way=lane[0]-lane[1]
	var t=(props.now()-v.state.phase_at)/HZ
	for i in n:
		var k=clampf((t-6.-i*17.)/26.,0.,1.)
		if k<=0.:continue
		var side=_beside(lane,i,n)
		if w.altitude(lane[1]+side)>-.14:continue
		var stop=props.landing(lane[0]+side,lane[1]+side)
		var p=props.course(lane[1]+side,stop,smoothstep(-.08,1.06,k),.07*(1-2*(i%2)))
		var boat=props.show(p,way,false,2.2)
		if boat:_family(boat,i,props.now()*.025)

# Four on the benches and a lamp in the bow, so it is people the beach is
# held for. They hold one seated pose each: no player runs, no skin moves.
# The hull keeps them, only this beat ever shows a blue hull here.
func _family(boat,i,t):
	if !boat.has("family"):
		boat.family=[]
		var sail=g.fleet.art
		sail.prepare()
		for j in 4:
			# A mother, a child and two more on every boat.
			var form=["woman","child","","woman"][(i+j)%4]
			var o=People.figure(g,form,"run")
			boat.node.add_child(o)
			o.scale*=.965+.02*((i+j)%3)
			o.position=Vector3([-.76,.15,.97,.15][j],[.2,.187,.204,.187][j],[.02,.164,-.09,-.164][j])
			o.rotation.y=PI*.5+[.12,-.35,.1,.3][j]
			var anim=o.get_node("AnimationPlayer")
			anim.remove_animation_library("")
			if !seats.has(form):seats[form]=People.clips(g,form).duplicate()
			anim.add_animation_library("",seats[form])
			sail.sit({"model":o,"anim":anim})
			anim.advance(.5)
			anim.seek(fposmod(.4*i+.9*j,anim.current_animation_length),true)
			anim.pause()
			var skin=o.find_children("*","MeshInstance3D",true,false)[0]
			People.paint(g,skin,form if People.has(form) else "guard",0)
			skin.set_instance_shader_parameter("person",fposmod((i*4+j+1)*.61803399,1.))
			boat.family.append(o)
		var light=lamp(.085,3.4)
		light.reparent(boat.node,false)
		light.position=Vector3(1.47,.62,.0)
		light.get_child(0).visible=false
		boat.bow=light
		# The lamp in the bow is the light of this boat now.
		boat.lamp.light_color=Color("ffb35a")
	boat.bow.rotation.z=.05*sin(t*1.9+i)
