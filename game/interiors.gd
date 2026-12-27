extends RefCounted
# What one sees through an open door: a real floor over the ground, and the few
# things of whoever lives there. Only a picture. It follows from the place of the
# house, so nothing of it is saved and nobody asks it anything.
#
# A room is one mesh with one paint, so one draw for a house. It hangs under the
# node of the house and shakes, fades and falls with it. Nothing runs per frame.
# The pieces (models/room_kit.glb) are cut out of models the game already had; Mats and floors are flat painted ground.
#
# The rooms, in the units of the model. r: the inner wall, x: half the doorway,
# z: where the doorway ends outside, top: the ceiling,
# slab: a stone floor the model has itself, sunk in the ground: ours stays above it.
const ROOMS={
	"house":{"r":.545,"x":.175,"z":.655,"top":.50,"gap":.44,"slab":-.080,"floor":"earth"},
	"hall":{"r":.382,"x":.122,"z":.440,"top":.62,"gap":.40,"slab":-9.,"floor":"planks"}}
# Sizes in metres, an adult is half a metre tall: a barrel to the hip, a table to
# the thigh. at: x to the right, z to the door, in parts of the inner wall.
const SIZE={"barrel":.72,"basket":.50,"jar0":.86,"jar1":.86,"jar2":.86,"vat":.62,"table":.225,"bench":.24,"lantern":.14,"ring":.30,"log":.30,"cloth":.50}
const FAR=48.
# [piece, x, z, turn, height, size]. The way in stays free: people walk out of here.
const SETS={
	"lodge":[
		[["ring",.06,.0,.3],["mat3",.0,.45,.0],["barrel",-.44,-.60,.4],["jar0",-.17,-.78,.0],["jar2",.13,-.76,1.],["basket",.42,-.58,.7],["mat0",.66,.10,1.45],["lamp",-.30,-.22,.2]],
		[["mat1",-.26,-.42,1.50],["mat3",.12,-.50,1.62],["ring",.20,.24,1.1],["jar1",.50,-.60,.4],["jar0",.66,-.42,2.],["logs",-.66,.10,.2],["lamp",.20,-.18,.6]],
		[["bench",.0,-.72,.04],["ring",-.06,.10,2.2],["barrel",.62,-.42,1.2],["basket",-.60,-.40,.2],["jar2",-.27,-.43,.9],["mat2",-.68,.24,1.75],["lamp",.32,-.30,.9]],
		[["mat4",.0,.16,.10],["barrel",.36,-.68,.1],["barrel",.66,-.40,1.9],["logs",-.50,-.46,.75],["jar1",-.18,-.80,.5],["basket",.70,.02,1.3],["lamp",-.24,-.40,.4]]],
	"lodge2":[
		[["mat4",-.02,.20,.06],["bench",-.10,-.74,-.03],["barrel",.48,-.60,.4],["jar0",.74,-.36,.0],["basket",-.62,-.44,.7],["jar2",-.70,-.08,.2],["mat1",.68,.18,1.45],["lamp",.14,-.30,.2]],
		[["ring",.02,.18,.3],["mat0",-.39,-.44,1.42],["mat3",-.03,-.57,1.57],["mat1",.34,-.48,1.72],["barrel",.72,-.18,.8],["jar1",-.74,-.10,.4],["lamp",-.12,-.26,.6]]],
	"hall":[
		[["table",.0,-.30,.0],["barrel",-.73,-.18,.4],["barrel",.74,-.10,1.4],["basket",.62,.36,.7],["jar0",-.70,.24,.7],["mat5",.0,.40,.0],["lamp",.0,-.24,.2]],
		[["table",.12,-.28,1.50],["barrel",-.52,-.50,.4],["barrel",-.73,-.10,1.2],["jar0",.68,-.42,.6],["jar1",.76,-.10,2.],["logs",-.57,.40,.1],["mat4",.12,.50,.0],["lamp",.10,-.12,.2]],
		[["mat5",.0,.18,.0],["bench",.0,-.80,.0],["ring",.0,-.36,1.2],["barrel",.62,-.42,.4],["basket",-.62,-.44,.7],["jar2",-.77,-.10,.6],["lamp",.36,-.10,.2]]],
	"hearth":[
		[["ring",.0,-.02,.5,.0,1.18],["mat0",.0,.50,.0],["bench",.0,-.76,.0],["barrel",-.60,-.48,.4],["jar0",-.76,-.14,.6],["barrel",.64,-.44,1.6],["jar1",.78,-.12,.2],["basket",.70,.16,.7],["logs",-.64,.26,.4],["lamp",.0,-.50,.2]],
		[["mat4",.0,.22,.0],["table",.0,-.38,.0],["barrel",-.74,-.24,.4],["barrel",.72,-.30,1.4],["basket",-.66,.16,.7],["jar0",.70,.10,.7],["lamp",.0,-.34,.2]]],
	"dye":[
		[["vat",-.32,-.32,.4,.0,1.,"blue"],["vat",.34,-.34,2.1,.0,.92,"red"],["line",.0,-.76,.0],["jar0",-.72,.04,.3],["jar1",.02,-.02,1.2],["jar2",.70,-.06,.8],["mat1",.0,.42,.0],["lamp",.02,-.20,.2]],
		[["vat",.26,-.30,.9,.0,1.,"plum"],["line",.0,-.76,.0],["jar0",-.16,-.32,.3],["jar1",-.42,-.14,.9],["jar2",-.44,-.48,1.9],["basket",-.72,.18,.7],["mat3",.68,.16,1.5],["mat0",.0,.40,.0],["lamp",-.14,-.26,.2]]]}
const DYES={"blue":Color(.10,.24,1.05),"red":Color(1.05,.13,.06),"plum":Color(.52,.14,.78)}
static var kit={}
static var rooms={}
static var paint:ShaderMaterial

static func ready(g)->bool:
	if paint:
		g.mats.room=paint
		return true
	if !ResourceLoader.exists("res://models/room_kit.glb"):return false
	var o=load("res://models/room_kit.glb").instantiate()
	for m in o.find_children("*","MeshInstance3D",true,false):
		var a=m.mesh.surface_get_arrays(0)
		var wide=.0
		for v in a[Mesh.ARRAY_VERTEX]:wide=maxf(wide,Vector2(v.x,v.z).length())
		kit[str(m.name)]={"v":a[Mesh.ARRAY_VERTEX],"n":a[Mesh.ARRAY_NORMAL],"uv":a[Mesh.ARRAY_TEX_UV],"i":a[Mesh.ARRAY_INDEX],"wide":wide,"tall":m.mesh.get_aabb().end.y}
	o.free()
	paint=ShaderMaterial.new()
	paint.shader=preload("res://room.gdshader")
	paint.set_shader_parameter("map",load("res://models/room_kit_paint.jpg"))
	g.mats.room=paint
	return true

# The house stands: give it its floor and its things. Called again after an
# extension, the same room gets more to show.
static func furnish(g,node:Node3D,kind:String):
	if !ready(g):return
	var body=node.get_child(0)
	if !(body is MeshInstance3D):return
	var size=node.transform.basis.x.length()
	var room=of(node)
	if !room:room=_hang(node)
	room.mesh=mesh(kind,size*body.scale.x,_plot(g,node,SETS[kind].size()))
	room.set_meta("room",kind)
	room.set_meta("wide",[1.,body.scale.x])
	settle(g,node)

# The floor alone, for a house that is still timber.
static func ground(g,node:Node3D,kind:String)->MeshInstance3D:
	kind={"lodge":"lodge","dyehouse":"dye","hall":"hall"}.get(kind,"")
	if kind=="" or !ready(g):return null
	var size=1.44 if kind=="hall" else 1.045
	var room=_hang(node)
	room.mesh=mesh(kind,size,-1)
	room.set_meta("room",kind)
	room.set_meta("wide",[size,1.])
	settle(g,node)
	return room

# The ground under it may have moved: lay the floor on it again.
static func settle(g,node:Node3D):
	var room=of(node)
	if !room:return
	# Heights lie half a metre apart. Nothing moved: nothing to do.
	var w=g.world
	var p=(w.coords(node.transform.origin)*2.).round()
	var ground0=PackedFloat32Array()
	for y in range(-2,3):
		for x in range(-2,3):ground0.append(w.altitude((p+Vector2(x,y))*.5))
	if room.has_meta("ground") and room.get_meta("ground")==ground0:return
	room.set_meta("ground",ground0)
	var k=room.get_meta("wide")
	var grow=Transform3D(Basis.from_scale(Vector3.ONE*k[0]),Vector3.ZERO)
	room.transform=grow*lie(g.world,node.transform*grow,ROOMS[_shape(room.get_meta("room"))],k[1])

# While its walls are not up yet a room shows its bare floor.
static func empty(g,node:Node3D,bare:bool,laid:bool):
	var room=of(node)
	if room:room.visible=laid
	if !room or room.get_meta("bare",false)==bare:return
	room.set_meta("bare",bare)
	var kind=room.get_meta("room")
	room.mesh=mesh(kind,node.transform.basis.x.length()*node.get_child(0).scale.x,-1 if bare else _plot(g,node,SETS[kind].size()))

static func of(node:Node3D)->MeshInstance3D:
	return node.get_node_or_null("Room")

static func _hang(node)->MeshInstance3D:
	var room=MeshInstance3D.new()
	room.name="Room"
	room.material_override=paint
	room.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	room.visibility_range_end=FAR
	node.add_child(room)
	return room

static func _shape(kind)->String:
	return "hall" if kind in ["hall","hearth"] else "house"

# Which set stands in it follows from the plot, so it is the same after a load.
static func _plot(g,node,n:int)->int:
	var p=g.world.coords(node.transform.origin)
	return posmod(hash(Vector2i((p*4.).round())),n*2)

# The ground under a house may lean a little. The floor leans with it and stays
# clear of its highest point; what stands on it stands upright.
static func lie(w,pose:Transform3D,shape:Dictionary,k:float)->Transform3D:
	var back=pose.affine_inverse()
	var size=pose.basis.x.length()
	var list=[]
	for q in [Vector2.ZERO,Vector2(-shape.x,shape.z),Vector2(shape.x,shape.z),Vector2(.0,shape.z)]:list.append(q)
	# Close together: a low hump between two points came up through the floor.
	for ring in [.3,.55,.8,1.03]:
		for i in 14:list.append(Vector2.from_angle((i+ring)*TAU/14.)*shape.r*ring)
	var xx=.0;var zz=.0;var xz=.0;var xy=.0;var zy=.0;var my=.0
	var mid=Vector2.ZERO
	var rows=[]
	for q in list:
		var at=pose*Vector3(q.x*k,.0,q.y*k)
		var y=(back*w.spot(w.coords(at))).y
		rows.append(y)
		my+=y/list.size()
		mid+=q*k/list.size()
	for i in list.size():
		var d=list[i]*k-mid
		var y=rows[i]-my
		xx+=d.x*d.x;zz+=d.y*d.y;xz+=d.x*d.y;xy+=d.x*y;zy+=d.y*y
	var det=maxf(.000001,xx*zz-xz*xz)
	var a=(xy*zz-zy*xz)/det
	var b=(zy*xx-xy*xz)/det
	var lift=-INF
	for i in list.size():lift=maxf(lift,maxf(rows[i],shape.slab*k)-a*list[i].x*k-b*list[i].y*k)
	return Transform3D(Basis(Vector3(k,a*k,.0),Vector3(.0,k,.0),Vector3(.0,b*k,k)),Vector3(.0,lift+.020/size,.0))

# --- one room -------------------------------------------------------------------------
class Build:
	var v=PackedVector3Array()
	var n=PackedVector3Array()
	var uv=PackedVector2Array()
	var glow=PackedVector2Array()
	var c=PackedColorArray()
	var i=PackedInt32Array()
	var lamps=[]   # [where, how strong]
	var feet=[]    # [where, how wide]
	func light(p:Vector3,up:Vector3)->float:
		var sum=.0
		for l in lamps:
			var d=l[0]-p
			var r=d.length()
			sum+=l[1]*maxf(.12,up.dot(d/maxf(r,.001)))/(1.+r*r*22.)
		return minf(sum,1.5)
	func shade(p:Vector3)->float:
		var out=1.
		for f in feet:out=minf(out,.42+.58*smoothstep(f[1]*.72,f[1]+.055,Vector2(p.x,p.z).distance_to(f[0])))
		return out
	func corner(p,up,at,tone,hot=.0):
		v.append(p);n.append(up);uv.append(at);c.append(tone);glow.append(Vector2(light(p,up),hot))
		return v.size()-1
	# Four corners round, seen from the side their normal looks to.
	func quad(p:Array,up:Vector3,at:Array,tone:Color):
		var k=[]
		for j in 4:k.append(corner(p[j],up,at[j],tone))
		var turned=(p[1]-p[0]).cross(p[2]-p[0]).dot(up)>.0
		for t in ([0,2,1,0,3,2] if turned else [0,1,2,0,2,3]):i.append(k[t])
	func piece(row:Dictionary,pose:Transform3D,tone=Color.WHITE,hot=Callable()):
		var from=v.size()
		var turn=pose.basis.inverse().transposed()
		for j in row.v.size():
			var up=(turn*row.n[j]).normalized()
			var p=pose*row.v[j]
			var low=.62+.38*smoothstep(.0,.10,row.v[j].y/maxf(.01,row.tall)) if pose.basis.y.y>.0 else 1.
			corner(p,up,row.uv[j],Color(tone.r*low,tone.g*low,tone.b*low),hot.call(row.v[j]) if hot.is_valid() else .0)
		for j in row.i:i.append(from+j)
	func done()->ArrayMesh:
		var arrays=[]
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX]=v
		arrays[Mesh.ARRAY_NORMAL]=n
		arrays[Mesh.ARRAY_TEX_UV]=uv
		arrays[Mesh.ARRAY_TEX_UV2]=glow
		arrays[Mesh.ARRAY_COLOR]=c
		arrays[Mesh.ARRAY_INDEX]=i
		var out=ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
		return out

const EARTH=Rect2(.004,.004,.492,.492)
const PLANKS=Rect2(.502,.002,.496,.496)
const CLAY=Rect2(.502,.754,.496,.242)

static func mesh(kind:String,size:float,pick:int)->ArrayMesh:
	var key="%s %d %.2f"%[kind if pick>=0 else _shape(kind),pick,size]
	if !rooms.has(key):rooms[key]=_make(kind,size,pick)
	return rooms[key]

static func _make(kind,size,pick)->ArrayMesh:
	var shape=ROOMS[_shape(kind)]
	var b=Build.new()
	var r:float=shape.r
	# The second half of the plots has the same rooms the other way round.
	var set0=SETS[kind][pick%SETS[kind].size()].duplicate(true) if pick>=0 else []
	if pick>=SETS[kind].size():
		for row in set0:
			row[1]=-row[1]
			row[3]=-row[3]
	# Small huts get a little less of everything.
	var fit=clampf(r*size/.55,.84,1.)/size
	for row in set0:
		var at=Vector3(row[1]*r,.0,row[2]*r)
		if row[0]=="ring":b.lamps.append([at+Vector3(0,.13*fit,0),1.05])
		elif row[0]=="lamp":b.lamps.append([at+Vector3(0,_hook(shape,size)-.09*fit,0),1.0 if shape.floor=="planks" else .80])
		if kit.has(row[0]) and row[0]!="lantern":b.feet.append([Vector2(at.x,at.z),kit[row[0]].wide*SIZE.get(row[0],.3)*fit*(.55 if row[0] in ["table","bench"] else .86)])
	_floor(b,shape,size,pick<0)
	_step(b,shape,size)
	if pick<0:return b.done()
	_wall(b,shape)
	for row in set0:
		var at=Vector3(row[1]*r,.0,row[2]*r)
		var turn=Basis(Vector3.UP,row[3])
		var name0:String=row[0]
		var grow=fit*(row[5] if row.size()>5 else 1.)
		if name0.begins_with("mat"):_mat(b,int(name0.right(1)),at,turn,fit)
		elif name0=="lamp":
			var hook=_hook(shape,size)
			var tall=kit.lantern.tall*SIZE.lantern*fit
			b.piece(kit.lantern,Transform3D(turn.scaled(Vector3.ONE*SIZE.lantern*fit),at+Vector3(0,hook-tall,0)),Color.WHITE,func(p):return 1. if p.y>.12 and p.y<.50 else .0)
			# Its cord goes up to the roof.
			b.piece(kit.log,Transform3D(Basis.from_scale(Vector3(.06*fit,shape.top+.06-hook,.06*fit)),at+Vector3(0,hook-.006,0)),Color(.55,.45,.35))
		elif name0=="logs":
			for j in 6:
				var up=[0,0,0,1,1,2][j]
				var x=[-1.,.0,1.,-.5,.5,.0][j]
				var lie0=turn*Basis(Vector3.RIGHT,PI*.5)*Basis(Vector3.UP,j*1.3)
				b.piece(kit.log,Transform3D(lie0*Basis.from_scale(Vector3(.40,.27,.40)*fit),at+turn*Vector3(x*.052*fit,(.026+up*.044)*fit,(-.135+.012*(j%3))*fit)),Color(1.15,1.,.85) if j%2 else Color.WHITE)
		elif name0=="line":
			# Dyed cloth on a pole along the back wall.
			var high=.49*fit
			b.piece(kit.log,Transform3D(Basis(Vector3.BACK,PI*.5)*Basis.from_scale(Vector3(.26,.54,.26)*fit),at+Vector3(.27*fit,high,.03*fit)))
			for j in 3:
				var row0=kit["cloth%d"%j]
				b.piece(row0,Transform3D(Basis(Vector3.UP,PI*.5)*Basis.from_scale(Vector3.ONE*SIZE.cloth*fit),at+Vector3((j-1)*.170*fit,high+.012*fit-row0.tall*SIZE.cloth*fit,.03*fit)))
		else:
			var glow=Callable()
			if name0=="ring":glow=func(p):return 1.-smoothstep(.12,.34,Vector2(p.x,p.z).length())
			b.piece(kit[name0],Transform3D(turn*Basis.from_scale(Vector3(.80 if name0=="bench" else 1.,1.,1.)*SIZE[name0]*grow),at),Color(1.35,1.5,1.4) if name0 in ["bench","table"] else Color.WHITE,glow)
			if name0=="vat":
				# The dye in it.
				b.piece(kit.vatdye,Transform3D(turn.scaled(Vector3.ONE*SIZE.vat*grow),at),DYES[row[6]])
	return b.done()

# How high a lamp hangs: under the roof, beside the way in.
static func _hook(shape,size)->float:
	return minf(shape.top-.02,.60/size)

static func _tile(rect:Rect2,shape,x:float,z:float)->Vector2:
	return rect.position+rect.size*(Vector2(x,z)/(shape.r*1.06)*.5+Vector2(.5,.5)).clamp(Vector2.ZERO,Vector2.ONE)

# The way in ends on a step: round timber laid from post to post, down into the
# ground, and one worn board on top. The ground under a house leans, so more of the
# timber shows on one side; a bare painted face there looked like a cut.
const LOGS=3
static func _front(shape)->float:
	return shape.z-.015

static func _step(b,shape,size):
	var x0:float=shape.x+.02
	var thick=.027/size
	var front=_front(shape)
	for j in LOGS:
		var lie0=Basis(Vector3.BACK,PI*.5)*Basis(Vector3.UP,.9+j*2.1)
		var at=Vector3(x0,-.004-thick*(1.+j*1.86),front-thick-.004*j)
		b.piece(kit.log,Transform3D(lie0*Basis.from_scale(Vector3(thick/.056,x0*2./1.008,thick/.056)),at),[Color(1.18,1.04,.88),Color(1.,.90,.78),Color(.86,.78,.70)][j])
	b.piece(kit.plank,Transform3D(Basis.from_scale(Vector3((shape.x*2.+.05)/.86,.55,.56)),Vector3(.0,-.010,front-.042)))

static func _floor(b,shape,size,skirt:bool):
	var rect=EARTH if shape.floor=="earth" else PLANKS
	var rim:float=shape.r+.022
	var turns=28
	var rings=9
	var ids=[]
	for j in rings+1:
		var line=[]
		for k in turns:
			var a=k*TAU/turns
			var p=Vector3(sin(a),.0,cos(a))*rim*j/rings
			var s=b.shade(p)
			line.append(b.corner(p,Vector3.UP,_tile(rect,shape,p.x,p.z),Color(s,s,s)))
		ids.append(line)
	for j in rings:
		for k in turns:
			var e=(k+1)%turns
			for t in [ids[j][k],ids[j+1][e],ids[j+1][k],ids[j][k],ids[j][e],ids[j+1][e]]:b.i.append(t)
	# Through the doorway, and down in front of it.
	var x0:float=shape.x+.02
	var z0:float=sqrt(rim*rim-x0*x0)-.02
	var steps=4
	var front=_front(shape)-.02
	for j in steps:
		var a=lerpf(z0,front,float(j)/steps)
		var e=lerpf(z0,front,float(j+1)/steps)
		var row=[Vector3(-x0,-.0006,a),Vector3(x0,-.0006,a),Vector3(x0,-.0006,e),Vector3(-x0,-.0006,e)]
		# The paint of the way in goes on where that of the round ends.
		b.quad(row,Vector3.UP,row.map(func(p):return _tile(rect,shape,p.x,shape.r*.96-absf(p.z-shape.r*.96))),Color(.92,.92,.92))
	var deep=.14/size
	var clay=func(u,v0):return CLAY.position+CLAY.size*Vector2(u,v0)
	# Behind the timber of the step: dark.
	b.quad([Vector3(-x0,.0,front),Vector3(x0,.0,front),Vector3(x0,-deep,front),Vector3(-x0,-deep,front)],Vector3.BACK,[clay.call(.1,.7),clay.call(.4,.7),clay.call(.4,.95),clay.call(.1,.95)],Color(.22,.20,.18))
	if !skirt:return
	for side in [-1.,1.]:
		b.quad([Vector3(side*x0,.0,z0),Vector3(side*x0,.0,front),Vector3(side*x0,-deep,front),Vector3(side*x0,-deep,z0)],Vector3.RIGHT*side,[clay.call(.1,.7),clay.call(.4,.7),clay.call(.4,.95),clay.call(.1,.95)],Color(.8,.8,.8))
	for k in turns:
		var a=Vector3(sin(k*TAU/turns),.0,cos(k*TAU/turns))
		var e=Vector3(sin((k+1)*TAU/turns),.0,cos((k+1)*TAU/turns))
		var down=Vector3(0,-deep,0)
		b.quad([a*rim,e*rim,e*rim+down,a*rim+down],((a+e)*.5).normalized(),[clay.call(k/29.,.7),clay.call((k+1)/29.,.7),clay.call((k+1)/29.,.95),clay.call(k/29.,.95)],Color(.8,.8,.8))

# Smoked clay inside the wall, open where the door is. It carries the light of the fire.
static func _wall(b,shape):
	var turns=26
	var rim:float=shape.r-.006
	var from:float=shape.gap
	var levels=[-.03,.10,.22,.36,shape.top]
	for k in turns:
		var a0=lerpf(from,TAU-from,float(k)/turns)
		var a1=lerpf(from,TAU-from,float(k+1)/turns)
		var d0=Vector3(sin(a0),.0,cos(a0))
		var d1=Vector3(sin(a1),.0,cos(a1))
		for j in levels.size()-1:
			var low=Vector3(0,levels[j],0)
			var high=Vector3(0,levels[j+1],0)
			var v0=1.-levels[j]/shape.top*.96-.03
			var v1=1.-levels[j+1]/shape.top*.96-.03
			var at=[]
			for q in [[k,v0],[k+1,v0],[k+1,v1],[k,v1]]:at.append(CLAY.position+CLAY.size*Vector2(.01+.98*q[0]/turns,clampf(q[1],.0,1.)))
			b.quad([d0*rim+low,d1*rim+low,d1*rim+high,d0*rim+high],-((d0+d1)*.5).normalized(),at,Color(.80,.80,.80))

static func _mat(b,pick:int,at:Vector3,turn:Basis,fit:float):
	var half=Vector2(.215,.082)*fit
	var y=.009*fit
	var rect=Rect2(.5+.25*(pick/3)+.002,.5+(pick%3)*171./2048.+.002,.246,166./2048.)
	var row=[]
	for q in [Vector2(-1,-1),Vector2(1,-1),Vector2(1,1),Vector2(-1,1)]:row.append(at+turn*Vector3(q.x*half.x,y,q.y*half.y))
	var uv=[rect.position,rect.position+Vector2(rect.size.x,0),rect.end,rect.position+Vector2(0,rect.size.y)]
	b.quad(row,Vector3.UP,uv,Color.WHITE)
	for j in 4:
		var e=(j+1)%4
		var out=((row[j]+row[e])*.5-at-Vector3(0,y,0)).normalized()
		b.quad([row[j],row[e],row[e]-Vector3(0,y+.004,0),row[j]-Vector3(0,y+.004,0)],out,[uv[j],uv[e],uv[e].lerp(rect.get_center(),.06),uv[j].lerp(rect.get_center(),.06)],Color(.6,.6,.6))
