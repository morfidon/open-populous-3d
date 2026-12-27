extends Node3D
# Weather a storm scene can direct: lightning that lights everything for a few
# frames and thunder that comes after it, driving rain, the inside of a cloud,
# burning stones, thrown water. Lies on c.stage and leaves with the scene.
#   var kit=Kit.open(c); kit.rain=1.; kit.strike(Vector2 p,{"far":true})
const Fire=preload("res://spells/skyfire_look.gd")
const S=preload("res://stagecraft.gd")
var c
var w
var g
var rain=.0
var blow=Vector2(1.,.1)
var flash=.0
var flash_from=Vector3.UP
var bright=1.
var clouds=.0
var rush=.0
var sea=null
var low_sun=null       # {"dir":Vector2 toward the sun,"climb":height, "color", "energy"}
var lamp:DirectionalLight3D
var drops:ShaderMaterial
var veil:ShaderMaterial
var drops_node
var veil_node
var disc_node
var disc:ShaderMaterial
var strokes=[]
var birds=[]

static func open(c0):
	var k=load("res://storm_kit.gd").new()
	k.c=c0
	k.w=c0.w
	k.g=c0.g
	c0.stage.add_child(k)
	return k

# What the bolt of the game asks of a kit.
func at(q:Vector2,h=.0)->Vector3:return w.spot(q,h)
func knob(_id:String,value:float)->float:return value
func grain():return preload("res://storm_art.gd").noise_map

func _ready():
	lamp=DirectionalLight3D.new()
	lamp.light_color=Color(.72,.83,1.)
	lamp.light_energy=.0
	lamp.light_specular=.6
	lamp.shadow_enabled=false
	add_child(lamp)
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	var quad=QuadMesh.new()
	quad.size=Vector2.ONE
	mm.mesh=quad
	mm.instance_count=2600
	for i in mm.instance_count:
		mm.set_instance_transform(i,Transform3D.IDENTITY)
		mm.set_instance_custom_data(i,Color(c.rng.randf(),c.rng.randf(),c.rng.randf(),c.rng.randf()))
	drops_node=MultiMeshInstance3D.new()
	drops_node.multimesh=mm
	drops=S.shade("res://storm_rain.gdshader")
	_loose(drops_node,drops)
	veil_node=MeshInstance3D.new()
	veil_node.mesh=quad
	veil=S.shade("res://storm_cloud.gdshader",{"currents":w.sea_mat.get_shader_parameter("currents")})
	veil.render_priority=100
	_loose(veil_node,veil)
	disc_node=MeshInstance3D.new()
	disc_node.mesh=quad
	disc=S.shade("res://storm_sun.gdshader")
	disc.render_priority=-20
	_loose(disc_node,disc)
	disc_node.visible=false
	RenderingServer.frame_pre_draw.connect(last_word)

func _exit_tree():
	if RenderingServer.frame_pre_draw.is_connected(last_word):RenderingServer.frame_pre_draw.disconnect(last_word)

func _loose(o,mat):
	o.material_override=mat
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.custom_aabb=AABB(-Vector3.ONE*(w.R+60.),Vector3.ONE*(w.R+60.)*2.)
	add_child(o)

# After cinema and climate have set the air for this frame, before it is drawn.
func last_word():
	if c==null or c.dead or !is_instance_valid(g.cam):return
	flash=.0
	for i in range(strokes.size()-1,-1,-1):
		var q=strokes[i]
		var a=c.t-q.t0
		# Stroke, dark, return stroke, then it dies away.
		var v=exp(-a*15.)+(exp(-(a-.16)*7.)*.85 if a>.16 else .0)+(exp(-(a-.34)*12.)*.4 if a>.34 else .0)
		if a>1.3:
			strokes.remove_at(i)
			continue
		if v*q.power>flash:
			flash=v*q.power
			flash_from=q.from
	var eye:Vector3=g.cam.position
	lamp.light_energy=1.25*flash
	if flash>.002:
		var up=eye.normalized()
		lamp.look_at_from_position(flash_from*3.,Vector3.ZERO,up if absf(flash_from.dot(up))<.98 else Vector3.RIGHT)
	var env=g.sky.environment
	env.tonemap_exposure*=1.+.30*minf(flash,1.2)
	env.ambient_light_energy+=.55*minf(flash,1.2)*bright
	var here=w.coords(eye)
	drops_node.visible=rain>.01
	if rain>.01:
		drops.set_shader_parameter("sky_frame",w.frame(here))
		drops.set_shader_parameter("fall",Vector3(blow.x*5.5,-12.,blow.y*5.5))
		drops.set_shader_parameter("clock",c.t)
		drops.set_shader_parameter("amount",rain)
		drops.set_shader_parameter("flash",flash)
	veil_node.visible=clouds>.004
	if clouds>.004:
		veil.set_shader_parameter("amount",clouds)
		veil.set_shader_parameter("rush",rush)
		veil.set_shader_parameter("flash",flash)
	if sea and is_instance_valid(sea):
		sea.flash=minf(flash,1.3)
		sea.flash_from=flash_from
	disc_node.visible=low_sun!=null and low_sun.get("disc",.0)>.01
	if low_sun!=null:_sun(here)

func _sun(here:Vector2):
	var f:Basis=w.frame(low_sun.get("at",here))
	var d:Vector2=low_sun.dir.normalized()
	var star=(f.x*d.x+f.z*d.y+f.y*float(low_sun.climb)).normalized()
	# share below 1: on its way back to where the climate has it.
	var share:float=low_sun.get("share",1.)
	if share<1.:star=g.sun.global_basis.z.normalized().slerp(star,maxf(.0,share))
	g.sun.look_at(-star,Vector3.UP if absf(star.y)<.98 else Vector3.RIGHT)
	if low_sun.has("color"):g.sun.light_color=g.sun.light_color.lerp(low_sun.color,share)
	if low_sun.has("energy"):g.sun.light_energy=lerpf(g.sun.light_energy,low_sun.energy,share)
	if disc_node.visible:
		# The drawn sun stands as many degrees over the edge of the sea as the shot asks
		# for: from a small round world that edge lies well below the level of the lens.
		var eye:Vector3=g.get_viewport().get_camera_3d().global_position
		var up=eye.normalized()
		var flat=(star-up*star.dot(up)).normalized()
		var e=float(low_sun.get("over",.08))-acos(clampf(w.R/eye.length(),-1.,1.))
		disc.set_shader_parameter("toward",flat*cos(e)+up*sin(e))
		disc.set_shader_parameter("gain",float(low_sun.disc))
	g.sky.environment.sky.sky_material.set_shader_parameter("disc",star)
	w.sea_mat.set_shader_parameter("sunlight",star)
	w.sea_mat.set_shader_parameter("turf_sun",star)

# more: top (how high it begins), power, thunder (seconds later), gain, h, bolt=false for a glow in the cloud only
func strike(p:Vector2,more:Dictionary={}):
	if c.dead or c.fast:return
	var top:float=more.get("top",13.5)
	strokes.append({"t0":c.t,"power":more.get("power",1.),"from":(w.up(p)*(w.R+top*.8)-w.up(more.get("lit",c.view.p))*(w.R-2.)).normalized()})
	thunder(more.get("thunder",.45),more.get("near",true),more.get("gain",.8))
	if !more.get("bolt",true):return
	var o=Fire.build(self,p,more.get("h",.0),top)
	if more.has("wide"):o.scale_object_local(Vector3(more.wide,1.,more.wide))
	var t0=c.t
	while c.running() and is_instance_valid(o) and c.t<t0+.62:
		var a=c.t-t0
		var second=exp(-pow((a-.17)*30.,2.))*.85+(exp(-(a-.17)*10.)*.6 if a>.17 else .0)
		var core=minf(1.,exp(-a*22.)+second)
		o.set_instance_shader_parameter("beat",Vector4(1.1,core,minf(1.3,core*1.1+.35*exp(-a*7.)),.3+floorf(a*24.)*.17))
		await c.beat
	if is_instance_valid(o):o.queue_free()

func thunder(late:float,near:bool,gain:float):
	if late>.0:await c.wait(late)
	if c.running():c.sound("storm_near1" if near else "storm_far1",null,gain)

# To clouds=`to` in some seconds, flying through them all the while.
func part(from:float,to:float,secs:float,fly:float=1.):
	var t0=c.t
	var r0=rush
	while c.running() and c.t<t0+secs:
		var k=(c.t-t0)/secs
		clouds=lerpf(from,to,k*k*(3.-2.*k))
		rush=r0+fly*k
		await c.beat
	clouds=to

func stone(from:Vector3,to:Vector2,high:float,secs:float,size:float=.2,splash:float=1.6):
	if c.dead or c.fast:return
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 49:
		for x in [.0,1.]:
			st.set_uv(Vector2(x,i/48.))
			st.add_vertex(Vector3.ZERO)
	var o=MeshInstance3D.new()
	o.mesh=st.commit()
	var m=S.shade("res://storm_stone.gdshader",{"from":from,"to":w.up(to)*w.R,"high":high,"size":size,"seed":c.rng.randf(),"currents":w.sea_mat.get_shader_parameter("currents")})
	m.render_priority=3
	_loose(o,m)
	var t0=c.t
	var done=false
	while c.running() and c.t<t0+secs*1.36:
		var k=(c.t-t0)/secs
		m.set_shader_parameter("age",k)
		if k>=1. and !done:
			done=true
			spray(w.up(to)*(w.R+.25),Vector2.ZERO,splash,.9,90)
			c.sound("tv_splash%d"%(1+int(c.t*7.)%3),to,.5)
		await c.beat
	if is_instance_valid(o):o.queue_free()

# n drops thrown up at a point of the sea; `dir` is where the wind takes them.
func spray(at0:Vector3,dir:Vector2=Vector2.ZERO,power:float=1.,wide:float=1.,n:int=46):
	if c.dead or c.fast:return
	var q=w.coords(at0)
	var f:Basis=w.frame(q)
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	var quad=QuadMesh.new()
	quad.size=Vector2.ONE
	mm.mesh=quad
	mm.instance_count=n
	for i in n:
		mm.set_instance_transform(i,Transform3D.IDENTITY)
		mm.set_instance_custom_data(i,Color(c.rng.randf(),c.rng.randf(),c.rng.randf(),c.rng.randf()))
	var o=MultiMeshInstance3D.new()
	o.multimesh=mm
	var m=S.shade("res://storm_spray.gdshader",{"power":power,"wide":wide,"blow":(f.x*dir.x+f.z*dir.y)*4.})
	m.render_priority=2
	_loose(o,m)
	o.transform=Transform3D(f,at0)
	var t0=c.t
	while c.running() and is_instance_valid(o) and c.t<t0+1.9:
		m.set_shader_parameter("age",c.t-t0)
		m.set_shader_parameter("bright",(.34+.5*(1.-c.mood[0])+flash*.9)*c.expose)
		await c.beat
	if is_instance_valid(o):o.queue_free()

# One gull (the game's own) from one place in the air to another.
func bird(from:Vector3,to:Vector3,secs:float,size:float=1.5,seed0:float=.0,bend:float=.8):
	if c.dead or c.fast:return
	var life=preload("res://flightlife.gd")
	if !life.models[0]:life.models[0]=life.Bird.new().assemble(false)
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.use_custom_data=true
	mm.mesh=life.models[0]
	mm.instance_count=1
	var o=MultiMeshInstance3D.new()
	o.multimesh=mm
	var m=ShaderMaterial.new()
	m.shader=life.Plumage
	m.set_shader_parameter("macaw",false)
	_loose(o,m)
	var t0=c.t
	while c.running() and is_instance_valid(o) and c.t<t0+secs:
		var a=c.t-t0
		var k=a/secs
		var way=func(s):return from.lerp(to,s)+from.normalized()*bend*sin(s*PI*1.5)
		var spot0:Vector3=way.call(k)
		var z:Vector3=(way.call(k+.02)-way.call(k-.02)).normalized()
		var x=spot0.normalized().cross(z).normalized()
		var beat=a*11.+seed0
		var strokes=smoothstep(-.2,.5,sin(a*.9+seed0))
		mm.set_instance_transform(0,Transform3D(Basis(x,z.cross(x).normalized(),z).rotated(z,.16*sin(a*.8+seed0)).scaled(Vector3.ONE*size),spot0+spot0.normalized()*.03*sin(beat)))
		mm.set_instance_custom_data(0,Color(fposmod(beat,TAU),.06+.7*strokes,.0,.4))
		mm.set_instance_color(0,Color(1,1,1,smoothstep(.0,.06,k)*(1.-smoothstep(.95,1.,k))))
		await c.beat
	if is_instance_valid(o):o.queue_free()

# n places on land with nothing but sky above them: no crown, roof or tower within
# `gap` metres. Lanterns start only from such places.
static func open_spots(c0,p:Vector2,r:float,n:int,gap:float=1.5,seed0:int=3)->Array:
	var dice=RandomNumberGenerator.new()
	dice.seed=seed0
	var near=[]
	for o in c0.w.props+c0.g.climate.woods:
		if o.p.distance_to(p)<r+4. and !o.get("small",false):near.append(o.p)
	for q in c0.w.occupied:
		if q[0].distance_to(p)<r+4.:near.append(q[0])
	var out=[]
	for turn in 900:
		if out.size()>=n:break
		var q=p+Vector2.from_angle(dice.randf()*TAU)*r*sqrt(dice.randf())
		if c0.w.altitude(q)<.12 or near.any(func(o):return o.distance_squared_to(q)<gap*gap) or out.any(func(o):return o.distance_squared_to(q)<.8):continue
		out.append(q)
	return out

# The turning light on top of a beacon: two fans of lit haze and a real light with them.
func beam(p:Vector2,h:float,from:float,speed:float,long:float=24.)->ShaderMaterial:
	var pivot=Node3D.new()
	add_child(pivot)
	var m=S.shade("res://storm_beam.gdshader",{"gain":1.25,"currents":w.sea_mat.get_shader_parameter("currents")})
	m.render_priority=3
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for turn in 3:
		var a=turn*PI/3.
		var side=Vector3(0,sin(a),cos(a))
		for v in [[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]]:
			st.set_uv(Vector2(v[0],v[1]))
			st.add_vertex(Vector3(long*v[0],.0,.0)+side*(v[1]*2.-1.)*(.12+2.1*v[0]))
	var o=MeshInstance3D.new()
	o.mesh=st.commit()
	o.material_override=m
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pivot.add_child(o)
	var real=SpotLight3D.new()
	real.light_color=Color(1.,.72,.38)
	real.light_energy=7.
	real.spot_range=long
	real.spot_angle=9.
	real.shadow_enabled=false
	pivot.add_child(real)
	real.rotation=Vector3(-.16,-PI*.5,.0)
	var core=OmniLight3D.new()
	core.light_color=Color(1.,.66,.30)
	core.light_energy=2.6
	core.omni_range=5.
	pivot.add_child(core)
	var t0=c.t
	S.drive(c,pivot,func():
		var f:Basis=w.frame(p)
		# A little downward, the way the sea bends away.
		pivot.transform=Transform3D(f.rotated(f.y,from+(c.t-t0)*speed)*Basis(Vector3.BACK,-.10),w.spot(p,h)))
	return m

# Behind the closed clouds of the first second everything is drawn once, so that no
# bolt, stone or splash has to be built by the graphics card in mid-picture.
func warm(p:Vector2):
	strike(p,{"power":.02,"near":false,"gain":.0})
	stone(w.up(p)*(w.R-1.),p+Vector2(1.,.0),.2,.6,.05,.4)
	spray(w.up(p)*(w.R-.5),Vector2.ZERO,.3,.3,8)
	var m=preload("res://stagecraft_b.gd").seam(c,p,p+Vector2(1.,.0),1.,.3)
	await c.wait(1.)
	for q in c.stage.get_children():
		if q is MeshInstance3D and q.material_override==m:q.queue_free()
