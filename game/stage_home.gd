extends RefCounted
# What the last scenes of the game are built from: a house with two doors, a
# long table with one empty place, a shore post for two lamps, small wet
# prints. Scenery on c.stage, gone with the scene. Local +z is the front.
const S=preload("res://stagecraft.gd")
const M=preload("res://stage_models.gd")

# --- a wall that bends -------------------------------------------------------
static func slab(st:SurfaceTool,a0:float,a1:float,y0:float,y1:float,r0:float,r1:float):
	var n=maxi(1,ceili((a1-a0)/.09))
	var ring=[]
	for i in n+1:
		var a=lerpf(a0,a1,float(i)/n)
		var d=Vector3(sin(a),.0,cos(a))
		ring.append([d*r0+Vector3(0,y0,0),d*r1+Vector3(0,y0,0),d*r1+Vector3(0,y1,0),d*r0+Vector3(0,y1,0)])
	for i in n:
		for k in 4:
			var a=ring[i][k]
			var b=ring[i][(k+1)%4]
			var a2=ring[i+1][k]
			var b2=ring[i+1][(k+1)%4]
			for v in [a,b,a2,b,b2,a2]:st.add_vertex(v)
	for e in [0,n]:
		var q=ring[e]
		for v in [q[0],q[1],q[2],q[0],q[2],q[3]]:st.add_vertex(v)

# doors at the front (+z, the sea) and at the back. Returns {"node","xf",
# "table" (a place for a lamp), "step" (map point), "panes"}.
static func two_doors(c,p:Vector2,yaw:float,size:float=1.)->Dictionary:
	var o=S.node(c,S.at(c,p,yaw))
	o.basis=o.basis.scaled_local(Vector3.ONE*size)
	o.set_meta("probe","TWODOORS")
	var art=M.find(c,"two_door_house")
	if !art.is_empty():return _finished_house(c,o,art,p,yaw,size)
	var r=1.08
	var half=.235
	var tall=.84
	var door=.68
	var gap=asin(half/r)
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	slab(st,gap,PI-gap,-.4,tall,r-.085,r)
	slab(st,PI+gap,TAU-gap,-.4,tall,r-.085,r)
	for a in [.0,PI]:slab(st,a-gap,a+gap,door,tall,r-.085,r)
	st.generate_normals()
	var clay=S.shade("res://stage_clay.gdshader",{"tall":tall})
	S.part(o,st.commit(),clay,Vector3.ZERO)
	S.part(o,S.rod(r-.02,r-.02,.44,40),S.paint(Color(.2,.135,.085),1.),Vector3(0,-.2,0))
	# Straw in four courses, each a little ragged at its edge.
	st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows=[[1.42,.70,1.0,1.10],[1.14,.97,.72,1.34],[.86,1.21,.42,1.58],[.54,1.47,.05,1.82]]
	var seg=72
	for k in rows.size():
		var q=rows[k]
		var edge=[]
		for i in seg+1:
			var j=i%seg
			var jag=.022*sin(j*2.7+k)+.018*sin(j*7.3+k*2.)+.012*sin(j*17.1)
			var a=TAU*i/seg
			var d=Vector3(sin(a),.0,cos(a))
			edge.append([d*q[2]+Vector3(0,q[3],0),d*(q[0]+jag)+Vector3(0,q[1]-jag*.7,0),d*(q[0]+jag-.06)+Vector3(0,q[1]-jag*.7-.055,0)])
		for i in seg:
			for pair in [[0,1],[1,2]]:
				var y0=.0 if pair[0]==0 else .85
				var y1=.85 if pair[0]==0 else 1.
				for v in [[i,pair[0],y0],[i,pair[1],y1],[i+1,pair[0],y0],[i,pair[1],y1],[i+1,pair[1],y1],[i+1,pair[0],y0]]:
					st.set_uv(Vector2(float(v[0])/seg,v[2]))
					st.set_uv2(Vector2((k+.5)/4.,.0))
					st.add_vertex(edge[v[0]][v[1]])
	st.generate_normals()
	S.part(o,st.commit(),S.shade("res://stage_thatch.gdshader"),Vector3.ZERO)
	var wood=S.paint(S.WOOD,.95)
	S.part(o,S.rod(.05,.035,.2,9),wood,Vector3(0,1.86,0))
	for k in 14:
		var a=TAU*(k+.5)/14.
		S.part(o,S.rod(.018,.014,.5,6),wood,Vector3(sin(a)*1.17,.80,cos(a)*1.17),Vector3(PI*.5-.62,a,.0))
	# Frames, and the two doors standing open.
	for front in [1.,-1.]:
		for x in [-1.,1.]:S.part(o,S.block(Vector3(.05,door+.04,.12)),wood,Vector3(x*(half+.012),door*.5,front*(r-.05)))
		S.part(o,S.block(Vector3(half*2.+.17,.06,.13)),wood,Vector3(0,door+.03,front*(r-.05)))
		_leaf(o,front,r)
	# One small window to the side, with a cross of wood.
	var pane=S.paint(Color(1.,.62,.24),1.,.02)
	for side in [1.,-1.]:_window(o,side*1.02,r+.005,.5,pane)
	# Inside: a table by the door, a bench, a coat on its peg.
	var spot=Vector3(-.13,.0,.5)
	_inside(o,spot)
	var axis=Vector2(sin(yaw),cos(yaw))
	return {"node":o,"xf":o.transform,"table":o.transform*(spot+Vector3(-.02,.284,.0)),"front":axis,"right":Vector2(cos(yaw),-sin(yaw)),"step":p+axis*(r+.17)*size,"back":p-axis*(r+.5)*size,"pane":pane,"r":r*size}

# One of the two plank doors, standing open.
static func _leaf(o:Node3D,front:float,r:float):
	var half=.235
	var door=.68
	var wood=S.paint(S.WOOD,.95)
	var hinge=Node3D.new()
	o.add_child(hinge)
	hinge.position=Vector3(-half*front,.0,front*(r+.01))
	hinge.rotation.y=(1.95 if front>.0 else 1.95+PI)*-1.
	for k in 3:S.part(hinge,S.block(Vector3(.142,door-.05-.012*(k%2),.026)),S.paint(S.PALE_WOOD*(.72+.13*((k*2)%3)),.95),Vector3(.076+.148*k,door*.5,.0))
	for y in [.14,.5]:S.part(hinge,S.block(Vector3(.43,.05,.02)),wood,Vector3(.225,y,.022))

static func _window(o:Node3D,a:float,r:float,y:float,pane:Material,frames:bool=true):
	var wood=S.paint(S.WOOD,.95)
	var hold=Node3D.new()
	o.add_child(hold)
	hold.position=Vector3(sin(a)*r,y,cos(a)*r)
	hold.rotation.y=a
	S.part(hold,S.block(Vector3(.17,.17,.02)),pane,Vector3(0,0,-.005))
	if !frames:return
	for k in 4:S.part(hold,S.block(Vector3(.22,.03,.05)),wood,Vector3(-sin(k*PI*.5)*.095,cos(k*PI*.5)*.095,.0),Vector3(0,0,k*PI*.5))
	S.part(hold,S.block(Vector3(.016,.17,.03)),wood,Vector3.ZERO)
	S.part(hold,S.block(Vector3(.17,.016,.03)),wood,Vector3.ZERO)

static func _inside(o:Node3D,spot:Vector3,wide:float=1.):
	var wood=S.paint(S.WOOD,.95)
	var pale=S.paint(S.PALE_WOOD,.92)
	S.part(o,S.block(Vector3(.34,.028,.3)),pale,spot+Vector3(0,.27,0))
	for x in [-.14,.14]:
		for z in [-.12,.12]:S.part(o,S.rod(.016,.02,.27,7),wood,spot+Vector3(x,.135,z))
	S.part(o,S.rod(.05,.066,.045,14),S.paint(Color(.34,.2,.12),.6),spot+Vector3(.11,.305,.06))
	S.part(o,S.block(Vector3(.5,.03,.16)),pale,Vector3(-.6*wide,.15,-.1),Vector3(0,1.3,0))

# The same house as a finished model. If its door turns out to be shut there is
# no inside to see: the lantern stands on the step beside the door.
static func _finished_house(c,o:Node3D,art:Dictionary,p:Vector2,yaw:float,size:float)->Dictionary:
	var row=art.row
	var r=M.girth(art,row.wall.y,row.wall.x)
	M.put(o,art)
	# What a wall needs below the ground where the beach slopes, in the colour of
	# the mud at its foot. The model's wall is only .93 wide at its narrowest.
	S.part(o,S.rod(.87,.87,.42,40),S.paint(Color(.46,.33,.2),1.),Vector3(0,-.2,0))
	if row.leaves:
		for front in [1.,-1.]:_leaf(o,front,r)
	var doors=[]
	if ResourceLoader.exists("res://models/house_leaf.glb"):
		for i in 2:doors.append(_hang(c,o,row.hinges[i],1. if i==0 else -1.))
	var pane=S.paint(Color(1.,.62,.24),1.,.02)
	for q in row.panes:
		if q.size()>3:S.part(o,S.rod(q[3],q[3],.012,20),pane,Vector3(sin(q[0])*q[2],q[1],cos(q[0])*q[2]),Vector3(PI*.5,q[0],.0))
		else:_window(o,q[0],M.wall(art,q[0],q[1],r,.2)+.005,q[1],pane,row.frames)
	var axis=Vector2(sin(yaw),cos(yaw))
	var right=Vector2(cos(yaw),-sin(yaw))
	var step=p+axis*(M.porch(art,r)+.17)*size
	var lamp:Vector3=c.w.spot(step-right*.33+axis*.02,.12)
	if M.open(art,r):
		var wide=r/row.wall.x
		var stand=Vector3(row.lamp.x,row.lamp.y,row.lamp.z*wide)
		var laid=M.find(c,"bench_table")
		if laid.is_empty():_inside(o,stand-Vector3(-.02,.284,.0),wide)
		else:
			# The same table as outside, a little smaller, to the left of the door.
			var small=.74
			var m=M.put(o,laid,small)
			m.transform=Transform3D(Basis(Vector3.UP,PI*.5),Vector3(-.23,.03,-.02))*m.transform
			stand=Vector3(-.07,.03+M.down(laid,Vector3(-.28/small,.28,.16/small),.1)*small,.26)
		lamp=o.transform*stand
	return {"node":o,"xf":o.transform,"table":lamp,"front":axis,"right":right,"step":step,"back":p-axis*(r+.5)*size,"pane":pane,"r":r*size,"doors":doors}

# One plank leaf on its post. It opens outwards, away from whoever sits inside.
static func _hang(c,o:Node3D,at:Array,front:float)->Node3D:
	var hinge=Node3D.new()
	o.add_child(hinge)
	hinge.position=at[0]
	hinge.set_meta("front",front)
	var leaf=c.g.asset("house_leaf")
	hinge.add_child(leaf)
	# The model runs from its hinge towards +x.
	leaf.transform=Transform3D(Basis(Vector3.UP,PI)*Basis.from_scale(at[1]),Vector3.ZERO)
	return hinge

# How far a door stands open, in degrees. secs=0 puts it there at once.
static func swing(c,house:Dictionary,which:int,angle:float,secs:float=.0):
	if house.get("doors",[]).size()<=which:return
	var hinge:Node3D=house.doors[which]
	var to=deg_to_rad(angle)*float(hinge.get_meta("front"))
	if secs<=.0:
		hinge.rotation.y=to
		return
	var from=hinge.rotation.y
	var t0=c.t
	while is_instance_valid(hinge) and !c.dead and !c.fast and c.t<t0+secs:
		hinge.rotation.y=lerpf(from,to,ease((c.t-t0)/secs,-1.8))
		await c.beat
	if is_instance_valid(hinge):hinge.rotation.y=to

# A lamp that stands on something. h is where its foot is.
static func stand_lamp(c,at:Vector3,size:float,lit:bool=true):
	var row=c.lamp(c.w.coords(at),.0,size,lit)
	row.at=at+at.normalized()*.235*size
	return row

# --- one long table ----------------------------------------------------------
# Along +x. seat(i) gives the bench places; one bowl nobody sits at.
static func table(c,p:Vector2,yaw:float,long:float=2.3)->Dictionary:
	var o=S.node(c,S.at(c,p,yaw))
	o.set_meta("probe","TABLE")
	var art=M.find(c,"bench_table")
	if !art.is_empty():
		# Several pieces in a row, every other one the other way round.
		var n=maxi(1,roundi(long/art.row.box.x))
		var grow=long/n/art.row.box.x
		# Their planks run into each other: one long table, no gap to look through.
		var worn=art.mat.duplicate()
		worn.albedo_color=Color(.80,.70,.64)
		for i in n:
			var m=M.put(o,art,grow,worn)
			m.transform=Transform3D(Basis(Vector3.UP,PI*(i%2)),Vector3((i-(n-1)*.5)*long/n*.925,-.0025*(i%2),.0))*m.transform
			S.shadow(c,p+Vector2(cos(yaw),-sin(yaw))*(i-(n-1)*.5)*long/n*.925,yaw,Vector2(1.55,1.15)*grow,.42)
		return {"node":o,"ax":Vector2(cos(yaw),-sin(yaw)),"az":Vector2(sin(yaw),cos(yaw)),"p":p,"long":long,"art":art}
	var wood=S.paint(S.WOOD,.95)
	for k in 3:S.part(o,S.block(Vector3(long-.04*(k%2),.032,.145)),S.paint(S.PALE_WOOD*(.72+.12*((k*2)%3)),.9),Vector3(.02*(k%2),.285,-.15+.15*k))
	for z in [-.5,.5]:
		S.part(o,S.block(Vector3(long-.1,.03,.17)),S.paint(S.PALE_WOOD*.8,.92),Vector3(0,.125,z))
		for x in [-.42,.0,.42]:S.part(o,S.block(Vector3(.05,.13,.13)),wood,Vector3(x*long,.055,z))
	for x in [-.4,.4]:
		for s in [-1.,1.]:S.part(o,S.rod(.022,.026,.33,8),wood,Vector3(x*long,.135,s*.1),Vector3(s*-.42,.0,.0))
	var bowl=S.paint(Color(.33,.19,.11),.55)
	var soup=S.paint(Color(.46,.27,.09),.35)
	var bread=S.paint(Color(.47,.27,.11),.9)
	for i in 8:
		var x=(-.375+.25*(i/2))*long
		var z=.14*(1 if i%2 else -1)
		S.part(o,S.rod(.036,.058,.04,16),bowl,Vector3(x,.321,z))
		S.part(o,S.rod(.05,.05,.004,16),soup,Vector3(x,.341,z))
	for x in [-.2,.13,.33]:S.part(o,S.ball(.055),bread,Vector3(x*long,.325,.02*sin(x*40.)),Vector3(0,x*9.,0),Vector3(1.5,.75,.85))
	return {"node":o,"ax":Vector2(cos(yaw),-sin(yaw)),"az":Vector2(sin(yaw),cos(yaw)),"p":p,"long":long}

# Somebody on a bench. i along it, side -1 or 1. They face the table, or
# with out=true they have turned round to the night.
static func seat(c,t:Dictionary,who,i:float,side:float,out:bool=false):
	var off=.5
	var top=.14
	if t.has("art"):
		var n=maxi(1,roundi(t.long/t.art.row.box.x))
		var grow=t.long/n/t.art.row.box.x
		off=t.art.row.seat.y*grow
		var x=(i*.25-.375)*n
		var k=clampi(floori(x+n*.5),0,n-1)
		var turn=-1. if k%2 else 1.
		top=M.down(t.art,Vector3((x-k+(n-1)*.5)*turn*t.art.row.box.x,t.art.row.seat.x,side*turn*t.art.row.seat.y))*grow
	who.p=t.p+t.ax*(i*.25-.375)*t.long+t.az*side*(off+(.02 if out else -.02))
	who.token+=1
	who.moving=false
	who.go("idle")
	c.face(who,t.az*side*(1. if out else -1.),true)
	c.sit(who,t.node,top)

# --- the shore post, two hooks -----------------------------------------------
static func post(c,p:Vector2,yaw:float,tall:float=1.08)->Dictionary:
	var o=S.node(c,S.at(c,p,yaw))
	o.set_meta("probe","POST")
	var wood=S.paint(S.WOOD*1.15,.95)
	var art=M.find(c,"lamp_post_two")
	if !art.is_empty():
		var grow=tall/art.row.box.y
		o.transform=S.at(c,p,yaw,-S.dip(c,p,.19))
		M.put(o,art,grow)
		S.part(o,S.rod(.036,.036,.4,9),wood,Vector3(0,-.2,0))
		return {"node":o,"left":o.transform*(M.hook(art,0)*grow),"right":o.transform*(M.hook(art,1)*grow),"grain":o.basis.x.normalized()}
	S.part(o,S.rod(.05,.036,tall+.2,10),wood,Vector3(0,tall*.5-.1,0),Vector3(.015,.0,.02))
	S.part(o,S.rod(.02,.02,.72,8),wood,Vector3(0,tall-.06,0),Vector3(.0,.0,PI*.5))
	for x in [-1.,1.]:
		S.part(o,S.rod(.013,.013,.2,6),wood,Vector3(x*.13,tall-.14,0),Vector3(.0,.0,x*-.8))
	for y in [.44,.48,.52]:S.part(o,S.rod(.056,.056,.026,12),S.paint(Color(.46,.38,.25),1.),Vector3(0,y,0),Vector3(.1,y*9.,.05))
	for k in 5:
		var a=k*TAU/5.
		S.part(o,S.ball(.1),S.paint(Color(.27,.26,.24)*(.8+.08*k),1.),Vector3(cos(a)*.13,.02,sin(a)*.13),Vector3(.0,a,.0),Vector3(1.,.7,1.1))
	return {"node":o,"left":o.transform*Vector3(-.31,tall-.07,.0),"right":o.transform*Vector3(.31,tall-.07,.0),"grain":o.basis.x.normalized()}

static func hang(c,tip:Vector3,size:float,lit:bool=true,grain:Vector3=Vector3.ZERO):
	return S.tie(c,c.lamp(c.w.coords(tip),.0,size,lit),tip,grain)

# --- small wet prints --------------------------------------------------------
static func prints(c,points:Array,stride:float=.2,size:float=.085)->MultiMeshInstance3D:
	size*=.80 # a shoe, not a sledge
	var spots=[]
	for i in points.size()-1:
		var d:Vector2=points[i+1]-points[i]
		var n=maxi(1,roundi(d.length()/stride))
		for k in n:
			var j=spots.size()
			var side=Vector2(-d.y,d.x).normalized()*(.042 if j%2 else -.042)
			spots.append([points[i]+d*float(k)/n+side,atan2(d.x,d.y)+(.16 if j%2 else -.16)])
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.use_custom_data=true
	var quad=PlaneMesh.new()
	quad.size=Vector2(1.,2.1)
	mm.mesh=quad
	mm.instance_count=spots.size()
	for i in spots.size():
		var q=spots[i][0]
		# The slope under one foot, so none of them floats or sinks.
		var e=.05
		var up:Vector3=(c.w.spot(q+Vector2(0,e))-c.w.spot(q-Vector2(0,e))).cross(c.w.spot(q+Vector2(e,0))-c.w.spot(q-Vector2(e,0))).normalized()
		if up.dot(c.w.up(q))<.0:up=-up
		var f:Basis=c.w.frame(q).rotated(c.w.up(q),spots[i][1]+PI)
		var z=(f.z-up*f.z.dot(up)).normalized()
		mm.set_instance_transform(i,Transform3D(Basis(up.cross(z),up,z).scaled_local(Vector3.ONE*size),c.w.spot(q,.045)))
		mm.set_instance_custom_data(i,Color(clampf(.75+.25*i/spots.size(),.0,1.),.0,.0,.0))
	var o=MultiMeshInstance3D.new()
	o.multimesh=mm
	o.material_override=S.shade("res://stage_print.gdshader")
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.custom_aabb=AABB(-Vector3.ONE*(c.w.R+20.),Vector3.ONE*(c.w.R+20.)*2.)
	c.stage.add_child(o)
	return o

# --- places ------------------------------------------------------------------
# A level line of ground for a row of houses. dir runs along it, front is the
# side the doors and the lens are on.
static func street(c,near:Vector2,half:float=6.2,reach:float=22.)->Dictionary:
	var w=c.w
	var best=INF
	var out={}
	for ring in int(reach/1.7):
		for k in 14:
			var p=near+Vector2.from_angle(k*TAU/14.+ring*.43)*(2.+ring*1.7)
			if !w.passable(p) or w.altitude(p)<.16:continue
			var h=w.altitude(p)
			for j in 12:
				var dir=Vector2.from_angle(j*TAU/12.)
				var front=Vector2(-dir.y,dir.x)
				var cost=ring*.05
				for x in [-1.,-.66,-.33,.0,.33,.66,1.]:
					for d in [-1.6,.0,1.4,3.,4.8]:
						var q=p+dir*x*half+front*d
						var e=w.altitude(q)
						cost+=(1.3 if d<2. else .7)*maxf(.0,absf(e-h)-.05)
						if e<.08:cost+=.5 if d<2. else .12
				if cost>=best:continue
				for q in w.occupied:
					var rel=q[0]-p
					var a=absf(rel.dot(dir))
					var b=rel.dot(front)
					if a<half+q[1]+.6 and b>-2.4-q[1] and b<6.+q[1]:cost+=1.6
				if cost<best:
					best=cost
					out={"p":p,"dir":dir,"front":front,"yaw":c.dir_yaw(front)}
	if OS.get_cmdline_user_args().has("--test-run"):print("STAGE street ",out," cost ",snappedf(best,.01))
	return out

# One of the village's own lodges as scenery, its base on the ground.
static func lodge(c,p:Vector2,yaw:float,size:float=1.)->Node3D:
	return c.prop("house",p,size,yaw)

static func at(c,t0:float,secs:float):
	await c.wait(maxf(.0,t0+secs-c.t))

# S.clear, and everybody else who lives here too: builders and residents are not
# in the picture unless the scene cast them.
static func clear(c,p:Vector2,r:float,fences:bool=true):
	S.clear(c,p,r,fences)
	# The shared grid only knows the plants it can fade; stones and flowers
	# that it leaves out are asked one by one.
	for o in c.w.props:
		if o.has("staged") or o.get("cleared",false) or !o.has("mm") or o.p.distance_to(p)>r:continue
		o.staged=true
		c.hidden_props.append(o)
		o.mm.set_instance_transform(o.id,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.0001),c.w.up(o.p)*(c.w.R-2.)))
	for m in c.g.board.find_children("*","Skeleton3D",true,false):
		if c.stage.is_ancestor_of(m) or !m.is_visible_in_tree():continue
		if c.w.coords(m.global_position).distance_to(p)>r:continue
		var body=m.get_parent()
		if !(body is Node3D):continue
		c.hidden_units.append([body,body.visible])
		body.visible=false
	# Single big trees that no list knows about.
	var crowns=[]
	for kind in ["oak","tree"]:
		var o=c.g.asset(kind)
		for m in o.find_children("*","MeshInstance3D",true,false):crowns.append(m.mesh)
		o.free()
	for m in c.g.climate.find_children("*","MeshInstance3D",true,false):
		if m.mesh in crowns and m.is_visible_in_tree() and c.w.coords(m.global_position).distance_to(p)<r:
			c.hidden_units.append([m,true])
			m.visible=false

# A fire that has gone out: the ring and a thread of smoke.
static func cold(c,row):
	row.power=.0
	if row.view:
		for k in ["fire","motes","halo"]:row.view[k].visible=false
		# The scenes bring their own thin smoke; the big plume veils people.
		row.view.plume.scale=Vector3.ONE*.001

static func gone(c,rows:Array):
	for row in rows:
		if row.view and is_instance_valid(row.view.node):row.view.node.queue_free()
		c.fires.erase(row)

# Level ground near a place, away from [[point, radius]..].
static func flat_spot(c,near:Vector2,r:float,keep:Array,reach:float=9.)->Vector2:
	var w=c.w
	var best=INF
	var out=near
	for ring in int(reach/.7):
		for k in (1 if ring==0 else 16):
			var p=near+Vector2.from_angle(k*TAU/16.+ring*.4)*ring*.7
			var h=w.altitude(p)
			if h<.14 or !w.passable(p):continue
			var cost=ring*.1
			for j in 12:
				var e=w.altitude(p+Vector2.from_angle(j*TAU/12.)*r*(.5 if j%2 else 1.))
				cost+=absf(e-h)*1.6+(.4 if e<.06 else .0)
			for q in keep:cost+=5.*(1.-smoothstep(.0,.8,q[0].distance_to(p)-q[1]-r))
			for q in w.occupied:cost+=3.*(1.-smoothstep(.0,1.4,q[0].distance_to(p)-q[1]-r))
			if cost<best:
				best=cost
				out=p
	return out

# The side from which a lens at this distance sees a house whole: nothing
# built, and no crown, between them or beside the camera.
static func lens_side(c,home:Vector2,want:float,d:float)->float:
	var w=c.w
	var blocks=[]
	for q in w.occupied:
		if q[0].distance_to(home)>.35:blocks.append([q[0],q[1]+.75])
	for q in c.g.dwellings:
		if q.p.distance_to(home)>.35:blocks.append([q.p,1.5])
	for o in c.g.climate.woods:
		if o.p.distance_to(home)<d*1.6:blocks.append([o.p,1.1])
	# A lookout's roof hangs exactly where the camera would.
	for o in c.g.climate.towers:blocks.append([o.get("fixture",o.p),1.7])
	var best=INF
	var out=want
	for k in 48:
		var yaw=want+k*TAU/48.
		var dir=-S.into(yaw)
		var eye=home+dir*d
		var cost=.22*absf(wrapf(yaw-want,-PI,PI))+1.2*maxf(.0,w.altitude(eye)-w.altitude(home)-d*.16)
		for b in blocks:
			var near=Geometry2D.get_closest_point_to_segment(b[0],home+dir*1.6,eye)
			var t=near.distance_to(home)/d
			cost+=(1.+3.*t)*(1.-smoothstep(.0,1.3,b[0].distance_to(near)-b[1]-t*1.2))
		if cost<best:
			best=cost
			out=yaw
	return out

# A frame that lies on the ground instead of standing on the globe.
static func lie(c,q:Vector2,r:float)->Basis:
	var b=c.w.frame(q)
	var x=(c.w.spot(q+Vector2(r,0))-c.w.spot(q-Vector2(r,0))).normalized()
	var z=(c.w.spot(q+Vector2(0,r))-c.w.spot(q-Vector2(0,r))).normalized()
	var y=z.cross(x).normalized()
	if y.dot(b.y)<.0:y=-y
	return Basis(x,y,x.cross(y)).orthonormalized()

# Walk somewhere without stepping through the fire in between.
static func round(c,who,to:Vector2,ring:Vector2,r:float,speed:float=.0):
	var near=Geometry2D.get_closest_point_to_segment(ring,who.p,to)
	if near.distance_to(ring)<r and who.p.distance_to(ring)>.05:
		var out:Vector2=near-ring
		if out.length()<.05:out=(to-who.p).orthogonal()
		await c.walk(who,ring+out.normalized()*r*1.08,false,speed)
		if c.dead or !is_instance_valid(who.node) or who.p.distance_to(ring+out.normalized()*r*1.08)>.05:return
	await c.walk(who,to,false,speed)

# --- people at rest ----------------------------------------------------------
# Hanging arms are the rest of every actor now: cinema_cast.gd.
const EASY=preload("res://cinema_cast.gd").EASY
static func easy(c,list=null):
	for who in (c.actors if list==null else list):
		if !who.layers.is_empty() or who.boat!=null or who.role in ["guardian","slinger","mender","hand"]:continue
		if c.lamps.any(func(q):return is_same(q.get("who"),who)):continue
		who.set_pose("easy",.0,.86)
		who.snap_pose()

# Blades lie down where somebody has been sitting and walking all evening.
static func tread(c,p:Vector2,to:Vector2,r:float):
	var m=c.w.meadow
	if m==null or m.pressure==null:return
	var a:Vector2=p*4.+Vector2(511.5,255.5)
	var b:Vector2=to*4.+Vector2(511.5,255.5)
	var reach=ceili(r*4.)+2
	for y in range(floori(minf(a.y,b.y))-reach,ceili(maxf(a.y,b.y))+reach+1):
		for x in range(floori(minf(a.x,b.x))-reach,ceili(maxf(a.x,b.x))+reach+1):
			if x<0 or x>=1024 or y<0 or y>=512:continue
			var at=Vector2(x,y)
			var k=1.-smoothstep(r*3.,r*4.6,at.distance_to(Geometry2D.get_closest_point_to_segment(at,a,b)))
			if k<.5:continue
			m.marks[Vector2i(x,y)]=Vector3(.5,.5,m.last+600.)
			m.pressure.set_pixel(x,y,Color(.5,.5,1.))
	m.stamp.update(m.pressure)

static func dim(c,fire,to:float,secs:float):
	var from=fire.power
	var t0=c.t
	while c.running() and c.t<t0+secs:
		fire.power=lerpf(from,to,smoothstep(.0,1.,(c.t-t0)/secs))
		await c.beat
	fire.power=to

# One soft star of light that swells, holds and goes.
static func star(c,at:Vector3,color:Color,size:float,secs:float):
	if !c.running():return
	var fade=GradientTexture2D.new()
	fade.gradient=Gradient.new()
	fade.gradient.offsets=PackedFloat32Array([.0,.12,.4,1.])
	fade.gradient.colors=PackedColorArray([Color(1.,.96,.88),color*.8,color*.17,Color.BLACK])
	fade.fill=GradientTexture2D.FILL_RADIAL
	fade.fill_from=Vector2(.5,.5)
	fade.fill_to=Vector2(1.,.5)
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale=true
	m.disable_fog=true
	m.albedo_texture=fade
	var q=QuadMesh.new()
	q.size=Vector2.ONE
	var o=S.part(c.stage,q,m,at)
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var t0=c.t
	while c.running() and is_instance_valid(o) and c.t<t0+secs:
		var k=c.t-t0
		o.scale=Vector3.ONE*size*(.02+smoothstep(.0,.45,k)*(1.-.4*smoothstep(.45,1.2,k))*(1.-smoothstep(secs-.8,secs,k))+.02*sin(k*5.))
		await c.beat
	if is_instance_valid(o):o.queue_free()

# For a while the sea mirrors a light that stands behind the lens: no white
# hole in the water. Runs after the climate has had its say, before the draw.
static func matte(c,toward:Vector3)->Dictionary:
	var row={"on":true}
	var sea=weakref(c.w)
	var call0=func():
		var w=sea.get_ref()
		if row.on and w:w.sea_mat.set_shader_parameter("sunlight",toward)
	RenderingServer.frame_pre_draw.connect(call0)
	# The hook lives as long as the stage. It must not hold itself or the scene,
	# or both stay in memory when the game closes.
	c.stage.tree_exiting.connect(func():
		row.on=false
		if RenderingServer.frame_pre_draw.is_connected(call0):RenderingServer.frame_pre_draw.disconnect(call0),CONNECT_ONE_SHOT)
	return row
