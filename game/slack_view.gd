extends Node3D

# The standing sea, the light on both arcs, and the way the camera is
# brought to the ground where it will be settled.
const WALL=preload("res://slack_wall.gdshader")
const COLS=224
const ROWS=12
const RING=10.7
var g
var w
var o
var wall
var mat
var ring
var lamps=[]
var shown=""
var began=-1.
var stars=[]
var key
var grove=[] # crowns inside the ring, drawn under water while it stands
var sunk=-1.

func _init(game,owner_ref,vigil_view):
	g=game
	o=owner_ref
	w=g.world
	name="Slack"
	set_meta("ring",vigil_view.ring_mat)

func reset():
	_bare(.0)
	grove=[]
	sunk=-1.
	for n in [wall,ring,key]+lamps+stars:
		if is_instance_valid(n):n.queue_free()
	wall=null
	ring=null
	key=null
	lamps=[]
	stars=[]
	shown=""

func _mesh():
	var v=PackedVector3Array()
	var uv=PackedVector2Array()
	var idx=PackedInt32Array()
	for y in ROWS+1:
		for x in COLS+1:
			v.append(Vector3(x,y,0))
			uv.append(Vector2(float(x)/COLS,float(y)/ROWS))
	for y in ROWS:
		for x in COLS:
			var a=y*(COLS+1)+x
			idx.append_array([a,a+1,a+COLS+1,a+1,a+COLS+2,a+COLS+1])
	var arr=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=v
	arr[Mesh.ARRAY_TEX_UV]=uv
	arr[Mesh.ARRAY_INDEX]=idx
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	return m

func _build(s):
	mat=ShaderMaterial.new()
	mat.shader=WALL
	mat.set_shader_parameter("field",w.tex)
	mat.set_shader_parameter("centre",s.p)
	wall=MeshInstance3D.new()
	wall.mesh=_mesh()
	wall.material_override=mat
	wall.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wall.custom_aabb=AABB(Vector3(-26,-8,-26),Vector3(52,20,52))
	add_child(wall)
	wall.transform=Transform3D(w.frame(s.p),w.spot(s.p))
	ring=g.marks.create(self,11.4,1)
	ring.material_override=get_meta("ring")
	ring.position=w.spot(s.p)
	ring.visible=true
	var axis=((g.BASE-g.RED)/o.vigils.metric(s.p)).normalized()
	for side in 2:
		var q=s.p+axis*(6.8 if !side else -6.8)*o.vigils.metric(s.p)
		var a=Node3D.new()
		add_child(a)
		a.transform=Transform3D(w.frame(q),w.spot(q,3.4))
		var lamp=g.fx.radiance(a,[Color("7fbcff"),Color("ff7448")][side],11.,.0,.0,1.1)
		lamps.append(a)
		a.set_meta("lamp",lamp)
	# One plain light over the middle, so blue stays blue and red stays red.
	key=Node3D.new()
	add_child(key)
	key.transform=Transform3D(w.frame(s.p),w.spot(s.p,11.))
	key.set_meta("lamp",g.fx.radiance(key,Color("fff1df"),25.,.0,.0,.5))
	var scale0=o.vigils.metric(s.p)
	for i in w.props.size():
		var a=w.props[i]
		if a.kind not in [w.trees,w.oak] or a.get("cleared",false):continue
		if ((a.p-s.p)/scale0).length()<RING:grove.append([a,i])
	for a in g.climate.woods:
		if a.get("kind","")!="oak" or a.get("cleared",false) or !is_instance_valid(a.node):continue
		if ((a.p-s.p)/scale0).length()<RING:grove.append([a,-1,a.node.scale])
	# Lanterns hang over the wall, one for each person who came.
	for i in 22:
		var star=g.fx.flame(self,Color("ffc873"),.7,.7,.0)
		stars.append(star)

# The sea lays the trees inside the ring flat, so a fighter is never lost under
# a crown. Only the picture changes: timber, saves and shadows of the match do not.
func _bare(k):
	if is_equal_approx(k,sunk):return
	sunk=k
	var left=maxf(.002,1.-k)
	for row in grove:
		var a=row[0]
		if row[1]<0:
			if is_instance_valid(a.node):a.node.scale=row[2]*left
		elif row[1]<w.props.size() and is_same(w.props[row[1]],a):
			# A new island may already stand here when the match starts over.
			w.position_prop(a)
			if k<=.0:continue
			var pose=a.view_pose
			var foot=w.spot(a.p)
			a.mm.set_instance_transform(a.id,Transform3D(pose.basis.scaled(Vector3.ONE*left),foot+(pose.origin-foot)*left))

func render(_dt):
	var k=o.slack
	if !k.on and wall==null:return
	if !k.on and g.state=="play":
		reset()
		return
	var s=k.s
	if s.is_empty():return
	if wall==null:_build(s)
	var now=g.tick_count*.025+(minf(.025,g.step_bank) if g.state=="play" else g.final_t)
	var age=now-s.at*.025
	if shown!=s.phase:
		shown=s.phase
		if s.phase in ["lift","duel"] and g.state=="play" and !g.photo:
			g.focus=s.p
			g.zoom=24. if s.phase=="lift" else 20.
	var rise=.0
	var out=.0
	match s.phase:
		"call":rise=.0
		"lift":rise=smoothstep(.2,3.1,age)
		"duel":rise=1.
		"fall":
			rise=1.
			out=smoothstep(.0,3.2,age)
	wall.visible=rise>.001
	mat.set_shader_parameter("rise",rise)
	mat.set_shader_parameter("break_out",out)
	mat.set_shader_parameter("clock",now)
	var tone=Color("8fe6e0").srgb_to_linear()
	var called=clampf(age/2.5,.0,1.) if s.phase=="call" else 1.
	var left=clampf(1.-age/(k.LIMIT*.025),.0,1.) if s.phase=="duel" else called
	ring.set_instance_shader_parameter("paint",Vector4(tone.r,tone.g,tone.b,called*(1.-out)))
	ring.set_instance_shader_parameter("state",Vector4(RING,left,.35+.65*float(s.phase!="duel"),now))
	for side in 2:
		var lamp=lamps[side].get_meta("lamp")
		lamp.light_energy=g.fx.test_gain*1.1*rise*(1.-out)
	if key:key.get_meta("lamp").light_energy=g.fx.test_gain*3.8*rise*(1.-out)
	_bare(snappedf(smoothstep(.1,.8,rise),.05))
	var scale0=o.vigils.metric(s.p)
	for i in stars.size():
		var a=i*TAU/stars.size()+now*.045
		var q=s.p+Vector2.from_angle(a)*(11.4+.5*sin(i*2.1))*scale0
		var h=4.4+.35*sin(now*.9+i*1.7)+(1.-rise)*-3.4+out*5.*(.5+.5*sin(i*3.7))
		stars[i].position=w.spot(q,h)
		var warm=Color("ffc873").srgb_to_linear()
		stars[i].set_instance_shader_parameter("glaze",Vector4(warm.r,warm.g,warm.b,.85*rise*(1.-.5*out)*(.8+.2*sin(now*3.+i))))
