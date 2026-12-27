extends RefCounted
# The white water of every skiff, the scenery's too, from the first touch of a launch to the last mile
# under sail: a wake that is laid on the sea where the stern has been and stays
# there, and a thin seam of foam along the planks. Drawing only: nothing of it is
# saved, and the simulation never hears of it.
const Ship=preload("res://shipwright.gd")
const PLACES=36
const GAP=.28
const LIFE=5.          # seconds until the last thread is gone, as in boat_wake.gdshader
const STERN=Vector3(-1.34,-.05,.0)
const FIRST=-1.65      # the twelve places along the hull, metres
const STEP=.31
const LOW=.098*1.71     # the keel amidships under the water line
const FULL=Vector3(1.94,1.71,2.50)   # the scale all these measures are for, as in sail.gd
static var ribbon
static var seam
static var programs={}  # kept, or the first launch would wait for its shaders again
static var calm={}      # half beams of a hull that lies on her water line, by its depth
var g
var w
var laid={}            # craft id -> her wake, and the seam while she moves
var clock=.0
var tide=.0           # the time the swell is drawn at

func _init(game):
	g=game
	w=g.world

static func grid(across:int,along:int,place:Callable,box:AABB)->ArrayMesh:
	var spots=PackedVector3Array()
	var uvs=PackedVector2Array()
	var ups=PackedVector3Array()
	var tri=PackedInt32Array()
	for j in along+1:
		for i in across+1:
			var row=place.call(float(j)/along,float(i)/across*2.-1.)
			spots.append(row[0])
			uvs.append(row[1])
			ups.append(Vector3.UP)
			if i and j:
				var k=j*(across+1)+i
				tri.append_array([k-across-2,k-across-1,k,k-across-2,k,k-1])
	var data=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=spots
	data[Mesh.ARRAY_NORMAL]=ups
	data[Mesh.ARRAY_TEX_UV]=uvs
	data[Mesh.ARRAY_INDEX]=tri
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	mesh.custom_aabb=box
	return mesh

static func ribbon_mesh():
	if !ribbon:
		var r=PLACES*GAP+1.5
		ribbon=grid(8,(PLACES-1)*2,func(a,b):return [Vector3(a,.0,b),Vector2(a*(PLACES-1),b)],AABB(-Vector3.ONE*r,Vector3.ONE*r*2.))
	return ribbon

static func seam_mesh():
	if !seam:seam=grid(6,16,func(a,b):
		var p=Vector2(lerpf(-1.9,2.1,a),b*.8)
		return [Vector3(p.x,.0,p.y),p],AABB(Vector3(-2.,-.7,-.9),Vector3(4.2,1.4,1.8)))
	return seam

static func paint(name0,w0)->ShaderMaterial:
	var mat=ShaderMaterial.new()
	if !programs.has(name0):programs[name0]=load("res://"+name0+".gdshader")
	mat.shader=programs[name0]
	if w0:
		mat.set_shader_parameter("field",w0.tex)
		for key in ["map_ocean","currents"]:mat.set_shader_parameter(key,w0.sea_mat.get_shader_parameter(key))
	return mat

static func sheet(parent,mesh,mat)->MeshInstance3D:
	var o=MeshInstance3D.new()
	o.mesh=mesh
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.material_override=mat
	o.sorting_offset=-1.
	parent.add_child(o)
	return o

# Every shader once behind the curtain, so that no launch waits for one.
static func prime(game,stack):
	for name0 in ["boat_wake","boat_collar","launch_foam"]:
		var o=sheet(stack,ribbon_mesh() if name0=="boat_wake" else seam_mesh(),paint(name0,game.world))
		o.scale=Vector3.ONE*.02
		o.position=Vector3(-.5,-.6,-2.)

# How she lies: half her beam at the water, at each of the twelve places.
func beams(pose:Transform3D)->PackedFloat32Array:
	var out=PackedFloat32Array()
	for i in 12:
		var x=FIRST+STEP*i
		var s=x/Ship.S.x
		var wide=.0
		if s>-.80 and s<.94:
			var keel=Ship.girth(s,.0).y-LOW
			var rail=Ship.girth(s,1.).y-LOW
			var spot=pose*Vector3(x,keel,.0)
			var q=w.coords(spot)
			if w.altitude(q)<.0:
				# A fast hull rides on the water she pushes up, a little over the
				# troughs of the swell: that water carries her foam too.
				var deep=(w.R+maxf(.0,g.water.level(q,g.elapsed))+.045-spot.length())/(rail-keel)
				wide=Ship.girth(s,clampf(deep,.0,1.)).x*smoothstep(.0,.06,deep)
		out.append(wide)
	return out

static func at_rest(low=LOW)->PackedFloat32Array:
	if !calm.has(low):
		var out=PackedFloat32Array()
		for i in 12:
			var s=(FIRST+STEP*i)/Ship.S.x
			var wide=.0
			if s>-.80 and s<.94:
				var keel=Ship.girth(s,.0).y-low
				var rail=Ship.girth(s,1.).y-low
				var deep=-keel/(rail-keel)
				wide=Ship.girth(s,clampf(deep,.0,1.)).x*smoothstep(.0,.06,deep)
			out.append(wide)
		calm[low]=out
	return calm[low]

# A boat of the scenery sails a fixed round: past tells where she was so many seconds
# ago. Smaller than a skiff of the fleet, and slow: her wake is narrower and lasts longer.
func scenic(id,pose:Transform3D,speed:float,scale0:float,sink:float,seen:float,dt:float,past:Callable):
	var r=laid.get(id)
	if r!=null and absf(clock-r.time)>1.5:
		# Another time, or another place of the camera: nothing of the old water is left.
		drop(r)
		laid.erase(id)
		r=null
	if r==null and speed>=.12:
		r=fresh(at_rest(sink*FULL.y).duplicate())
		r.size=Vector3.ONE*scale0/FULL
		r.slow=.6
		r.rest=at_rest(sink*FULL.y)
		laid[id]=r
		# She has been on her way long before anybody looked.
		r.force=smoothstep(.12,1.7,speed)
		r.wet=1.
		var stern=STERN.x*r.size.x
		var last=w.coords(pose*(STERN*r.size))
		r.head=last
		r.path.fill(Vector4(last.x,last.y,-99.,.0))
		var k=1
		for i in range(1,ceili(LIFE/r.slow/.35)):
			var now0:Transform3D=past.call(i*.35)
			var q=w.coords(now0.origin+now0.basis.x*stern)
			if q.distance_to(last)<GAP:continue
			r.path[k]=Vector4(q.x,q.y,clock-i*.35,r.force)
			last=q
			k+=1
			if k>=PLACES:break
	run(id,pose,speed,false,seen,dt)
	if laid.has(id):laid[id].time=clock

func fresh(beam)->Dictionary:
	var r={"wake":null,"seam":null,"path":PackedVector4Array(),"beam":beam,"force":.0,"bow":.0,"rush":.0,"wet":.0,"head":Vector2.ZERO,"size":Vector3.ONE,"slow":1.,"rest":at_rest(),"time":clock}
	r.path.resize(PLACES)
	return r

# One boat, one picture. launching: she may still hang half in the air.
func run(id,pose:Transform3D,speed:float,launching:bool,seen:float,dt:float):
	var r=laid.get(id)
	if r==null:
		if speed<.12:return
		var none=PackedFloat32Array()
		none.resize(12)
		r=fresh(none if launching else at_rest().duplicate())
		r.head=w.coords(pose*STERN)
		r.path.fill(Vector4(r.head.x,r.head.y,-99.,.0))
		laid[id]=r
	r.alive=true
	# ---- the seam along the planks
	var near=g.visible_at(w.coords(pose.origin))
	var want=beams(pose) if launching else r.rest
	var k=1.-exp(-dt*(16. if launching else 6.))
	for i in 12:r.beam[i]=lerpf(r.beam[i],want[i],k)
	var fast=smoothstep(.12,1.7,speed)
	r.force=lerpf(r.force,fast,1.-exp(-dt*3.2))
	r.rush=lerpf(r.rush,smoothstep(.5,1.6,speed) if launching else .0,1.-exp(-dt*(6. if launching else 1.6)))
	r.bow=lerpf(r.bow,smoothstep(.5,2.3,speed),1.-exp(-dt*3.2))
	var power=r.force*(1.-seen)
	if near and power>.01:
		if !r.seam:r.seam=sheet(g.board,seam_mesh(),paint("boat_collar",w))
		var up=pose.origin.normalized()
		var fore=pose.basis.x.slide(up).normalized()
		r.seam.global_transform=Transform3D(Basis(fore*r.size.x,up,fore.cross(up)*r.size.z),up*w.R)
		var mat=r.seam.material_override
		g.water.upload(mat,tide)
		mat.set_shader_parameter("now",clock)
		mat.set_shader_parameter("beam",r.beam)
		mat.set_shader_parameter("power",power)
		mat.set_shader_parameter("bow",r.bow)
		mat.set_shader_parameter("rush",r.rush)
	elif r.seam:
		r.seam.queue_free()
		r.seam=null
	# ---- the wake
	var head=w.coords(pose*(STERN*r.size))
	# The chart ends somewhere: the path goes on past its edge.
	var round0=TAU*w.R
	head.x+=roundf((r.head.x-head.x)/round0)*round0
	if r.path[1].z<-90. or head.distance_to(r.head)>1.5:
		r.path.fill(Vector4(head.x,head.y,-99.,.0))
	r.head=head
	r.wet=lerpf(r.wet,smoothstep(.02,.12,maxf(r.beam[1],r.beam[2])),1.-exp(-dt*7.))
	var here=Vector4(head.x,head.y,clock,r.force*r.wet)
	r.path[0]=here
	var last=Vector2(r.path[1].x,r.path[1].y)
	if here.w>.004 and (r.path[1].z<-90. or head.distance_to(last)>GAP):
		r.path.insert(1,here)
		r.path.resize(PLACES)

# After all boats: what is still on the water, with or without its boat.
func draw():
	for id in laid.keys():
		var r=laid[id]
		var alive=r.get("alive",false)
		r.alive=false
		if !alive:
			# She sank or was taken away: her water calms down by itself.
			if r.seam:
				r.seam.queue_free()
				r.seam=null
			r.path[0].w=.0
		var newest=maxf(r.path[1].z,clock if r.path[0].w>.004 else -99.)
		if clock-newest>LIFE/r.slow:
			if r.wake:
				r.wake.queue_free()
				r.wake=null
			if !alive or r.force<.004:
				if r.seam:r.seam.queue_free()
				laid.erase(id)
			continue
		if !r.wake:r.wake=sheet(g.board,ribbon_mesh(),paint("boat_wake",w))
		var spot=w.up(r.head)
		r.wake.visible=spot.dot(g.cam.position)>w.R*.93 and (r.size.x==1. or g.cam.position.distance_squared_to(spot*w.R)<3000.)
		if !r.wake.visible:continue
		r.wake.position=w.up(r.head)*w.R
		var mat=r.wake.material_override
		g.water.upload(mat,tide)
		mat.set_shader_parameter("now",clock)
		mat.set_shader_parameter("path",r.path)
		mat.set_shader_parameter("first",Vector2(r.path[0].x,r.path[0].y).distance_to(Vector2(r.path[1].x,r.path[1].y)))
		mat.set_shader_parameter("gap",GAP)
		mat.set_shader_parameter("size",r.size.x)
		mat.set_shader_parameter("slow",r.slow)

func tick():
	clock=g.elapsed+clampf(g.step_bank,.0,.025)
	tide=g.elapsed

# The scenery has its own clock before a game begins.
func tick_at(t:float):
	clock=t
	tide=t

static func drop(r):
	for o in [r.wake,r.seam]:
		if o and is_instance_valid(o):o.queue_free()

# Nobody looks at these waters any more.
func clear():
	for r in laid.values():drop(r)
	laid.clear()
