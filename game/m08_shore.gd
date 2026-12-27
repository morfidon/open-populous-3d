extends RefCounted

# The far shore of mission 8, shared by its kinds: where the crews are shut
# up, where their boats lie, the way out through the narrows, and the few
# props that belong there. Chart metres, fixed for this island's seed.
const HZ=40
# Flat all round, the whole ring clear of the
# water, and open level ground in front of each gate. FACES is where it looks.
const CELLS=[Vector2(19.,20.5),Vector2(32.,1.),Vector2(48.5,.0)]
const FACES=[Vector2(.17,.985),Vector2(-.12,.993),Vector2(.12,.993)]
# Where the smaller cages of build 44 and 45 stood, for old saves.
const OLD_CELLS=[Vector2(19.5,20.5),Vector2(32.,1.5),Vector2(49.5,.5)]
# Where a crew steps into its boats, and where the boats wait.
const DOCKS=[Vector2(22.,22.5),Vector2(32.5,4.2),Vector2(52.,3.)]
const BERTHS=[Vector2(24.2,22.6),Vector2(34.,6.8),Vector2(54.,6.4)]
const NARROWS=[Vector2(31,15),Vector2(28.5,18.2),Vector2(25.8,20.),Vector2(24.3,22.2),Vector2(24.,24.5),Vector2(23.6,26.4),Vector2(24.,28.4),Vector2(24.,31.),Vector2(20.,35.5)]
const PATHS=[
	[Vector2(24.2,22.6),Vector2(24.,24.5),Vector2(23.6,26.4),Vector2(24.,28.4),Vector2(24.,31.),Vector2(20.,35.5),Vector2(4.,38.)],
	[Vector2(34.,6.8),Vector2(33.,11.),Vector2(31,15),Vector2(28.5,18.2),Vector2(25.8,20.),Vector2(24.3,22.2),Vector2(24.,24.5),Vector2(23.6,26.4),Vector2(24.,28.4),Vector2(24.,31.),Vector2(20.,35.5),Vector2(4.,38.)],
	[Vector2(54.,6.4),Vector2(46.,9.),Vector2(38.,12.5),Vector2(31,15),Vector2(28.5,18.2),Vector2(25.8,20.),Vector2(24.3,22.2),Vector2(24.,24.5),Vector2(23.6,26.4),Vector2(24.,28.4),Vector2(24.,31.),Vector2(20.,35.5),Vector2(4.,38.)]
]
const RAFT=[Vector2(44.,17.),Vector2(36.,16.4),Vector2(31.7,15.7),Vector2(29.1,17.9),Vector2(25.8,20.),Vector2(24.3,22.2),Vector2(24.,24.5),Vector2(23.6,26.4),Vector2(24.,28.4),Vector2(24.,31.),Vector2(27.,37.)]
# Where the keeper is taken off, on the point below the bell.
const STEP=Vector2(29.,13.5)
const SPEED=1.3

# Pictures are skipped without a screen, unless a test asks for them.
static var paint_anyway=false
static func blind():return DisplayServer.get_name()=="headless" and !paint_anyway

static func bell(v):
	return v.g.gates[1].p+Vector2(3.05,2.75)

# How the frame stands there, and its four feet in its own metres. Whoever
# comes to rest in one of them takes a step aside, just as people do who stand
# too close to each other. Paths and blocked ground know nothing of the posts,
# so nothing about them is in a save.
const TURNED=.5
const BELL=.78     # the frame, its bell and the rope, against the metres below
const FEET=[Vector2(-.60,-.58),Vector2(.62,-.56),Vector2(-.64,.22),Vector2(.62,.32)]
const CLEAR=.34
static func beside_posts(v):
	var at=bell(v)
	var g=v.g
	for u in g.units:
		var off=u.p-at
		if absf(off.x)>1.5 or absf(off.y)>1.5:continue
		if u.moving or u.ship or u.garrison or u.ragdoll or u.hp<=.0 or u.flight_height>.0:continue
		for foot in FEET:
			var away=off-foot.rotated(-TURNED)*BELL
			var d=away.length()
			if d>=CLEAR:continue
			var to=u.p+(away/d if d>.01 else Vector2.RIGHT)*minf(.02,CLEAR-d)
			if v.w.passable(to):u.p=to
			break

# The first mooring is a narrow creek: its four hulls, 3.7 m long, lie bow to
# stern with a hand of water between them, the first one off its mouth.
const QUEUE=[13.3,9.4,5.5,1.6]
const SPREAD=30.   # metres under way until they have fallen in
static func quay():
	var way=[Vector2(24.55,19.7)]
	way.append_array(PATHS[0])
	return way

# Boat k of mooring i once it has made good d metres. It leaves from where
# it lay and falls in with the others within a few lengths.
static func under_way(i,k,d):
	if i==0:
		var head=quay()[0].distance_to(quay()[1])
		return along(quay(),head+d+(QUEUE[k]-head)*maxf(0.,1.-d/SPREAD))
	var at=along(PATHS[i],d)
	var off=(moored(i,k)[0]-PATHS[i][0])*maxf(0.,1.-d/6.)
	return [at[0]+off,at[1]]

# The k-th hull at mooring i: [p, heading].
static func moored(i,k):
	var way=PATHS[i][1]-PATHS[i][0]
	var dir=way.normalized()
	if i==0:return along(quay(),QUEUE[k])
	return [BERTHS[i]+dir.orthogonal()*(1.9*(k-1.5))+dir.orthogonal()*[0.,1.1,.6][i],dir]

static func length(path):
	var d=0.
	for i in range(1,path.size()):d+=path[i-1].distance_to(path[i])
	return d

static func along(path,d):
	for i in range(1,path.size()):
		var leg=path[i-1].distance_to(path[i])
		if d<=leg:return [path[i-1].lerp(path[i],clampf(d/leg,0.,1.)),path[i]-path[i-1]]
		d-=leg
	return [path[-1],path[-1]-path[-2]]

# How far along its way a boat has to be before nobody can stop it.
static func clear_at(path):
	return length(path)-path[-1].distance_to(path[-2])

# --- the bell keeper --------------------------------------------------------------
static func keeper(v,p=null):
	for id in v.state.caravan:
		var u=v.g.by_id(id)
		if u and !u.team and u.hp>.0 and u.get("mustered",false):
			u.hp=u.max
			return u
	if p==null:return null
	v.state.caravan.clear()
	return v.guest(p)

# --- guests who came only to reach a boat --------------------------------------------
static func embark(v,u):
	v.state.caravan.erase(u.id)
	v.state.small.erase(u.id)
	v.g.mixbus.spot("board",u.p,.4,.4,u.id)
	var boat=v.sails.nearest(u.p,6.) if v.sails else null
	v.g.porter.leave(u,"boat",boat.p if boat else null,boat)

# A small party that runs for the water. key: names its aux entries. Returns
# the number still on land.
static func hurry(v,key,n,to,since,limit=26):
	var left=0
	var s=v.state
	for j in n:
		var id=s.aux.get(key+str(j),0)
		if id<=0:continue
		var u=v.g.by_id(id)
		if !u or u.team or u.hp<=.0:
			s.aux[key+str(j)]=0
			continue
		u.hp=u.max
		# Still on the way out of the prison.
		if u.get("egress"):
			left+=1
			continue
		# Aboard at the water's edge, or where the others before them stop them.
		var far=u.p.distance_to(to)
		if far<.7 or (far<1.9 and u.index>=u.route.size()) or s.clock-since>limit*HZ:
			s.aux[key+str(j)]=0
			embark(v,u)
			continue
		left+=1
		if u.index>=u.route.size() and u.stun<=.0:
			var q=v.w.nearest(to,6)
			if q!=null:v.g.order(u,q)
	return left

static func party(v,key,n,p):
	for j in n:
		var u=v.guest(p+Vector2.from_angle(j*2.4)*.7,j==2,"woman" if j==1 else "")
		if u:v.state.aux[key+str(j)]=u.id

static func toll(v,n):
	var g=v.g
	var p=bell(v)
	for i in n:
		var clip="bell_ring" if ResourceLoader.exists("res://sound/c45_bell_ring1.ogg") else "capture"
		g.mixbus.spot(clip,p,.9,.0,8800+i)
	g.shake.hit("crack",p,.25)

# --- pictures ---------------------------------------------------------------------------
static func paint(color,rough=.86,metal=0.,glow=null,power=0.):
	var m=StandardMaterial3D.new()
	m.albedo_color=color
	m.roughness=rough
	m.metallic=metal
	if glow!=null:
		m.emission_enabled=true
		m.emission=glow
		m.emission_energy_multiplier=power
	return m

static func rod(low,high,tall,sides=8):
	var mesh=CylinderMesh.new()
	mesh.bottom_radius=low
	mesh.top_radius=high
	mesh.height=tall
	mesh.radial_segments=sides
	mesh.rings=1
	return mesh

static func part(root,mesh,mat,at,turn=Vector3.ZERO):
	var o=MeshInstance3D.new()
	o.mesh=mesh
	o.material_override=mat
	o.position=at
	o.rotation=turn
	root.add_child(o)
	return o

static func stand(v,root,p,yaw=0.):
	var w=v.w
	var b=w.frame(p)
	root.transform=Transform3D(b.rotated(b.y,yaw),w.spot(p))

# The painted lamp post is as stout as a man: its shaft is drawn slimmer.
const SLIM={"lamp_post":.77}

# A finished model in place of shapes made in code: models/<id>.glb as soon as
# the game has it, scaled until it is `size` along one axis (0 x, 1 y, 2 z),
# its lowest point at y. Null until then, and the old shapes stay.
static func model(g,id,axis,size,y=0.):
	if !ResourceLoader.exists("res://models/"+id+".glb"):return null
	var o=g.asset(id)
	var box=o.get_child(0).transform*o.get_child(0).get_aabb()
	var k=size/box.size[axis]
	o.scale=Vector3(SLIM.get(id,1.),1.,SLIM.get(id,1.))*k
	o.position.y=y-box.position.y*k
	return o

# Lowest and highest point of such a model in a column round p between two
# heights: what a bell or a lamp hangs from or stands on. Null if there is none.
static func span(o,p,r,from,to):
	var part0=o.get_child(0)
	var place=o.transform*part0.transform
	var ends=null
	for q in part0.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		q=place*q
		if q.y<from or q.y>to or Vector2(q.x,q.z).distance_to(p)>r:continue
		ends=Vector2(q.y,q.y) if ends==null else Vector2(minf(ends.x,q.y),maxf(ends.y,q.y))
	return ends

# On sloping ground: the same place, tilted until it lies on the ground under
# its four sides, half as long as x and half as wide as z.
static func lie(w,at,x,z):
	var o=at.origin
	var s=[]
	for d in [at.basis.x*x,-at.basis.x*x,at.basis.z*z,-at.basis.z*z]:s.append(w.spot(w.coords(o+d)))
	var bx=(s[0]-s[1]).normalized()
	var by=(s[2]-s[3]).cross(bx).normalized()
	return Transform3D(Basis(bx,by,bx.cross(by)),(s[0]+s[1]+s[2]+s[3])*.25)

# Half the width of such a model's shaft at height y: where a cloth begins.
static func girth(o,y):
	var ring=load("res://stage_models.gd").slice(o.transform*o.get_child(0).transform*o.get_child(0).mesh.get_faces(),y)
	return (ring.size.x+ring.size.y)*.25

# The bronze bell under its tarred frame: rope wound round the beam, an iron
# hook in it, the loop of the bell in the hook, and from the clapper a rope
# with a knot to hold on to. Returns {root,swing,rope}.
static func make_bell(v):
	var g=v.g
	var root=Node3D.new()
	root.name="ShoreBell"
	g.board.add_child(root)
	var body=Node3D.new()
	body.scale=Vector3.ONE*BELL
	root.add_child(body)
	var frame=model(g,"bell_frame",1,1.95,-.07)
	body.add_child(frame)
	var Art=load("res://prop_art.gd")
	Art.weather(g,frame,"bell_frame",.12)
	var gear=g.asset("bell_tackle")
	Art.cloth(gear,{"thin":0.,"along":Vector3(0.,-1.,0.),"across":Vector3(1.,0.,0.),"waves":3.,"speed":1.7,"reach":.03})
	frame.add_child(gear)
	# The bowl of the hook is at 1.204 in the metres of the frame.
	var swing=Node3D.new()
	swing.position=Vector3(.0,1.204*frame.scale.y+frame.position.y,.0)
	swing.position.z=-.03*frame.scale.y
	body.add_child(swing)
	swing.add_child(model(g,"bell",1,.72,-.70))
	var rope=gear.find_child("pull*",true,false)
	rope.reparent(swing,false)
	rope.transform=Transform3D(Basis.IDENTITY.scaled(Vector3(1.,.92,1.)),Vector3(0.,-.675,0.))
	return {"root":root,"swing":swing,"rope":rope}
