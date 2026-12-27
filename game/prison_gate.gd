extends RefCounted

# The gate of a prison: two bound posts with a beam over them, a door of three
# boards hung on the left one, and a bar across both posts. A rope lashes it to
# the left post, on the right one it lies on a peg. All of it is cut from models/slipway.glb. The rules and the clock
# are in prison.gd, this file only draws them: pose() may be asked for any
# moment, forwards and backwards, so a loaded match shows the same gate.
const Prison=preload("res://prison.gd")
const Yard=preload("res://boatyard.gd")
const Soil=preload("res://foot_soil.gd")
const Clips=preload("res://gate_clips.gd")
const HALF=Prison.HALF
# How stout the posts are, how high they stand, and the top of the palisade
# beside them, for the cages of mission 8 and for the pen of the long match.
# past: how far the beam sticks out. ring: where the rope of the ring arrives.
const KIND={"cell":{"post":.27,"high":1.12,"past":.09,"ring":.335},"pen":{"post":.21,"high":1.42,"past":.035,"ring":.0}}
const LINTEL=.75                 # what a head has to pass under
const HINGE=Vector3(-HALF+.02,.0,.0)
const LEAF=HALF*2.-.05
const LOCK=.44                   # height of the bar and its rope
const OPEN=1.78                  # radians, a little past the square
static var shapes={}

static func _mesh(out)->ArrayMesh:
	var pack=[]
	pack.resize(Mesh.ARRAY_MAX)
	pack[Mesh.ARRAY_VERTEX]=out[0]
	pack[Mesh.ARRAY_NORMAL]=out[1]
	pack[Mesh.ARRAY_TEX_UV]=out[2]
	pack[Mesh.ARRAY_COLOR]=out[3]
	pack[Mesh.ARRAY_INDEX]=out[4]
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,pack)
	return mesh

static func _sheet():return [PackedVector3Array(),PackedVector3Array(),PackedVector2Array(),PackedColorArray(),PackedInt32Array()]

# A turn of rope round something upright (or lying, with roll) as thick as x by z.
static func _rope(out,kit,at:Vector3,x:float,z:float,yaw=.0,roll=.0,tall=1.):
	var b=Basis(Vector3.BACK,roll)*Basis(Vector3.UP,yaw)*Basis.from_scale(Vector3(x/.128,tall,z/.098))
	Yard.lay(out,kit.collar,Transform3D(b,at))

static func _shapes(g,kind:String)->Dictionary:
	if shapes.has(kind):return shapes[kind]
	var raw=Yard.pieces_of(g,"slipway")
	if raw.is_empty():return {}
	var kit={}
	for key in raw:
		if key.begins_with("map_"):continue
		var a=raw[key].surface_get_arrays(0)
		kit[key]=[a[Mesh.ARRAY_VERTEX],a[Mesh.ARRAY_NORMAL],a[Mesh.ARRAY_TEX_UV],a[Mesh.ARRAY_INDEX]]
	shapes.map=raw.map_plank0
	shapes.kit=kit
	var v={}
	var thick:float=KIND[kind].post
	var high:float=KIND[kind].high
	var post=HALF+thick*.5
	# The frame stands still.
	var out=_sheet()
	for side in [-1.,1.]:
		var x=post*side
		Yard.span(out,kit.leg,Vector3(x,-.45,.0),Vector3(x,high*(1. if side<.0 else .97),.0),thick/.125,side*.4,.92)
		for y in [high-.07,high-.115]:_rope(out,kit,Vector3(x,y,.0),thick*1.12,thick*1.12,side+y*9.)
		# The beam is lashed to both posts.
		_rope(out,kit,Vector3(x,LINTEL+.05,.0),thick*1.14,thick*1.14,side*1.7,.0,1.5)
	var past:float=post+thick*.5+KIND[kind].past
	Yard.span(out,kit.beam,Vector3(-past,LINTEL+.045,.0),Vector3(past,LINTEL+.055,.0),.85,.0,1.)
	# The peg under the free end of the bar.
	Yard.span(out,kit.beam,Vector3(post,LOCK-.062,thick*.3),Vector3(post,LOCK-.050,thick*.5+.105),.42,.7,.9)
	# The rope of the ring is made fast to both posts.
	var ring:float=KIND[kind].ring
	if ring>.0:
		for side in [-1.,1.]:
			for i in 3:_rope(out,kit,Vector3(post*side,ring-.022+.022*i,.0),thick*1.13,thick*1.13,side*.8+i*2.1,[.05,-.06,.03][i])
	# Rope hinges, once round the post.
	for y in [.19,.57]:_rope(out,kit,Vector3(-post,y,.0),thick*1.1,thick*1.1,.4)
	v.frame=_mesh(out)
	# The door from its hinge to the right.
	out=_sheet()
	var tall=[.66,.69,.65]
	for i in 3:
		var part=kit["plank"+str([0,2,4][i])]
		var long=0.
		for p in part[0]:long=maxf(long,absf(p.x))
		var stand=Basis(Vector3.BACK,PI*.5)*Basis(Vector3.RIGHT,PI*.5 if i%2 else -PI*.5)*Basis.from_scale(Vector3(tall[i]*.5/long,.8,LEAF/3./.168*.98))
		Yard.lay(out,part,Transform3D(stand,Vector3(LEAF*(i+.5)/3.,.035+tall[i]*.5,.0)),[1.,.9,1.06][i])
	for y in [.19,.57]:Yard.span(out,kit.beam,Vector3(.0,y,.032),Vector3(LEAF,y+.008,.032),.40,.0,.8)
	Yard.span(out,kit.beam,Vector3(.03,.215,.031),Vector3(LEAF-.03,.545,.031),.36,.0,.8)
	v.leaf=_mesh(out)
	# The bar lies across both posts, its middle at its own zero.
	out=_sheet()
	Yard.span(out,kit.leg,Vector3(-post-.10,-.004,.0),Vector3(post+.10,.004,.0),.66,.0,1.18)
	v.bar=_mesh(out)
	# The lock: rope round post and bar.
	out=_sheet()
	for i in 4:_rope(out,kit,Vector3(.0,-.039+.026*i,.045),thick*1.1,thick*1.1+.12,.0,[.12,-.1,.08,-.14][i],.95)
	v.lock=_mesh(out)
	v.post=post
	v.front=thick*.5+.042
	shapes[kind]=v
	return v

static func paint(g,holder:int):
	if !shapes.has("map") and _shapes(g,"cell").is_empty():return null
	var id="prison_gate"+str(holder)
	if !g.climate.materials.has(id):
		var mat=ShaderMaterial.new()
		mat.shader=load("res://landscape.gdshader")
		mat.set_shader_parameter("map",shapes.map)
		mat.set_shader_parameter("detail",0)
		mat.set_shader_parameter("yard",1+holder)
		mat.set_shader_parameter("brighter",Vector3(1.22,1.16,1.06))
		Soil.root(g.climate,mat,.12)
		g.climate.materials[id]=mat
	return g.climate.materials[id]

# Puts the gate under `parent`, `off` metres from its middle, looking away
# from it. {} when the model it is cut from is missing.
static func build(g,parent:Node3D,off:Vector3,f:Vector2,holder:int,kind:String,ring:float)->Dictionary:
	var cut=_shapes(g,kind)
	if cut.is_empty():return {}
	var root=Node3D.new()
	root.name="PrisonGate"
	root.set_meta("stay",true)
	parent.add_child(root)
	root.transform=Transform3D(Basis(Vector3.UP,atan2(f.x,f.y)),off)
	var mat=paint(g,holder)
	var v={"root":root,"post":cut.post,"front":cut.front}
	# Where the bar comes to lie: at the foot of the stakes, right of the gate.
	var round0=(cut.post+.88)/ring
	v.rest=Vector3((ring+.21)*sin(round0),.035,(ring+.21)*cos(round0)-ring)
	v.askew=round0+.06
	for id in ["frame","leaf","bar","lock"]:
		var o=MeshInstance3D.new()
		o.mesh=cut[id]
		o.material_override=mat
		o.name=id
		v[id]=o
	root.add_child(v.frame)
	root.add_child(v.leaf)
	root.add_child(v.bar)
	root.add_child(v.lock)
	pose(v,-1.,.0,.0,.0)
	return v

# How far the door has turned, in radians.
static func swing(since:float)->float:
	var s=clampf((since-Prison.SWING[0])/float(Prison.SWING[1]-Prison.SWING[0]),.0,1.)
	var turn=OPEN*(1.-pow(1.-s,2.2))*smoothstep(.0,.18,s)
	var after=since-Prison.SWING[1]
	if after>.0:turn-=.05*exp(-.09*after)*absf(sin(after*.13))
	return turn

# since: ticks after the lock gave, below zero while it holds.
# share: how much of the work is done. beat: where the workers are in their pull
# (gate_clips.gd), force: 0 nobody pulls, 1 they do.
# The bar turns about its lashing, jumps off the peg with every pull and drops
# back, and creeps out of the rope a little. In the end it is drawn out of it
# lengthwise, tips over the peg and falls beside the gate.
const SLIP=.10
const FREE=8.       # the bar has left the rope
static func bar_at(v:Dictionary,since:float,share:float,beat:float,force:float)->Transform3D:
	var up=Clips.pull(beat)*force
	var jolt=Clips.rattle(beat)*force
	if since>=.0:
		up=maxf(.0,1.-since/5.)*force
		jolt=.0
	var lift=(.030+.045*share)*up+.022*(.4+share)*jolt
	var slip=SLIP*share
	if since>=.0:slip+=.46*smoothstep(.0,FREE,since)
	var bar=Transform3D(Basis(Vector3.UP,-.07*up)*Basis(Vector3.BACK,lift),Vector3.ZERO)
	bar.origin=Vector3(-v.post,LOCK,v.front)+bar.basis*Vector3(v.post+slip,.0,.0)
	if since<=FREE:return bar
	var t=clampf((since-FREE)/float(Prison.DROP),.0,1.)
	var y=lerpf(LOCK,v.rest.y,t*t)+.16*t*(1.-t)
	var after=since-FREE-Prison.DROP
	if after>.0:y+=.035*exp(-.16*after)*absf(sin(after*.34))
	var way=smoothstep(.0,1.,t)
	return Transform3D(Basis(Vector3.UP,v.askew*way)*Basis(Vector3.BACK,-.55*sin(PI*pow(t,.8))),
		Vector3(lerpf(slip,v.rest.x,1.-(1.-t)*(1.-t)*(1.+.2*t)),y,lerpf(v.front,v.rest.z,way*way)+.04*sin(PI*t)))

static func pose(v:Dictionary,since:float,share:float,beat:float,force:float):
	if v.is_empty():return
	var up=Clips.pull(beat)*force
	var jolt=Clips.rattle(beat)*force
	var turn=(.02+.05*share)*(.6*up+absf(jolt))
	if since>=.0:
		turn=swing(since)
		up=maxf(.0,1.-since/5.)*force
		jolt=.0
	v.leaf.transform=Transform3D(Basis(Vector3.UP,turn),HINGE)
	v.bar.transform=bar_at(v,since,share,beat,force)
	# The rope gets slack, and once the bar is out it hangs loose round the post.
	var loose=smoothstep(FREE-1.,FREE+9.,since)
	var wide=1.+.07*share+.05*absf(jolt)+.10*loose
	v.lock.transform=Transform3D(Basis(Vector3.UP,.10*up*share)*Basis(Vector3.RIGHT,.10*share*up+.16*loose)*Basis.from_scale(Vector3(wide,1.-.25*loose,wide)),
		Vector3(-v.post,LOCK-.012*share-.045*loose,.0))
