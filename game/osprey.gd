extends RefCounted

# A white fishing hawk. All feathers are modelled on a cambered surface.
# +Z is the beak, +Y the back, X crosses the shoulders.
const INK=Color("2d2429")
const NUT=Color("603f32")
const BODY=Color("916543")
const PEARL=Color("fff0c8")
const GREY=Color("b8a589")
const IRIS=Color("f7bb45")
const CROW=Color("18141b")
const KEY="fishing_hawk"
const SUN=preload("res://osprey_wake.gdshader")
const GOLD=Color("ffb342")
const Looks=preload("res://looks.gd")
var c
var grand=Looks.on("look_osprey")

func _init(builder):
	c=builder
	if c.meshes.has(KEY):return
	body()
	claws()
	for sign0 in [-1,1]:
		inner(sign0)
		outer(sign0)

func feather(root,tip,width,tone,sweep=.014):
	var length0=tip-root
	var across=Vector3(length0.z,.0,-length0.x).normalized()*width
	var a=root
	var b=root
	var center=root
	for j in range(1,6):
		var f=j*.2
		var axis=root.lerp(tip,f)+Vector3.UP*sin(f*PI)*sweep
		var w=sin(pow(f,.7)*PI)*.91+.09
		var lo=axis-w*across
		var hi=axis+w*across
		var mid=axis+Vector3.UP*.009
		var left=tone.lerp(INK,.24 if j>4 else .06)
		var right=tone.lerp(GREY,.17 if j<4 else .04)
		c.face(a,lo,mid,left)
		c.face(a,mid,center,left)
		c.face(center,mid,hi,right)
		c.face(center,hi,b,right)
		a=lo
		b=hi
		center=mid

func body():
	c.start(KEY)
	var girth=[
		Vector3(-.292,.036,.035),Vector3(-.17,.085,.081),
		Vector3(.0,.111,.117),Vector3(.144,.101,.109),
		Vector3(.203,.082,.080),Vector3(.272,.093,.092),
		Vector3(.319,.074,.073),Vector3(.35,.051,.041)
	]
	var prev=[]
	for i in girth.size():
		var a=girth[i]
		var row=[]
		for j in 12:
			var t=TAU*j/12.
			row.append(Vector3(a.y*cos(t),a.z*sin(t)+(.071 if i>4 else .017)+a.x*.063,a.x))
		if i>0:
			for j in 12:
				var k=(j+1)%12
				var tone=PEARL if i>=5 or j>=6 else NUT
				if i>=2 and i<6 and j in [0,5]:tone=BODY
				if i>=5 and j in [5,0]:tone=INK
				if i<4 and j in [6,11]:tone=GREY
				c.face(prev[j],prev[k],row[j],tone)
				c.face(row[k],row[j],prev[k],tone)
		prev=row
	c.stick(Vector3(.0,.093,.338),Vector3(.0,.08,.421),.047,CROW,.026)
	c.stick(Vector3(.0,.081,.418),Vector3(.0,.031,.432),.026,CROW,.003)
	c.stick(Vector3(.0,.122,.341),Vector3(.0,.114,.388),.025,IRIS,.011)
	for side in [-1,1]:
		c.stick(Vector3(.059*side,.105,.288),Vector3(.095*side,.106,.302),.023,IRIS,.021)
		c.stick(Vector3(.092*side,.106,.3),Vector3(.098*side,.106,.305),.013,CROW,.012)
		feather(Vector3(.061*side,.14,.302),Vector3(.071*side,.156,.129),.021,PEARL)
		feather(Vector3(.028*side,.165,.265),Vector3(.029*side,.171,.101),.037,PEARL)
	for j in range(-4,5):
		feather(Vector3(.0,.011,-.145),Vector3(.05*j,.027-.001*j*j,-.513+.002*j*j),.052,INK.lerp(BODY,.18 if j%2 else .41),.018)
	c.done(KEY)

func claws():
	# One shared articulated foot. Tuck it towards the belly in flight,
	# bring forward all three digits and the opposing rear toe to strike.
	var key=KEY+"Tarsus"
	c.start(key)
	var ankle=Vector3(.0,-.076,-.023)
	var base=Vector3(.0,-.143,.009)
	c.stick(Vector3.ZERO,ankle,.023,GREY,.017)
	c.stick(ankle,base,.015,IRIS,.011)
	for j in range(-1,2):
		var tip=base+Vector3(.019*j,-.015,.043-.009*abs(j))
		c.stick(base,tip,.0085,IRIS,.0059,5)
		c.stick(tip,tip+Vector3(.0,-.021,-.004),.0062,CROW,.0012,5)
	var heel=base+Vector3(.0,-.016,-.043)
	c.stick(base,heel,.009,IRIS,.006,5)
	c.stick(heel,heel+Vector3(.0,-.016,.005),.006,CROW,.0014,5)
	c.done(key)

func inner(s):
	var key=KEY+"Calamus"+str(s)
	c.start(key)
	var root=Vector3(.0,.01,.095)
	var elbow=Vector3(.483*s,.021,.167)
	c.stick(root,elbow,.039,NUT,.024)
	for j in 11:
		var t=j*.1
		var foot=root.lerp(elbow,t)
		var tip=Vector3(s*(.055+.486*t),-.046+.034*t,-.244+.045*t*t+.029*sin(t*4.))
		feather(foot,tip,.062,INK.lerp(NUT,.46+.31*sin(j*2.7)),.044)
		feather(foot+Vector3.UP*.023,foot.lerp(tip,.63)+Vector3.UP*.023,.069,NUT.lerp(BODY,.33+.17*(j%3)),.049)
		feather(foot-Vector3.UP*.021,foot.lerp(tip,.61)-Vector3.UP*.022,.061,PEARL.lerp(GREY,.12*(j%3)),.023)
	c.done(key)

func outer(s):
	var key=KEY+"Tip"+str(s)
	c.start(key)
	# Wrist to primaries, with open slots at the outermost tips.
	for j in 11:
		var t=j*.1
		var angle=lerpf(-1.437,.067,t)
		var root=Vector3(.186*s*t,.019*t,-.063*t)
		var reach=.333+.151*sin(t*2.43)
		var tip=root+Vector3(s*cos(angle)*reach,-.049-.04*t,-.107+sin(angle)*reach)
		var tone=INK.lerp(NUT,.39 if j%2 else .12)
		feather(root,tip,.084-.032*t,tone,.048)
		feather(root+Vector3.UP*.017,root.lerp(tip,.54)+Vector3.UP*.017,.089-.025*t,BODY.lerp(NUT,.18+.12*(j%3)),.042)
		feather(root-Vector3.UP*.018,root.lerp(tip,.46)-Vector3.UP*.018,.082-.012*t,PEARL.lerp(GREY,.12+.17*(j%3)),.017)
	c.done(key)

func spawn(parent,g):
	var a=c.spawn(parent,KEY)
	var links=[]
	var feet=[]
	for side in [-1,1]:
		var inner0=c.spawn(a,KEY+"Calamus"+str(side),Vector3(.066*side,.05,.0))
		var outer0=c.spawn(inner0,KEY+"Tip"+str(side),Vector3(.483*side,.021,.167))
		links.append([inner0,outer0,side])
		feet.append(c.spawn(a,KEY+"Tarsus",Vector3(.046*side,-.043,.005)))
	# One additional draw for both moving wings, three crossing strikes and
	# their sparks. No render history or asynchronous animations to restore.
	var trail=MultiMeshInstance3D.new()
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	var plane=QuadMesh.new()
	plane.size=Vector2.ONE
	batch.mesh=plane
	batch.instance_count=96
	for i in 96:batch.set_instance_transform(i,Transform3D.IDENTITY)
	trail.multimesh=batch
	trail.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trail.custom_aabb=AABB(-Vector3.ONE*65.,Vector3.ONE*130.)
	var material=ShaderMaterial.new()
	material.shader=SUN
	material.render_priority=3
	trail.material_override=material
	parent.add_child(trail)
	var mark=g.marks.create(parent,1.08,2)
	var lamp=g.fx.radiance(parent,GOLD,2.46,.0,.0,1.44)
	return {"body":a,"wings":links,"feet":feet,"mat":material,"trail":trail,"mark":mark,"lamp":lamp}

# --- carrying. One rule for the drawn feet and for the shoulders that hang in them.
const FOOT=Vector3(.046,-.043,.005)
const REACH=.146     # from the hip of the bird to the root of its toes: they hook over what it holds

static func size()->float:return 1.62 if Looks.on("look_osprey") else 1.145

static func attitude(w,q:Vector2,yaw:float,pitch:float,bank:float)->Basis:
	var b:Basis=w.frame(q)
	b=b.rotated(b.y,yaw)
	b=b.rotated(b.x,pitch)
	return b.rotated(b.z,-bank)

# The load pulls the legs down however steep the bird climbs. They close in to
# the width of the shoulders.
static func leg(pitch:float,half:float,side:int)->Vector3:
	return Vector3(clampf(-pitch*.85,-.3,.8),.0,side*asin(clampf((half/size()-FOOT.x)/REACH,-.4,.4)))

# The middle of the left and of the right claw in the world.
static func talons(w,q:Vector2,h:float,yaw:float,pitch:float,bank:float,half:float)->Array:
	var at=Transform3D(attitude(w,q,yaw,pitch,bank).scaled_local(Vector3.ONE*size()),w.spot(q,h))
	var out=[]
	for side in [-1,1]:
		out.append(at*(Vector3(FOOT.x*side,FOOT.y,FOOT.z)+Basis.from_euler(leg(pitch,half,side))*Vector3(.0,-REACH,.0)))
	return out

# The bird between its last two ticks, as bodies.gd draws the one it carries.
func between(f,g):
	var a=clampf(g.step_bank/.025,.0,1.)
	var old=f.get("was")
	if old==null or a>=1. or old[0].distance_squared_to(f.q)>1.:return f
	var o=f.duplicate()
	o.q=old[0].lerp(f.q,a)
	o.h=lerpf(old[1],f.h,a)
	o.yaw=lerp_angle(old[2],f.yaw,a)
	o.pitch=lerpf(old[3],f.pitch,a)
	o.bank=lerpf(old[4],f.bank,a)
	o.age=f.age-1.+a
	return o

func pose(v,now,g):
	var w=g.world
	var f=between(now,g)
	var b=attitude(w,f.q,f.yaw,f.pitch,f.bank)
	var ease=smoothstep(.0,17.,f.age)*(1.-smoothstep(811.,840.,f.age))
	v.body.transform=Transform3D(b.scaled_local(Vector3.ONE*maxf(.003,(1.62 if grand else 1.145)*ease)),w.spot(f.q,f.h))
	var t=f.age*.025
	var pass_tick=fposmod(f.age,136.)
	var hunting=f.target>0
	var diving=smoothstep(35.,69.,pass_tick)*(1.-smoothstep(76.,98.,pass_tick)) if hunting else .0
	var grab=smoothstep(65.,78.,pass_tick)*(1.-smoothstep(84.,101.,pass_tick)) if hunting else .0
	# The feet hold on to whatever they carry, the wings work hard for it.
	var load0=.0
	if f.get("cargo",0):load0=smoothstep(.0,5.,f.age-f.cargo_at) if !f.dropped else 1.-smoothstep(.0,12.,f.age-f.dropped)
	var half=.055
	if load0>.0:
		var body=g.bodies.active.get(f.cargo)
		if body:half=body.half_width()
	var spring=smoothstep(76.,87.,pass_tick)*(1.-smoothstep(96.,117.,pass_tick)) if hunting else .0
	var beat=t*(8.6 if grand else 15.3)+f.id
	var lift=.25+.75*smoothstep(-.36,.74,sin(t*3.1+.71))
	var fold=diving*(1.-.86*grab)
	var m=v.mat
	var height=f.h
	for i in 2:
		var pair=v.wings[i]
		var side=pair[2]
		var stroke=lift*(1.-.88*diving)+.76*spring
		if grand:stroke=(.42+.58*lift)*(1.-.92*diving)+.62*spring
		stroke=lerpf(stroke,1.28,load0)
		var arm=.12+(.66 if grand else .48)*stroke*sin(beat)+.49*grab-.34*spring
		var hand=-.23+.37*stroke*sin(beat-.74)+.13*grab
		pair[0].rotation=Vector3(.053*sin(beat),side*(.496*fold+.184*grab),side*arm)
		pair[1].rotation=Vector3(.078*sin(beat-.29),side*(.116+.917*fold),side*hand)
		v.feet[i].rotation=Vector3(1.02-1.42*grab,.19*side*grab,.135*side).lerp(leg(f.pitch,half,side),load0)
		var wrist=pair[1].global_transform
		m.set_shader_parameter("first_left" if i==0 else "first_right",wrist*Vector3(.601*side,-.069,-.188))
		m.set_shader_parameter("inner_left" if i==0 else "inner_right",wrist*Vector3(.463*side,-.062,-.36))

	var locked=smoothstep(.0,10.,pass_tick)*(1.-smoothstep(78.,86.,pass_tick)) if hunting else .0
	var impact=(pass_tick-80.)*.025 if hunting and f.prey==f.target and f.hits>0 and pass_tick>=80 else -.2
	var flash=smoothstep(.0,.062,impact)*(1.-smoothstep(.085,.46,impact)) if impact>=.0 else .0
	var radius=lerpf(.716+.038*sin(5.*t),.281,smoothstep(39.,79.,pass_tick))
	v.mark.position=w.spot(f.dest)
	v.mark.set_instance_shader_parameter("charge_progress",1.+smoothstep(.0,81.,pass_tick))
	g.marks.display(v.mark,radius,.022+.012*diving,.0,GOLD,(.56+.31*diving)*locked)
	var pull=clampf((1.7-height)/1.14,.0,1.)
	v.lamp.position=w.spot(f.dest,.754)
	v.lamp.light_energy=g.fx.test_gain*((.28 if grand else 1.)*(.381+.57*diving+pull)*locked+(.55 if grand else 1.)*4.41*flash)
	v.lamp.visible=v.lamp.light_energy>.01
	var direction=f.start.direction_to(f.dest)
	if direction==Vector2.ZERO:direction=Vector2(sin(f.yaw),cos(f.yaw))
	var ground=w.frame(f.dest)
	m.set_shader_parameter("beak",b.z)
	m.set_shader_parameter("back",b.y)
	m.set_shader_parameter("right_axis",b.x)
	m.set_shader_parameter("contact_at",w.spot(f.dest,.414))
	m.set_shader_parameter("strike_along",ground.x*direction.x+ground.z*direction.y)
	m.set_shader_parameter("strike_up",ground.y)
	m.set_shader_parameter("surge",diving+.34*spring)
	m.set_shader_parameter("clock",t)
	m.set_shader_parameter("strike",impact)
	m.set_shader_parameter("life",ease)
	v.trail.visible=ease>.01 and !grand
