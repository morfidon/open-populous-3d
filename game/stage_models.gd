extends RefCounted
# The finished models of the story scenes, and every point where a scene
# touches them. A model that is not in res://models yet is simply not found,
# then its scene builds what it always built.
#
# All numbers are in the units of the scene object at size 1, +z is its front.
# The way a .glb was exported does not matter: it is turned, scaled evenly until
# it fills `box`, put on the ground and centred here.
#   box    the room it may fill, 0 = this side is free
#   stretch  only where the painted proportions do not fit our small people
#   turn   radians, if a model does not face +z
#   core   share of its height where the shaft is measured, and that shaft goes
#          to x=0 z=0. Without it the middle of the box goes there
#   sink   how deep its lowest point goes into the ground
#   shift  moved by hand, after all of that
#   both   true = the inside of its walls is painted too
#   exact  true = believe the points below. Else each of them is moved onto the
#          model's own surface, if that is within `reach`
const MODELS={
# wall = radius and at which height, panes = angle from the front and height of
# the two small windows, lamp = where the lantern stands inside. open: null asks
# the model, false = its door is shut, the lantern waits on the step instead.
# leaves true = the model has two empty doorways, so the plank doors are added.
# frames false = the model has windows of its own: only the glowing glass is
# laid into them, so move `panes` there. A pane with a third and fourth number is
# a round glass of that radius, that far from the middle: behind the model's bars.
"two_door_house":{"box":Vector3(0,2.06,0),"sink":.10,"core":.638,"both":true,"wall":Vector2(1.08,.4),"panes":[[-.772,.465,.795,.15]],"lamp":Vector3(-.15,.284,.5),"open":true,"leaves":false,"hinges":[[Vector3(.315,.045,.985),Vector3.ONE],[Vector3(.235,.045,-.985),Vector3(.62,.72,1.)]],"frames":false,"reach":.55},
# seat = height of the bench and its distance from the middle, people sit there.
# One piece is 1.2 long, the long table is a row of them. The board lies at the
# lowest rib of whoever sits at it.
"bench_table":{"box":Vector3(1.2,0,0),"stretch":Vector3(1.,.594,.9),"seat":Vector2(.144,.27),"reach":.05},
# hooks = the inside of the curl, where a lamp's ring rests: measured on the
# models, so they are exact. High 1 and 1.08, the scenes scale it. The painted
# shafts are as thick as a man, so both are drawn slimmer than they came.
"lamp_post":{"box":Vector3(0,1,0),"stretch":Vector3(.77,1.,.77),"core":.4,"sink":.01,"hooks":[Vector3(.017,.852,.358)],"exact":true,"reach":.25},
"lamp_post_two":{"box":Vector3(0,1.08,0),"stretch":Vector3(.78,1.,.78),"core":.36,"sink":.01,"hooks":[Vector3(-.25,.828,.008),Vector3(.25,.828,.008)],"exact":true,"reach":.25},
# One LEFT shoe, toe +z. Its box is centred .022 before the ankle.
"shoe":{"box":Vector3(0,0,.14),"shift":Vector3(.0,.0,.022)},
# Stands on its hollow end, the cross peg along x: that is level when it lies.
# stout = its radius where the trestles hold it.
"hollow_mast":{"box":Vector3(0,3,0),"stretch":Vector3(.62,1.,.62),"core":.03,"stout":Vector2(.078,.6),"hole":.062,"reach":.2},
# Half width 1. Whoever stands on it stands on x=0 z=0: use shift for a flat
# place that is not in the middle.
"crag":{"box":Vector3(2.1,0,2.1),"reach":99.},
# hinges = where the leaves of house_leaf.glb turn, front and back: the size of
# each doorway and its post. The leaf lies towards -x when shut.
# glass = middle and radius of its two painted windows, these light up.
"shell_house":{"box":Vector3(0,.27,0),"glass":[Vector4(.088,.062,.113,.023),Vector4(-.087,.068,.113,.023)]},
# hide = height at which her hands meet it. The model is scaled to that.
"drum":{"box":Vector3(0,.38,0),"stretch":Vector3(.82,1.,.82),"hide":.38,"reach":.12},
"burnt_ruin":{"box":Vector3(2.2,1.06,2.2),"sink":.08},
# Only pieces of it are used: the rope round its neck. See M.cut.
"mooring":{"box":Vector3(0,1,0),"reach":.1},
# High 1, the scenes scale it. The cloth hangs beside x=0 z=0.
"flag_pole":{"box":Vector3(0,1,0),"core":.6,"reach":.1}}

static var known={}

# {} as long as there is no such model. Asked once, then remembered.
static func find(c,id:String)->Dictionary:
	if !known.has(id):known[id]=_fit(c,id) if ResourceLoader.exists("res://models/"+id+".glb") else {}
	return known[id]

# For a scene that needs a model only later on: loaded while its first picture is
# being built, not in the middle of a shot.
static func ready(c,ids:Array):
	for id in ids:find(c,id)

static func _fit(c,id:String)->Dictionary:
	var row:Dictionary=MODELS[id]
	var o=c.g.asset(id)
	var m:MeshInstance3D=o.find_children("*","MeshInstance3D",true,false)[0]
	var xf=m.transform
	var up=m.get_parent()
	while up is Node3D:
		xf=up.transform*xf
		up=up.get_parent()
	xf=Transform3D(Basis.from_scale(row.get("stretch",Vector3.ONE))*Basis(Vector3.UP,row.get("turn",.0)),Vector3.ZERO)*xf
	var faces:PackedVector3Array=xf*m.mesh.get_faces()
	var box=AABB(faces[0],Vector3.ZERO)
	for v in faces:box=box.expand(v)
	var grow=INF
	for i in 3:
		if row.box[i]>.0:grow=minf(grow,row.box[i]/box.size[i])
	var mid=box.get_center()
	if row.has("core"):
		var ring=slice(faces,box.position.y+box.size.y*row.core)
		if ring.size.x>.0:mid=Vector3(ring.get_center().x,.0,ring.get_center().y)
	var to=Transform3D(Basis.from_scale(Vector3.ONE*grow),-Vector3(mid.x,box.position.y,mid.z)*grow-Vector3(0,row.get("sink",.0),0)+row.get("shift",Vector3.ZERO))
	faces=to*faces
	var solid=TriangleMesh.new()
	solid.create_from_faces(faces)
	var mat=m.get_active_material(0).duplicate()
	mat.metallic_specular=.25
	if row.get("both",false):mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	var out={"id":id,"row":row,"mesh":m.mesh,"mat":mat,"xf":to*xf,"faces":faces,"solid":solid,"box":to*box}
	out.top=down(out,Vector3(0,out.box.end.y,0),99.)
	o.free()
	if OS.get_cmdline_user_args().has("--test-run"):print("STAGE model ",id," scaled ",snappedf(grow,.001)," box ",out.box," top ",snappedf(out.top,.001))
	return out

# The model as a child of o.
static func put(o:Node3D,f:Dictionary,grow:float=1.,mat:Material=null)->MeshInstance3D:
	var m=MeshInstance3D.new()
	m.mesh=f.mesh
	m.material_override=mat if mat else f.mat
	o.add_child(m)
	m.transform=Transform3D(Basis.from_scale(Vector3.ONE*grow),Vector3.ZERO)*f.xf
	return m

# The other one of a pair: turned over left to right in the mesh itself. A
# negative scale on the node lit one shoe from the wrong side.
static func mirrored(f:Dictionary)->ArrayMesh:
	if f.has("mirrored"):return f.mirrored
	var a=f.mesh.surface_get_arrays(0)
	var v:PackedVector3Array=f.xf*(a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var turn=f.xf.basis.orthonormalized()
	var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
	var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX]!=null else PackedInt32Array(range(v.size()))
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in v.size():
		var q=turn*n[i]
		st.set_uv(uv[i])
		st.set_normal(Vector3(-q.x,q.y,q.z))
		st.add_vertex(Vector3(-v[i].x,v[i].y,v[i].z))
	for i in range(0,idx.size(),3):
		for k in [0,2,1]:st.add_index(idx[i+k])
	st.generate_tangents()
	f.mirrored=st.commit()
	return f.mirrored

static func near(f:Dictionary,want:float,got:float,reach:float=-1.)->float:
	if f.row.get("exact",false) or is_nan(got):return want
	return got if absf(got-want)<=(reach if reach>=.0 else f.row.reach) else want

# --- asking the model's own surface ------------------------------------------
# Height of whatever lies uppermost at p.x, p.z. p.y is what we expect.
static func down(f:Dictionary,p:Vector3,reach:float=-1.)->float:
	var hit=f.solid.intersect_ray(Vector3(p.x,f.box.end.y+1.,p.z),Vector3.DOWN)
	return near(f,p.y,hit.position.y if !hit.is_empty() else NAN,reach)

# Distance of the wall from the middle, seen from outside. 0 is the front.
static func wall(f:Dictionary,a:float,y:float,r:float,reach:float=-1.)->float:
	var d=Vector3(sin(a),.0,cos(a))
	var far=f.box.size.length()+1.
	var hit=f.solid.intersect_ray(d*far+Vector3(0,y,0),-d)
	return near(f,r,hit.position.dot(d) if !hit.is_empty() else NAN,reach)

# The same all round. Doors that stand open and window holes do not count.
static func girth(f:Dictionary,y:float,r:float)->float:
	var all=[]
	for k in 16:all.append(wall(f,(k+.5)*TAU/16.,y,r))
	all.sort()
	return (all[7]+all[8])*.5

# How far a porch or a plinth stands out beside the front door. An open door on
# one side does not count.
static func porch(f:Dictionary,r:float)->float:
	var out=INF
	for x in [-.3,.3]:
		var hit=f.solid.intersect_ray(Vector3(x,.08,f.box.end.z+1.),Vector3.FORWARD)
		out=minf(out,hit.position.z if !hit.is_empty() else -INF)
	return clampf(out,r,r+.4)

# Can one look in through the front?
static func open(f:Dictionary,r:float)->bool:
	if f.row.open!=null:return f.row.open
	for x in [-.08,.0,.08]:
		var hit=f.solid.intersect_ray(Vector3(x,.36,f.box.end.z+1.),Vector3.FORWARD)
		if !hit.is_empty() and hit.position.z>r*.8:return false
	return true

# The lowest point at the very end of an arm: a lamp's ring hangs there.
static func hook(f:Dictionary,i:int=0)->Vector3:
	var want:Vector3=f.row.hooks[i]
	if f.row.get("exact",false):return want
	var d=Vector3(want.x,.0,want.z).normalized()
	var high=f.box.end.y*.55
	var far=-INF
	for v in f.faces:
		if v.y>high:far=maxf(far,v.dot(d))
	var out=Vector3(0,INF,0)
	for v in f.faces:
		if v.y>high and v.dot(d)>far-.045 and v.y<out.y:out=v
	# A little back from the end, where a ring would rest.
	out-=d*.02
	return out if out.distance_to(want)<=f.row.reach else want

# Half the width of a shaft at this height.
static func stout(f:Dictionary,y:float,r:float)->float:
	var ring=slice(f.faces,y)
	return near(f,r,(ring.size.x+ring.size.y)*.25 if ring.size.x>.0 else NAN)

# Where a level plane cuts the triangles, as x and z.
static func slice(faces:PackedVector3Array,y:float)->Rect2:
	var out=Rect2()
	var first=true
	for i in range(0,faces.size(),3):
		for k in 3:
			var a=faces[i+k]
			var b=faces[i+(k+1)%3]
			if (a.y<y)==(b.y<y):continue
			var q=a.lerp(b,(y-a.y)/(b.y-a.y))
			out=Rect2(Vector2(q.x,q.z),Vector2.ZERO) if first else out.expand(Vector2(q.x,q.z))
			first=false
	return out

# How far below the middle it reaches when it lies like this.
static func low(f:Dictionary,b:Basis)->float:
	var out=INF
	for v in f.faces:out=minf(out,(b*v).y)
	return out

# What of a polygon of [point, uv, normal] lies at least d along n.
static func saw(ring:Array,n:Vector3,d:float)->Array:
	var cut=[]
	for k in ring.size():
		var p=ring[k]
		var q=ring[(k+1)%ring.size()]
		var dp=n.dot(p[0])-d
		var dq=n.dot(q[0])-d
		if dp>=.0:cut.append(p)
		if (dp>=.0)!=(dq>=.0):cut.append([0,1,2].map(func(j):return p[j].lerp(q[j],dp/(dp-dq))))
	return cut

# One bench of the table, by itself: a doorstep, or a seat before a house. As a
# child of o it is long along x, its top at `top`, what is too tall is dug in.
static func bench(c,o:Node3D,long:float,top:float,deep:float)->bool:
	var f=find(c,"bench_table")
	if f.is_empty():return false
	if !f.has("bench"):
		var a=f.mesh.surface_get_arrays(0)
		# The table is drawn a tenth lower and narrower than it came, a seat keeps
		# the shape it always had.
		var v:PackedVector3Array=Transform3D(Basis.from_scale(Vector3(.9,1.,1.)),Vector3.ZERO)*f.xf*(a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX]!=null else PackedInt32Array(range(v.size()))
		var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
		var normal:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var box=AABB()
		var first=true
		for i in range(0,idx.size(),3):
			var ring=[0,1,2].map(func(k):return [v[idx[i+k]],uv[idx[i+k]],normal[idx[i+k]]])
			if ring.any(func(q):return q[0].y>.171):continue
			# The rails that run on to the table are sawn off behind its legs, and
			# the low rail between the legs too: it would lie in the grass.
			ring=saw(ring,Vector3(0,0,-1),.18)
			var parts=[ring]
			if ring.all(func(q):return q[0].y<.09):parts=[saw(ring,Vector3(1,0,0),.3645),saw(ring,Vector3(-1,0,0),.3168)]
			for cut in parts:
				for k in range(1,cut.size()-1):
					for q in [cut[0],cut[k],cut[k+1]]:
						st.set_uv(q[1])
						st.set_normal(q[2])
						st.add_vertex(q[0])
						box=AABB(q[0],Vector3.ZERO) if first else box.expand(q[0])
						first=false
		st.index()
		st.generate_tangents()
		f.bench={"mesh":st.commit(),"box":box}
	var b:AABB=f.bench.box
	var m:MeshInstance3D=MeshInstance3D.new()
	m.mesh=f.bench.mesh
	m.material_override=f.mat
	o.add_child(m)
	# As it was painted: never pulled longer. A long seat is several of them side
	# by side, a hand apart, each a little out of line.
	var grow=deep/b.size.z
	var n=maxi(1,roundi(long/(b.size.x*grow)))
	if n==1:grow=minf(grow*1.2,long/b.size.x)
	else:grow=long/n/(b.size.x*1.02)
	for i in n:
		if i:
			m=MeshInstance3D.new()
			m.mesh=f.bench.mesh
			m.material_override=f.mat
			o.add_child(m)
		# The sawn side looks away from +z.
		var spot=Vector3((i-(n-1)*.5)*long/n,.0,.012*(i%2)*signf(n-1.))
		m.transform=Transform3D(Basis(Vector3.UP,PI+.035*(i%2)),spot)*Transform3D(Basis.from_scale(Vector3.ONE*grow),Vector3(0,top,0)-Vector3(b.get_center().x,b.end.y,b.get_center().z)*grow)
	return true

# A length of a model between two heights, sawn off clean at both ends: a log of
# a post, the rope of a bollard. Its middle is the origin, y runs along it.
static func cut(c,id:String,y0:float,y1:float)->Dictionary:
	var f=find(c,id)
	if f.is_empty():return {}
	var key="cut%.3f_%.3f"%[y0,y1]
	if f.has(key):return f[key]
	var a=f.mesh.surface_get_arrays(0)
	var v:PackedVector3Array=f.xf*(a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX]!=null else PackedInt32Array(range(v.size()))
	var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
	var normal:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var turn=f.xf.basis.orthonormalized()
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ends=[slice(f.faces,y0),slice(f.faces,y1)]
	var mid=Vector3((ends[0].get_center().x+ends[1].get_center().x)*.5,(y0+y1)*.5,(ends[0].get_center().y+ends[1].get_center().y)*.5)
	var wide=.0
	for i in range(0,idx.size(),3):
		var ring=[0,1,2].map(func(k):return [v[idx[i+k]],uv[idx[i+k]],turn*normal[idx[i+k]]])
		if ring.all(func(q):return q[0].y<y0) or ring.all(func(q):return q[0].y>y1):continue
		ring=saw(saw(ring,Vector3.UP,y0),Vector3.DOWN,-y1)
		for k in range(1,ring.size()-1):
			for q in [ring[0],ring[k],ring[k+1]]:
				st.set_uv(q[1])
				st.set_normal(q[2])
				st.add_vertex(q[0]-mid)
		# The sawn faces, from the middle of each end to its rim.
		for e in 2:
			var y=[y0,y1][e]
			var rim=ring.filter(func(q):return absf(q[0].y-y)<.0001)
			if rim.size()<2:continue
			var centre=Vector3(ends[e].get_center().x,y,ends[e].get_center().y)
			var out=Vector3.UP if e else Vector3.DOWN
			var tri=[centre,rim[0][0],rim[1][0]]
			if (tri[2]-tri[0]).cross(tri[1]-tri[0]).dot(out)<.0:tri=[tri[0],tri[2],tri[1]]
			for q in tri:
				st.set_uv(rim[0][1])
				st.set_normal(out)
				st.add_vertex(q-mid)
	wide=(ends[0].size.x+ends[0].size.y+ends[1].size.x+ends[1].size.y)*.125
	st.index()
	st.generate_tangents()
	f[key]={"mesh":st.commit(),"mat":f.mat,"long":y1-y0,"r":wide}
	return f[key]

# The part of the top that lies flat becomes a mesh of its own: a hide that can
# be struck. [the rest, the hide], the hide null if there is none.
static func split_top(f:Dictionary)->Array:
	var a=f.mesh.surface_get_arrays(0)
	var v:PackedVector3Array=f.xf*(a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
	var idx:PackedInt32Array=a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX]!=null else PackedInt32Array(range(v.size()))
	var rest=PackedInt32Array()
	var hide=PackedInt32Array()
	for i in range(0,idx.size(),3):
		var t=[v[idx[i]],v[idx[i+1]],v[idx[i+2]]]
		var flat=(t[2]-t[0]).cross(t[1]-t[0]).normalized().y>.8 and t.all(func(q):return absf(q.y-f.top)<.02)
		for k in 3:(hide if flat else rest).append(idx[i+k])
	if hide.is_empty():return [f.mesh,null]
	var out=[]
	for part in [rest,hide]:
		a[Mesh.ARRAY_INDEX]=part
		var m=ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		out.append(m)
	return out
