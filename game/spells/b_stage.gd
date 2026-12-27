extends RefCounted
# Stage for the second half of the spell book. It draws what a rite does to
# the world and nothing else: no damage, timing, save data or random stream.
# Each look lives in <id>_look.gd, behind its own Looks flag. A look may stay
# after its rite ends, so the ground remembers.
const Looks=preload("res://looks.gd")
const LIST={
	"tsunami":preload("res://spells/tsunami_look.gd"),
	"caldera":preload("res://spells/caldera_look.gd"),
	"tempest":preload("res://spells/tempest_look.gd"),
	"veil":preload("res://spells/veil_look.gd"),
	"purify":preload("res://spells/purify_look.gd"),
	"terrace":preload("res://spells/terrace_look.gd"),
	"rally":preload("res://spells/rally_look.gd"),
	"echo":preload("res://spells/echo_look.gd"),
	"recall":preload("res://spells/recall_look.gd"),
	"trance":preload("res://spells/trance_look.gd"),
	"hornets":preload("res://spells/hornets_look.gd"),
	"osprey":preload("res://spells/osprey_look.gd")
}
const SMOKE=preload("res://spells/b_puff.gdshader")
const SPARK=preload("res://spells/b_spark.gdshader")
const ROCK=preload("res://spells/b_rock.gdshader")
const GROUND=preload("res://spells/b_ground.gdshader")
const BOLT=preload("res://spells/b_bolt.gdshader")
const CAP=14
static var tex={}
static var quad
static var stone
static var disc
static var warmed=false
static var tuned={} # test rounds try other values here, the game never does
var g
var w
var home
var live=[]
var dim=.0
var gloom=.0
var last_sun=-1.
var rack=[]
var rack_left=0
var rng=RandomNumberGenerator.new()

func _init(game,parent):
	g=game
	w=g.world
	home=parent
	prepare()
	warm()

static func handles(id)->bool:
	return LIST.has(id) and Looks.on("look_"+id)

static func prepare():
	if quad!=null:return
	for id in ["puff_a","puff_b","b_foam","b_rock"]:tex[id]=load("res://spells/"+id+".png")
	quad=QuadMesh.new()
	quad.size=Vector2.ONE
	stone=_stone()
	disc=_disc()

# Every new material is drawn once behind the planet while the match opens, so
# the first cast of a spell never waits for the graphics driver.
func warm():
	if warmed:return
	warmed=true
	var on=[]
	for id in LIST:
		if Looks.on("look_"+id):on.append(id)
	if on.is_empty():return
	if "caldera" in on:LIST.caldera.lay(self)
	var p:Vector2=g.BASE+Vector2(PI*w.R,0.)
	rack.append(cards(p,[puff(Vector3(p.x,.0,p.y),Vector3.ZERO,.1,.1,-1.,60.,Color.WHITE)]))
	rack.append(cards(p,[spark(Vector3(p.x,.0,p.y),Vector3.ZERO,.1,-1.,60.,Color.WHITE)],SPARK))
	var stones=cards(p,[[Vector3(p.x,.0,p.y),Vector3.ZERO,Vector3(.1,1.,0.),Vector3(-1.,60.,9.),Color.WHITE,Color.WHITE]],ROCK,stone)
	stones.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	rack.append(stones)
	rack.append(ground(p,0,1.))
	var small=sheet(2,2)
	for row in [["tsunami",LIST.tsunami.WALL,small,true],["tsunami",LIST.tsunami.WASH,small,false],["caldera",LIST.caldera.CONE,small,true],["tempest",LIST.tempest.SHAFT,small,false],["rally",LIST.rally.FLAG,small,false],["purify",LIST.purify.BOW,quad,false],["echo",LIST.echo.GHOST,CapsuleMesh.new(),false]]:
		if row[0] not in on:continue
		var o=MeshInstance3D.new()
		o.mesh=row[2]
		o.material_override=material(row[1])
		for name0 in ["anchor","start"]:o.material_override.set_shader_parameter(name0,p)
		for pair in [["now",-1.],["front",-50.],["breadth",1.],["travel",1.],["life",1.]]:o.material_override.set_shader_parameter(pair[0],pair[1])
		holder(o,p)
		if row[0]!="tsunami" and row[0]!="caldera" and row[0]!="tempest":o.position=w.spot(p)
		if row[3]:o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		rack.append(o)
	for row in [["tempest",LIST.tempest.RAIN],["hornets",LIST.hornets.SWARM],["trance",LIST.trance.MOTH]]:
		if row[0] not in on:continue
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=quad
		mm.instance_count=1
		mm.set_instance_transform(0,Transform3D.IDENTITY)
		var o=MultiMeshInstance3D.new()
		o.multimesh=mm
		o.material_override=material(row[1])
		for name0 in ["anchor","source"]:o.material_override.set_shader_parameter(name0,p)
		o.material_override.set_shader_parameter("centre",w.spot(p))
		rack.append(holder(o,p))
	if "recall" in on:
		var a=w.spot(p)
		rack.append(cards(p,[[a,a,Vector3(.1,0.,0.),Vector3(-1.,1.,9.),Color.WHITE,Color(0.,0.,0.,0.)]],LIST.recall.HOME))
	for o in rack:o.custom_aabb=AABB(-Vector3.ONE*400.,Vector3.ONE*800.)
	rack_left=10

static func _stone():
	var ball=SphereMesh.new()
	ball.radius=.5
	ball.height=1.
	ball.radial_segments=8
	ball.rings=4
	var arr=ball.get_mesh_arrays()
	var v=arr[Mesh.ARRAY_VERTEX]
	for i in v.size():
		var q=(v[i]*8.).round()
		var k=fposmod(sin(q.dot(Vector3(12.9,78.2,37.7)))*43758.5,1.)
		v[i]*=.72+.5*k
	var out=[]
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX]=v
	out[Mesh.ARRAY_INDEX]=arr[Mesh.ARRAY_INDEX]
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,out)
	return m

static func _disc():
	var v=PackedVector3Array()
	var idx=PackedInt32Array()
	var n=56
	for j in n+1:
		for i in n+1:v.append(Vector3(2.*i/n-1.,0.,2.*j/n-1.))
	for j in n:
		for i in n:
			if Vector2(2.*(i+.5)/n-1.,2.*(j+.5)/n-1.).length()>1.06:continue
			var a=j*(n+1)+i
			idx.append_array(PackedInt32Array([a,a+1,a+n+1,a+n+1,a+1,a+n+2]))
	return mesh(v,idx)

static func sheet(nx,ny,layers=1):
	var v=PackedVector3Array()
	var idx=PackedInt32Array()
	for k in layers:
		var base=v.size()
		for j in ny+1:
			for i in nx+1:v.append(Vector3(float(i)/nx,float(j)/ny,float(k)))
		for j in ny:
			for i in nx:
				var a=base+j*(nx+1)+i
				idx.append_array(PackedInt32Array([a,a+1,a+nx+1,a+nx+1,a+1,a+nx+2]))
	return mesh(v,idx)

static func mesh(v,idx):
	var arr=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=v
	arr[Mesh.ARRAY_INDEX]=idx
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	return m

# --- life of a look
func clock()->float:
	return g.elapsed+clampf(g.step_bank,.0,.02499)

func begin(id,data,age=.0):
	while live.size()>=CAP:
		live[0].free_all()
		live.pop_front()
	rng.seed=hash([id,data.token if data.has("token") else data.id,roundi(data.p.x*8.),roundi(data.p.y*8.)])
	var look=LIST[id].new()
	look.s=self
	look.g=g
	look.w=w
	look.z=data
	look.t0=g.elapsed-age
	look.build()
	live.append(look)
	look.frame(age)
	return look

func render(tail=.0):
	dim=.0
	gloom=.0
	if rack_left>0:
		rack_left-=1
		if rack_left==0:
			for o in rack:o.queue_free()
			rack.clear()
	if live.is_empty():
		return
	var now=clock()+tail
	for look in live.duplicate():
		var t=now-look.t0
		if t>look.total and (look.ended or look.loose):
			look.free_all()
			live.erase(look)
			continue
		look.frame(t)
		dim=maxf(dim,look.dark)
		gloom=maxf(gloom,look.cloudy)
	if tail>.0:
		if last_sun>=.0:g.sun.light_energy=lerpf(g.sun.light_energy,last_sun,.12)
		return
	last_sun=g.sun.light_energy
	if dim>.001:
		g.sun.light_energy*=1.-dim
		var env=g.sky.environment
		env.ambient_light_energy*=1.-.45*dim
	if gloom>.001:
		var state=g.climate.state
		state.w=maxf(state.w,gloom)
		g.sky.environment.sky.sky_material.set_shader_parameter("climate",state)

func clear():
	for o in rack:
		if is_instance_valid(o):o.queue_free()
	rack.clear()
	for look in live:look.free_all()
	live.clear()
	dim=.0
	gloom=.0

# --- parts
func holder(node,p,radius=20.):
	node.top_level=true
	node.custom_aabb=AABB(w.spot(p)-Vector3.ONE*radius,Vector3.ONE*radius*2.)
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	home.add_child(node)
	return node

# A node that is moved by its look keeps its bounds around itself.
func placed(node,p,radius=9.):
	holder(node,p,radius)
	node.custom_aabb=AABB(-Vector3.ONE*radius,Vector3.ONE*radius*2.)
	return node

func tune(key,plain):return tuned.get(key,plain)

func material(shader):
	var m=ShaderMaterial.new()
	m.shader=shader
	return m

func cards(p,parts,shader=SMOKE,mesh0=null,radius=20.):
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_colors=true
	mm.use_custom_data=true
	mm.mesh=mesh0 if mesh0 else quad
	mm.instance_count=parts.size()
	var eye=g.cam.position
	if shader==SMOKE and parts.size()>1:
		# Far cards first. One sort when the spell starts is enough at this range.
		for a in parts:a.append(-(w.up(Vector2(a[0].x,a[0].z))*(w.R+a[0].y)).distance_squared_to(eye))
		parts.sort_custom(func(a,b):return a[-1]<b[-1])
	for i in parts.size():
		var a=parts[i]
		mm.set_instance_transform(i,Transform3D(Basis(a[0],a[1],a[2]),a[3]))
		mm.set_instance_color(i,a[4])
		mm.set_instance_custom_data(i,a[5])
	var o=MultiMeshInstance3D.new()
	o.multimesh=mm
	if (shader==SMOKE or shader==SPARK) and mesh0==null:
		var end=.0
		for a in parts:end=maxf(end,a[3].x+a[3].y)
		o.set_meta("spent",end+.1)
	var m=material(shader)
	if shader==SMOKE:
		m.set_shader_parameter("six_a",tex.puff_a)
		m.set_shader_parameter("six_b",tex.puff_b)
	elif shader==ROCK:m.set_shader_parameter("field",w.tex)
	o.material_override=m
	holder(o,p,radius)
	return o

# p.y is metres above the ball. erode 0 dense, 1 thin. rise is steady lift.
func puff(p,v,size0,size1,birth,life,tone,erode=.35,drag=1.2,rise=.0,heat=.0,spin=.0):
	return [p,v,Vector3(size0,size1,spin),Vector3(birth,life,drag),tone,Color(rng.randf(),erode,heat,rise)]

func spark(p,v,width,birth,life,tone,power=2.,gravity=6.,drag=.6,trail=1.,cool=1.):
	return [p,v,Vector3(width,trail,gravity),Vector3(birth,life,drag),tone,Color(rng.randf(),cool,power,0.)]

func rock(p,v,size,birth,rest,tone,hot=.0,cooling=.4,gravity=9.8):
	# The landing time comes from the real ground, so nothing floats or sinks.
	var land=.1
	var floor0=p.y
	for i in 3:
		land=(v.y+sqrt(maxf(.0,v.y*v.y+2.*gravity*(p.y-floor0))))/gravity
		floor0=minf(p.y+v.y*v.y/(2.*gravity),maxf(.0,w.altitude(Vector2(p.x+v.x*land,p.z+v.z*land)))+size*.22)
	land=maxf(.05,(v.y+sqrt(maxf(.0,v.y*v.y+2.*gravity*(p.y-floor0))))/gravity)
	return [p,v,Vector3(size,land,rng.randf_range(-9.,9.)),Vector3(birth,land+rest,gravity),Color(tone.r,tone.g,tone.b,hot),Color(rng.randf(),cooling,.0,.0)]

func at(p:Vector2,h=.0):
	return Vector3(p.x,maxf(.0,w.altitude(p))+h,p.y)

func ground(p,kind,reach,axis=Vector2.RIGHT):
	var o=MeshInstance3D.new()
	o.mesh=disc
	var m=material(GROUND)
	m.set_shader_parameter("field",w.tex)
	m.set_shader_parameter("foam_map",tex.b_foam)
	m.set_shader_parameter("rock_map",tex.b_rock)
	m.set_shader_parameter("anchor",p)
	m.set_shader_parameter("axis",axis)
	m.set_shader_parameter("reach",reach)
	m.set_shader_parameter("kind",kind)
	m.render_priority=-3
	o.set_meta("soil",true)
	o.material_override=m
	holder(o,p,reach*1.6)
	return o

func lamp(p,h,color,reach):
	var o=OmniLight3D.new()
	o.light_color=color
	o.omni_range=reach
	o.omni_attenuation=1.2
	o.light_energy=.0
	o.light_specular=.3
	o.shadow_enabled=false
	home.add_child(o)
	o.position=w.spot(p,h)
	return o

# A forked channel from the cloud to the ground, in world space.
func bolt(p,from0:Vector3,to0:Vector3,width=.16,forks=5):
	var v=PackedVector3Array()
	var n=PackedVector3Array()
	var uv=PackedVector2Array()
	var c=PackedColorArray()
	var idx=PackedInt32Array()
	var trunk=_channel(from0,to0,18,.055)
	_ribbon(trunk,width,.0,1.,.0,v,n,uv,c,idx)
	for k in forks:
		var j=rng.randi_range(3,13)
		var side=(trunk[j]-trunk[j-1]).cross(from0).normalized()
		var dir=((to0-from0).normalized()*rng.randf_range(.5,1.)+side*rng.randf_range(-1.,1.)+from0.normalized()*rng.randf_range(-.1,.25)).normalized()
		var reach=from0.distance_to(to0)*rng.randf_range(.16,.42)
		_ribbon(_channel(trunk[j],trunk[j]+dir*reach,8,.09),width*.46,j/18.,j/18.+.35,.6,v,n,uv,c,idx)
	var arr=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=v
	arr[Mesh.ARRAY_NORMAL]=n
	arr[Mesh.ARRAY_TEX_UV]=uv
	arr[Mesh.ARRAY_COLOR]=c
	arr[Mesh.ARRAY_INDEX]=idx
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	var o=MeshInstance3D.new()
	o.mesh=m
	o.material_override=material(BOLT)
	o.material_override.render_priority=4
	holder(o,p,16.)
	return o

func _channel(a,b,steps,wild):
	var out=[a]
	var span=a.distance_to(b)
	var x=(b-a).cross(a).normalized()
	var y=(b-a).cross(x).normalized()
	var off=Vector2.ZERO
	for i in range(1,steps):
		var f=float(i)/steps
		off=off*.72+Vector2(rng.randf_range(-1.,1.),rng.randf_range(-1.,1.))*wild*span
		out.append(a.lerp(b,f)+(x*off.x+y*off.y)*sin(PI*minf(1.,f*1.02))*1.1)
	out.append(b)
	return out

func _ribbon(path,width,u0,u1,faint,v,n,uv,c,idx):
	for i in path.size():
		var f=float(i)/(path.size()-1)
		var dir=(path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]).normalized()
		var wide=width*(1.-.45*f)*(1. if faint<.1 else 1.-.85*f)
		for side in [-1.,1.]:
			v.append(path[i])
			n.append(dir)
			uv.append(Vector2(side,lerpf(u0,u1,f)))
			c.append(Color(wide,.0,faint*(.4+.6*f),1.))
		if i>0:
			var a=v.size()-4
			idx.append_array(PackedInt32Array([a,a+1,a+2,a+2,a+1,a+3]))
