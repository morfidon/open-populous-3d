extends RefCounted

# Mission 9, The Stone Oracle. What its kinds share: the way a road is
# measured, the man with the lamp, the mist in the gorge and the smoke after
# the battle. Facts stay in mission.state. Everything here is a picture or a
# pure function of the map.
const HZ=40
const Looks=preload("res://looks.gd")
const MIST=Color("b9c6d3")
const COOL=Color("9fb0c2")
const SMOKE=Color("8d7c6d")
# song_fog: blue in the distance, straw-coloured where the lantern hangs.
const FAR=Color("8ea4bf")
const WARM=Color("cdb595")

# A path from a to b that begins at a. World paths leave the first step out.
static func road(w,a,b):
	var from=w.nearest(a,10)
	var end=w.nearest(b,10)
	if from==null or end==null:return PackedVector2Array([a])
	var line=PackedVector2Array([from])
	line.append_array(w.path(from,end))
	return line

static func measure(line):
	var total=0.
	for i in range(1,line.size()):total+=line[i-1].distance_to(line[i])
	return total

static func along(line,d):
	for i in range(1,line.size()):
		var step=line[i-1].distance_to(line[i])
		if d<=step:return line[i-1].move_toward(line[i],maxf(0.,d))
		d-=step
	return line[-1] if line.size() else Vector2.ZERO

# Whoever walks with us may be hurt but not killed. Out of reach of a blade
# they get their breath back.
static func tend(u):
	if u.hp>2. and !u.foe:u.hp=minf(u.max,u.hp+.3)

static func halt(u):
	if u.index<u.route.size():u.index=u.route.size()
	u.goal=u.p
	u.anchor=u.p
	u.order=false

static func walk(g,u,p,slack=.7):
	if u.stun>.1 or u.drown>.0:return
	if u.p.distance_to(p)>slack and (u.index>=u.route.size() or u.goal.distance_to(p)>1.3):g.order(u,p)

# --- the lamp ------------------------------------------------------------------
# A paper lamp carried at hip height, two and one: it never quite goes out.
static func make_lamp(g):
	var light=OmniLight3D.new()
	light.name="TamsLamp"
	light.light_color=Color("ffb257")
	light.omni_range=4.6
	light.omni_attenuation=1.15
	light.shadow_enabled=false
	g.board.add_child(light)
	var shell=MultiMeshInstance3D.new()
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	mm.mesh=preload("res://sky_lanterns.gd").geometry()
	mm.instance_count=1
	shell.multimesh=mm
	shell.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shell.custom_aabb=AABB(-Vector3.ONE*(g.world.R+30.),Vector3.ONE*(g.world.R+30.)*2.)
	g.board.add_child(shell)
	return [light,shell]

static func hold_lamp(g,pair,u,on=true):
	var show=on and u!=null and u.hp>0.
	pair[0].visible=show
	pair[1].visible=show
	if !show:return
	var w=g.world
	var up=w.up(u.p)
	var base=w.R+w.altitude(u.p)
	var side=w.frame(u.p).rotated(up,u.yaw)
	# Seen from higher up it is a little larger, or nobody would find him.
	var size0=.36*clampf(g.distance/15.,1.,1.75)
	var at=up*(base+.28+.5*size0)+side.x*(.2+.17*size0)
	var heat=.9+.07*sin(g.elapsed*8.3)+.05*sin(g.elapsed*13.9)
	pair[0].position=at+up*.12
	pair[0].light_energy=2.3*heat
	pair[1].multimesh.set_instance_transform(0,Transform3D(side.scaled(Vector3.ONE*size0),at))
	pair[1].multimesh.set_instance_custom_data(0,Color(g.elapsed,.9,1.,heat))

# --- mist and smoke -----------------------------------------------------------
# The ground a few steps around the middle of the view stays clear, the rest
# goes. Set every frame after the weather, and handed back by lift().
static func veil(g,amount,tint,reach=15.,thick=.93,start=.80,curve=.85,sky=.7):
	if DisplayServer.get_name()=="headless" or !g.sky:return
	var amb=g.sky.environment
	# The mist lies in the valley: from out in space there is none of it, and the
	# sky keeps its stars (fog_sky_affect greys the sky however thin the fog is).
	var near=1.-smoothstep(30.,60.,g.distance)
	if amount*near<=.004:
		lift(g)
		return
	amb.fog_enabled=true
	amb.fog_mode=Environment.FOG_MODE_DEPTH
	amb.fog_depth_begin=g.distance*start
	amb.fog_depth_end=g.distance+reach
	amb.fog_depth_curve=curve
	amb.fog_density=thick*amount*near
	amb.fog_light_color=tint
	amb.fog_sky_affect=sky*amount*near

# The mist of the gorge. snow_rings: thinner, and cool enough to tell a ridge from the sky.
# song_fog: everything as near as the people is clear, each ridge behind it a step
# paler. toward (0..1): how squarely we look at the light in the fog.
static func mist(g,amount,toward=0.):
	if Looks.on("song_fog"):veil(g,amount,FAR.lerp(WARM,.45*toward),19.,.95,.95,1.1,.6)
	elif Looks.on("snow_rings"):veil(g,amount,COOL,15.,.76,.92)
	else:veil(g,amount,MIST)

static func lift(g):
	if DisplayServer.get_name()=="headless" or !g.sky:return
	var amb=g.sky.environment
	if amb.fog_mode!=Environment.FOG_MODE_EXPONENTIAL:amb.fog_mode=Environment.FOG_MODE_EXPONENTIAL

# The light in the fog where he is: a wide soft haze, a small heart and a glow on
# the snow. Two cards and one lamp without a shadow.
static func make_glow(g):
	var list=[]
	for i in 2:
		var card=MeshInstance3D.new()
		card.name="SongHaze" if i==0 else "SongHeart"
		card.mesh=QuadMesh.new()
		card.material_override=glow_skin(i)
		card.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		card.visible=false
		g.board.add_child(card)
		list.append(card)
	var light=OmniLight3D.new()
	light.name="SongLight"
	light.light_color=Color("ffb257")
	light.omni_range=6.5
	light.omni_attenuation=1.2
	light.shadow_enabled=false
	light.visible=false
	g.board.add_child(light)
	list.append(light)
	return list

static func glow_skin(i):
	var skin=StandardMaterial3D.new()
	skin.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	skin.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	skin.blend_mode=BaseMaterial3D.BLEND_MODE_ADD if i else BaseMaterial3D.BLEND_MODE_MIX
	skin.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	skin.billboard_keep_scale=true
	skin.disable_fog=true
	var fade=Gradient.new()
	fade.offsets=PackedFloat32Array([0.,.22,.5,.78,1.])
	fade.colors=PackedColorArray([Color(1,1,1,1),Color(1,1,1,.62),Color(1,1,1,.24),Color(1,1,1,.055),Color(1,1,1,0)])
	var disc=GradientTexture2D.new()
	disc.gradient=fade
	disc.fill=GradientTexture2D.FILL_RADIAL
	disc.fill_from=Vector2(.5,.5)
	disc.fill_to=Vector2(1.,.5)
	disc.width=128
	disc.height=128
	skin.albedo_texture=disc
	return skin

# level 0..1: how bright. closer 0..1: how near our people are.
static func hold_glow(g,list,p,level,closer):
	var show=level>.004 and p!=null
	for n in list:n.visible=show
	if !show:return
	var w=g.world
	var up=w.up(p)
	var at=up*(w.R+w.altitude(p)+1.1)
	var eye=g.cam.global_position
	var far=eye.distance_to(at)
	var toward=(eye-at).normalized()
	var beat=.94+.04*sin(g.elapsed*2.1)+.02*sin(g.elapsed*7.7)
	# From far off it is still a light and never a dot, but no cloud over space.
	var size0=maxf(lerpf(6.5,9.5,closer),minf(far,60.)*.24)
	list[0].position=at+toward*minf(2.2,far*.3)
	list[0].scale=Vector3.ONE*size0
	list[0].material_override.albedo_color=Color(1.,.70,.36,lerpf(.50,.72,closer)*level*beat)
	list[1].position=at+toward*minf(2.4,far*.3)
	list[1].scale=Vector3.ONE*size0*.24
	list[1].material_override.albedo_color=Color(1.,.66,.26,lerpf(.6,.95,closer)*level*beat)
	list[2].position=at+up*.4
	list[2].light_energy=lerpf(1.6,3.2,closer)*level*beat

# A beat is over: whoever is left of its raiders goes back to the red village.
# Forgotten ones used to walk to our empty home and burn the hearth down.
static func disband(v):
	var row=v.front._row()
	var orders=row.get("orders",{})
	for uid in orders.keys():
		if orders[uid].army<0:v.front._retire(row,uid)

# The sign over his head. mark: the kind's own variable, made on first use.
static func sign(kind,mark,dt,u,walkers=[]):
	if !mark:
		mark=preload("res://kinds/lamp_mark.gd").new(kind)
		kind.g.hud.add_child(mark)
		kind.nodes.append(mark)
	mark.step(dt,u,walkers)
	return mark
