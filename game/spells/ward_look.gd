extends RefCounted
# Pebbles rise into a ring, ivory plates close from the ground to the crown, and then
# the shell is almost gone until something strikes it.
const SHELL=preload("res://spells/shell.gdshader")
var life=14.
var k
var c
var dome
var mat
var end=12.
var hits=[]
var at0=0
var line={}

func windup(kit,ct):
	var r=kit.g.A.ACTIONS.ward.radius
	kit.task(ct.seconds,30.,func(t):
		var d=Vector2.from_angle(kit.rng.randf()*TAU)
		var q=ct.p+d*r*kit.rnd(.95,1.03)
		kit.card(kit.DUST,kit.at(q,.05),kit.dir(q,kit.disc(.15),.5+.5*t),.10,.36,.7,Color(.50,.44,.32),.42,2.,.0)
		if kit.rng.randf()<.5:kit.card(kit.SPARK,kit.at(q,.04),kit.dir(q,Vector2.ZERO,.7),.02,.012,.7,Color(2.4,1.9,1.),.7*t,1.))

static func warm(kit)->Array:
	var o=MeshInstance3D.new()
	o.mesh=SphereMesh.new()
	var s=ShaderMaterial.new()
	s.shader=SHELL
	s.set_shader_parameter("grain",kit.grain())
	o.material_override=s
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return [o]

func setup(kit,ct):
	k=kit
	c=ct
	end=c.life
	life=c.life+.4
	dome=MeshInstance3D.new()
	var m=SphereMesh.new()
	m.radius=1.
	m.height=1.
	m.is_hemisphere=true
	m.radial_segments=56
	m.rings=16
	dome.mesh=m
	mat=ShaderMaterial.new()
	mat.shader=SHELL
	mat.render_priority=5
	mat.set_shader_parameter("veil",kit.knob("ward",.72))
	mat.set_shader_parameter("grain",kit.grain())
	dome.material_override=mat
	dome.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.transform=Transform3D(kit.w.frame(c.p).scaled_local(Vector3(c.r,c.r*.62,c.r)),kit.at(c.p,-.30))
	kit.add_child(dome)
	for i in 8:hits.append(Vector4(0.,1.,0.,-9.))
	var n=54
	for j in kit.many(n):
		var a=(j+kit.rng.randf()*.6)*TAU/n
		var q=c.p+Vector2.from_angle(a)*c.r*kit.rnd(.975,1.04)
		if kit.w.altitude(q)<.05:continue
		var s=kit.rnd(.11,.24)
		kit.rise(q,kit.dir(q,Vector2.ZERO,s*.42),Vector3(s,s*.75,s*.9),end+26.,kit.rng.randf()*.2,.4,.3,Color("a8977a").darkened(kit.rng.randf()*.3))
	kit.mark("pressed",c.p,.0,Vector2.ONE*c.r*2.33,end+20.,.5,10.,Color.WHITE,.95)
	# The line that stays for the whole life: inside it people are safe.
	line=kit.edge("bond",c.p,c.r,maxf(.1,end-c.age),1.25-.55*kit.dark(),.0,.35,1.,Color.WHITE,.0,.0,.03)
	kit.light(kit.at(c.p,1.5),Color("ffeccb"),c.r*1.35,2.2,.35,.4,2.2)
	kit.dust_ring(c.p,18,c.r*.96,.9,.55,1.1,Color(.48,.42,.31),.45)
	step(c.age,.0)

func struck(q:Vector2):
	var d=q-c.p
	if d.length_squared()>c.r*c.r*1.3:return
	# Blows are heard on the shell nearest the one who was hit, on the outside.
	var v=Vector3(d.x,maxf(.25,1.1-d.length()/c.r),d.y).normalized()
	hits[at0]=Vector4(v.x,v.y,v.z,k.now-get_meta("t"))
	at0=(at0+1)%8
	mat.set_shader_parameter("hits",PackedVector4Array(hits))

func step(age,_dt):
	mat.set_shader_parameter("age",age)
	mat.set_shader_parameter("left",end-age)
	mat.set_shader_parameter("hits",PackedVector4Array(hits))
	mat.set_shader_parameter("sun_dir",k.g.sun.global_transform.basis.z)
	var s=k.g.sun.light_color.srgb_to_linear()*k.g.sun.light_energy
	mat.set_shader_parameter("sun_col",Vector3(s.r,s.g,s.b))
	dome.visible=age<end

func release():
	end=minf(end,k.now-get_meta("t")+.35)
	life=end+.1
	if line.get("turn",.0)==.03:line.end=minf(line.end,k.now+.4)

func finish():
	if is_instance_valid(dome):dome.queue_free()
