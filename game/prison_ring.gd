extends RefCounted

# The palisade of a prison, put together from single stakes: prison_stakes.glb
# holds the stakes of both finished models, each on its own axis with its half
# of the ropes left and right. The ring is
# rolled up here: x of a stake runs along it, z looks out of it, and the gate
# (prison_gate.gd) stands in the gap at 0.
const Prison=preload("res://prison.gd")
const Gate=preload("res://prison_gate.gd")
# n stakes, half the width of a piece, half the thickness of the wood, how deep
# the feet go and how much of the ring one falling part takes.
const KIND={
	"cell":{"n":24,"half":.195,"wood":.114,"deep":.10,"parts":8,"kit":18,"gap":.12},
	"pen":{"n":52,"half":.1172,"wood":.082,"deep":.44,"parts":1,"kit":5,"gap":.085}
}
# Heights of the two ropes on a piece of the cage.
const ROPES=[.346,.855]
static var stock={}

static func ready()->bool:return ResourceLoader.exists("res://models/prison_stakes.glb")

static func _stock(g,kind:String)->Array:
	if stock.has(kind):return stock[kind]
	var o=g.asset("prison_stakes")
	var list=[]
	for m in o.find_children("*","MeshInstance3D",true,false):
		if str(m.name).begins_with(kind):list.append([str(m.name),m.mesh])
	o.free()
	list.sort_custom(func(a,b):return a[0]<b[0])
	# The last stake of the cage was the end of its rope: nothing on its left.
	list=list.slice(0,KIND[kind].kit)
	stock[kind]=list.map(func(a):return a[1])
	return stock[kind]

# Metres along the ring from the middle of the gate to stake i.
static func places(kind:String,ring:float)->PackedFloat32Array:
	var k=KIND[kind]
	var first:float=Prison.HALF+Gate.KIND[kind].post+k.gap+k.wood
	var out=PackedFloat32Array()
	for i in k.n:out.append(lerpf(first,TAU*ring-first,i/float(k.n-1)))
	return out

# Where the wood stands, as circles in local() metres of a pen: [middle, half
# the thickness]. The tests ask with it whether anybody's feet are in the wood.
static func wood(kind:String,ring:float)->Array:
	var out=[]
	for x in places(kind,ring):out.append([Vector2(ring*sin(x/ring),ring*cos(x/ring)),KIND[kind].wood])
	var thick:float=Gate.KIND[kind].post
	for side in [-1.,1.]:out.append([Vector2((Prison.HALF+thick*.5)*side,ring),thick*.5])
	return out

# The cages of mission 8: parts of three stakes that can fall by themselves.
# low(x,z) is how far a point of the ring lies under the middle of the cage.
# Returns [{mesh, at, half}] in the metres of the cage, the gate towards f.
static func parts(g,kind:String,ring:float,f:Vector2,low:Callable,seed0:int)->Array:
	var k=KIND[kind]
	var kit=_stock(g,kind)
	if kit.is_empty():return []
	var line=places(kind,ring)
	var turn=atan2(f.x,f.y)
	var deep=PackedFloat32Array()
	for j in 96:
		var a=TAU*j/96.+turn
		deep.append(low.call(sin(a),cos(a)))
	var out=[]
	var each=int(ceil(k.n/float(k.parts)))
	var step=(line[1]-line[0])*.5
	var end=line[0]-Prison.HALF-Gate.KIND[kind].post*.5
	for part in k.parts:
		var pack=[]
		pack.resize(Mesh.ARRAY_MAX)
		var points=PackedVector3Array()
		var normals=PackedVector3Array()
		var uv=PackedVector2Array()
		var index=PackedInt32Array()
		var bottom=INF
		var top=-INF
		var middle=.0
		var count=0
		for i in range(part*each,mini(k.n,part*each+each)):
			var data=kit[(i*7+seed0*5)%kit.size()].surface_get_arrays(0)
			var from=points.size()
			var p0=data[Mesh.ARRAY_VERTEX]
			var n0=data[Mesh.ARRAY_NORMAL]
			var left=end if i==0 else step
			var right=end if i==k.n-1 else step
			for j in p0.size():
				var p:Vector3=p0[j]
				var x=p.x
				# Between the stakes there is only rope: it reaches to the next one.
				# Torn ends of old knots beside a stake are pressed against its side.
				var off=minf(absf(p.y-ROPES[0]),absf(p.y-ROPES[1]))
				# So is what hangs behind the rope.
				if absf(x)>k.wood:x=lerpf(x,signf(x)*(k.wood+.004),maxf(smoothstep(.040,.052,off),1.-smoothstep(.03,.05,p.z)))
				if x>k.wood:x=k.wood+(x-k.wood)*(right-k.wood)/(k.half-k.wood)
				elif x<-k.wood:x=-k.wood+(x+k.wood)*(left-k.wood)/(k.half-k.wood)
				var a=(line[i]+x)/ring+turn
				var s=sin(a)
				var c=cos(a)
				var q=fposmod(a-turn,TAU)*96./TAU
				var drop=lerpf(deep[int(q)%96],deep[(int(q)+1)%96],q-floorf(q))
				var y=p.y-drop-k.deep-.14*(1.-smoothstep(.0,.3,p.y))
				points.append(Vector3((ring+p.z)*s,y,(ring+p.z)*c))
				var n:Vector3=n0[j]
				normals.append(Vector3(n.x*c+n.z*s,n.y,n.z*c-n.x*s))
				bottom=minf(bottom,y)
				top=maxf(top,y)
			uv.append_array(data[Mesh.ARRAY_TEX_UV])
			for j in data[Mesh.ARRAY_INDEX]:index.append(from+j)
			middle+=line[i]
			count+=1
		var angle=middle/count/ring+turn
		var at=Vector3(ring*sin(angle),(bottom+top)*.5,ring*cos(angle))
		for j in points.size():points[j]-=at
		pack[Mesh.ARRAY_VERTEX]=points
		pack[Mesh.ARRAY_NORMAL]=normals
		pack[Mesh.ARRAY_TEX_UV]=uv
		pack[Mesh.ARRAY_INDEX]=index
		var mesh=ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,pack)
		out.append({"mesh":mesh,"at":at,"half":(top-bottom)*.5})
	return out

# The pen of the long match: many thin stakes that never fall, so every kind of
# them is drawn in one go. low as above, chance(i) between 0 and 1.
static func crowd(g,parent:Node3D,kind:String,ring:float,f:Vector2,low:Callable,mat,chance:Callable):
	var k=KIND[kind]
	var kit=_stock(g,kind)
	var line=places(kind,ring)
	var turn=atan2(f.x,f.y)
	var rows=[]
	for i in kit.size():rows.append([])
	var last=-1
	for i in k.n:
		var pick=int(chance.call(i)*kit.size())%kit.size()
		if pick==last:pick=(pick+2)%kit.size()
		last=pick
		var a=line[i]/ring+turn
		var s=sin(a)
		var c=cos(a)
		var here=low.call(s,c)
		# The rails run on to the next stake whatever the ground does.
		var b=.04
		var lean=-(low.call(sin(a+b),cos(a+b))-low.call(sin(a-b),cos(a-b)))/(2.*b*ring)
		var basis=Basis(Vector3(c,clampf(lean,-.5,.5),-s),Vector3.UP*(.95+.13*chance.call(i+60)),Vector3(s,.0,c))
		# Whatever its height, the rails stay where they are.
		var y=-here-k.deep-.70*(basis.y.y-1.)
		rows[pick].append(Transform3D(basis,Vector3(ring*s,y,ring*c)))
	var nodes=[]
	for i in kit.size():
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=kit[i]
		mm.instance_count=rows[i].size()
		for j in rows[i].size():mm.set_instance_transform(j,rows[i][j])
		var o=MultiMeshInstance3D.new()
		o.multimesh=mm
		o.material_override=mat
		parent.add_child(o)
		nodes.append(o)
	return nodes

# The rails of the pen: a pole from stake to stake where their ropes are, and
# on to both posts of the gate. One piece, cut from the same beam as the gate.
const RAIL={"high":.505,"out":.085,"thick":.62}
static func rails(g,parent:Node3D,kind:String,ring:float,f:Vector2,low:Callable,mat):
	if Gate._shapes(g,kind).is_empty():return null
	var line=places(kind,ring)
	var turn=atan2(f.x,f.y)
	var side:float=Prison.HALF+Gate.KIND[kind].post*.5
	var spots=[]
	for x in [side]+Array(line)+[TAU*ring-side]:
		var a=x/ring+turn
		var r=ring+(RAIL.out if spots.size()>0 and spots.size()<=line.size() else .02)
		spots.append(Vector3(r*sin(a),RAIL.high-low.call(sin(a),cos(a)),r*cos(a)))
	var out=Gate._sheet()
	for i in spots.size()-1:
		# Each pole runs a little past its stake, no two of them quite in line.
		var on=(spots[i+1]-spots[i]).normalized()*.03
		var lift=Vector3.UP*(.007 if i%2 else -.007)
		Gate.Yard.span(out,Gate.shapes.kit.beam,spots[i]-on+lift,spots[i+1]+on+lift,RAIL.thick,i*1.3,.82)
	var o=MeshInstance3D.new()
	o.mesh=Gate._mesh(out)
	o.material_override=mat
	parent.add_child(o)
	return o
