extends RefCounted
# Splash of a launch: drops, and the churned water where the hull has struck. Only
# there while a boat runs into the sea: nothing is made, drawn or counted before, and
# a few seconds later it is gone. Foam along the hull and behind it: boat_wake.gd.
const Foam=preload("res://boat_wake.gd")
const MOST=90
const REST=3.4         # seconds until a churned place is calm, as in launch_foam.gdshader
var g
var w
var pool
var node
var drops=[]
var pools=[]           # places where a hull has struck the sea
var clock=.0
var dice=RandomNumberGenerator.new()
static var plate

func _init(game):
	g=game
	w=g.world
	dice.seed=77

static func batch(count)->MultiMesh:
	var many=MultiMesh.new()
	many.transform_format=MultiMesh.TRANSFORM_3D
	many.use_custom_data=true
	many.mesh=QuadMesh.new()
	many.mesh.size=Vector2(1.,1.)
	many.instance_count=count
	many.visible_instance_count=0
	return many

static func plate_mesh():
	if !plate:plate=Foam.grid(14,14,func(a,b):return [Vector3(a*2.-1.,.0,b),Vector2(a*2.-1.,b)],AABB(Vector3(-2.2,-.7,-2.2),Vector3(4.4,1.4,4.4)))
	return plate

static func prime(stack):
	plate_mesh()
	var p=MultiMeshInstance3D.new()
	p.multimesh=batch(1)
	p.multimesh.set_instance_transform(0,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.02),Vector3(-.6,-.6,-2.)))
	p.multimesh.set_instance_custom_data(0,Color(1.,.3,1.,.2))
	p.multimesh.visible_instance_count=1
	p.material_override=Foam.paint("launch_drops",null)
	stack.add_child(p)

# The hull strikes the water here: a patch of white that spreads and dissolves.
func churn(at:Vector3,size:float,rim:Vector4):
	if pools.size()>=12 or !g.visible_at(w.coords(at)):return
	var o=Foam.sheet(g.board,plate_mesh(),Foam.paint("launch_foam",w))
	var q=w.coords(at)
	o.global_transform=Transform3D(w.frame(q),w.up(q)*w.R)
	o.material_override.set_shader_parameter("size",size)
	o.material_override.set_shader_parameter("rim",rim)
	pools.append({"node":o,"from":g.elapsed})

# Both sides of the hull at one place of its length: small drops, outward and up.
func burst(pose:Transform3D,x:float,half:float,count:int,force:float,ahead:Vector3):
	if !g.visible_at(w.coords(pose.origin)):return
	var up=pose.origin.normalized()
	for side in [-1.,1.]:
		var out=(pose.basis.z.slide(up)).normalized()*side
		var fore=pose.basis.x.slide(up).normalized()
		for i in count:
			if drops.size()>=MOST:return
			var at=pose*Vector3(x+dice.randf_range(-.34,.26),.0,(half+.03)*side)
			var q=w.coords(at)
			at=w.up(q)*(w.R+g.water.level(q,g.elapsed)+.01)
			var v=(out*dice.randf_range(.30,.95)+up*dice.randf_range(.8,1.9)+fore*dice.randf_range(-.1,.45))*force+ahead*.35
			# Few large ones, many small.
			drops.append({"p":at,"v":v,"size":lerpf(.016,.044,pow(dice.randf(),2.)),"age":-dice.randf_range(.0,.10)})

func draw():
	var now=g.elapsed+clampf(g.step_bank,.0,.025)
	var dt=clampf(now-clock,.0,.1)
	clock=now
	for row in pools.duplicate():
		var age=now-row.from
		if age>REST or age<-.1:
			row.node.queue_free()
			pools.erase(row)
			continue
		var mat=row.node.material_override
		g.water.upload(mat,g.elapsed)
		mat.set_shader_parameter("now",now)
		mat.set_shader_parameter("age",maxf(.0,age))
	if drops.is_empty():
		if node:
			node.queue_free()
			node=null
			pool=null
		return
	if !node:
		pool=batch(MOST)
		node=MultiMeshInstance3D.new()
		node.multimesh=pool
		node.material_override=Foam.paint("launch_drops",null)
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.extra_cull_margin=6.
		g.board.add_child(node)
	var eye=g.cam.global_position
	var i=drops.size()
	while i>0:
		i-=1
		var d=drops[i]
		d.age+=dt
		if d.age<=.0:continue
		var up=d.p.normalized()
		d.v-=up*5.4*dt
		d.p+=d.v*dt
		# It goes under by its own size before it is taken away: the sea hides it.
		if d.age>2. or d.v.dot(up)<.0 and d.p.length()<w.R+g.water.level(w.coords(d.p),g.elapsed)-.06:
			drops[i]=drops[-1]
			drops.pop_back()
	var n=0
	var back=node.global_transform.affine_inverse()
	for d in drops:
		if d.age<=.0:continue
		var view=(eye-d.p).normalized()
		# Round, and only a breath longer along a fast flight.
		var along=d.v.slide(view)
		var long=minf(along.length()*.09,.28)
		along=along.normalized() if along.length()>.05 else d.p.normalized().slide(view).normalized()
		var size=d.size*(.35+.65*smoothstep(.0,.12,d.age))
		pool.set_instance_transform(n,back*Transform3D(Basis(along.cross(view).normalized()*size,along*size*(1.+long),view),d.p))
		pool.set_instance_custom_data(n,Color(smoothstep(.0,.10,d.age),.0,.0,.0))
		n+=1
	pool.visible_instance_count=n

func clear():
	drops.clear()
	for row in pools:
		if is_instance_valid(row.node):row.node.queue_free()
	pools.clear()
	if node and is_instance_valid(node):node.queue_free()
	node=null
	pool=null
