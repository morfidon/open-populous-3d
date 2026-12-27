extends RefCounted

# A continuous glow belongs to the field that casts it. A brief contact
# belongs to the simulation step when it actually lands. Neither owns
# timers or gameplay objects in the saved match.
const TRACKS=preload("res://splinter_wave.gdshader")
const CORONA=preload("res://tempest_glow.gdshader")
const PLUME=preload("res://vent_fury.gdshader")
const RENEWAL=preload("res://renewal.gdshader")
const SPRAY=preload("res://crossing_light.gdshader")
const CAP=24
const SKY=0
const STORM=1
const ROCK=2
const FAULT=3
const VENT=4
const LIFE=[.83,.56,.71,1.14,1.28]
static var cuts
static var arcs
static var smoke
static var sprouts
static var ford
var foam=ShaderMaterial.new()
var surge=MeshInstance3D.new()
var lantern
var crossing=false
var bank
var channel
var formed=.0
var g
var w
var grain
var material=ShaderMaterial.new()
var corona=ShaderMaterial.new()
var plume=ShaderMaterial.new()
var marks=MultiMesh.new()
var view=MultiMeshInstance3D.new()
var active=[]
var serial=0

# One parameterized strip for each filament or tongue of flame. No
# positions are rebuilt per frame, even when many meteors overlap.
static func _template(ribbons,segments,bits):
	var v=PackedVector3Array()
	var idx=PackedInt32Array()
	for band in ribbons:
		for i in range(segments+1):
			var start=v.size()
			v.append(Vector3(float(i)/segments,-1.,band))
			v.append(Vector3(float(i)/segments,1.,band))
			if i<segments:
				idx.append_array(PackedInt32Array([start,start+1,start+2,start+2,start+1,start+3]))
	for j in bits:
		var start=v.size()
		for q in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,-1),Vector2(1,1)]:
			v.append(Vector3(q.x,q.y,ribbons+j))
		idx.append_array(PackedInt32Array([start,start+1,start+2,start+2,start+1,start+3]))
	var arr=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=v
	arr[Mesh.ARRAY_INDEX]=idx
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	return mesh

static func prepare():
	if cuts==null:
		cuts=_template(12,18,18)
		arcs=_template(9,24,18)
		smoke=_template(9,24,36)
		sprouts=_template(18,26,78)
		ford=_template(16,54,112)

func _init(parent,game,noise):
	g=game
	w=g.world
	grain=noise
	prepare()
	material.shader=TRACKS
	material.render_priority=3
	material.set_shader_parameter("field",w.tex)
	material.set_shader_parameter("grain",grain)
	corona.shader=CORONA
	corona.render_priority=2
	corona.set_shader_parameter("grain",grain)
	plume.shader=PLUME
	plume.render_priority=-1
	plume.set_shader_parameter("grain",grain)
	marks.transform_format=MultiMesh.TRANSFORM_3D
	marks.use_custom_data=true
	marks.mesh=cuts
	marks.instance_count=CAP
	marks.visible_instance_count=0
	view.multimesh=marks
	view.material_override=material
	view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	view.custom_aabb=AABB(Vector3(-62,-62,-62),Vector3.ONE*124.)
	view.visible=false
	parent.add_child(view)
	foam.shader=SPRAY
	foam.set_shader_parameter("field",w.tex)
	foam.set_shader_parameter("grain",grain)
	foam.set_shader_parameter("opacity",.0)
	surge.mesh=ford
	surge.material_override=foam
	surge.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	surge.custom_aabb=view.custom_aabb
	surge.visible=false
	parent.add_child(surge)
	lantern=g.fx.radiance(parent,Color("81edff"),3.64,.0,.0,1.27)
	lantern.light_specular=.091
	lantern.visible=false

func make_growth(parent):
	var obj=MeshInstance3D.new()
	obj.mesh=sprouts
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obj.custom_aabb=view.custom_aabb
	var ink=ShaderMaterial.new()
	ink.shader=RENEWAL
	ink.set_shader_parameter("field",w.tex)
	ink.set_shader_parameter("grain",grain)
	ink.set_shader_parameter("opacity",.0)
	obj.material_override=ink
	obj.visible=false
	parent.add_child(obj)
	return obj

func bridge(p,axis,offset=.0):
	# A second bridge cannot begin until this edit is complete. A single
	# resident sheet follows the actual delay across the chart.
	if axis.length_squared()<.2:return false
	crossing=true
	formed=w.phase-offset
	bank=p
	channel=axis.normalized()
	foam.set_shader_parameter("anchor",bank)
	foam.set_shader_parameter("axis",channel)
	return true

func restore_bridge():
	# Continue a saved lift at its real position, without requesting a
	# second cast or serializing any private rendering state.
	var layout=w.sea_mat.get_shader_parameter("bridge_axis")
	var birth=w.sea_mat.get_shader_parameter("formed")
	if !(layout is Vector4) or !layout.is_finite():return
	if typeof(birth)!=TYPE_FLOAT or !is_finite(birth):return
	var age=w.phase-birth
	if age<-.001 or age>=2.73:return
	bridge(Vector2(layout.x,layout.y),Vector2(layout.z,layout.w),maxf(.0,age))

func _end_bridge():
	crossing=false
	surge.visible=false
	lantern.visible=false
	lantern.light_energy=.0

func _waterline(tail):
	var age=w.phase-formed+clampf(g.step_bank,.0,.02499)+tail
	var strength=1.-smoothstep(.0,.86,tail)
	if age<.0 or age>=2.73 or strength<=.0:
		_end_bridge()
		return
	var near=g.cam.position.dot(w.up(bank))>=w.R-7. and g.distance_gain(bank)>.019
	surge.visible=near
	lantern.visible=near
	if !near:return
	var lift=clampf((age-.332)/1.38,.0,1.)
	foam.set_shader_parameter("age",age)
	foam.set_shader_parameter("opacity",strength*smoothstep(.0,.21,age)*(1.-smoothstep(2.08,2.73,age)))
	lantern.position=w.spot(bank+channel*(10.*lift-5.),.91+.216*sin(lift*PI))
	lantern.light_energy=1.79*strength*g.fx.test_gain*smoothstep(.031,.436,age)*(1.-smoothstep(1.61,2.181,age))

func make_crown(parent,volcano):
	var obj=MeshInstance3D.new()
	obj.mesh=smoke if volcano else arcs
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obj.material_override=plume if volcano else corona
	obj.custom_aabb=AABB(Vector3(-4.,-1.,-4.),Vector3(8.,10.,8.))
	obj.visible=false
	parent.add_child(obj)
	return obj

func charge(obj,z,power,tail=.0):
	var eruption=z.id=="caldera"
	var interval=1.34 if eruption else .96
	var count=3 if eruption else 6
	var left=z.next-z.age
	# An eruption can wait for an earlier terrain edit. Its launch belongs
	# to the confirmed pulse, even if the warning is already fully charged.
	var rising=1.-smoothstep(.0,.52 if eruption else .39,left) if z.pulse<count else .0
	var after=maxf(.0,interval-left+tail)
	var glow=1.-smoothstep(.014,.89 if eruption else .33,after) if z.pulse>0 and z.pulse<=count else .0
	rising*=1.-smoothstep(.0,.28,tail)
	var phase=z.age+tail
	if eruption:
		phase-=maxf(.0,z.life-6.2)
		obj.set_instance_shader_parameter("blows",float(mini(z.pulse,count)))
	obj.set_instance_shader_parameter("rhythm",Vector4(phase,power,rising,glow))
	obj.visible=power>.0001 and ((eruption and z.pulse>0) or glow+rising>.0001)
	return glow

func _place(i,a):
	# The transform transports the map anchor and radius to one instance.
	# Its vertex path then uses the real spherical chart and live elevation.
	marks.set_instance_transform(i,a[0])
	marks.set_instance_custom_data(i,a[1])

func hit(p,kind,radius,heading=.0):
	if g.distance_gain(p)<.026 or g.cam.position.dot(w.up(p))<w.R-7.:return
	if active.size()>=CAP:return
	serial+=1
	var pose=Transform3D(Basis.IDENTITY,Vector3(p.x,radius,p.y))
	var data=Color(kind,heading,g.elapsed,fposmod(serial*.618033989,1.))
	var packet=[pose,data,g.elapsed,g.elapsed+LIFE[kind]]
	_place(active.size(),packet)
	active.append(packet)

func ground(p,cause,height):
	# Water and rooftops have their own impact responses. Luminous
	# fissures may only travel over dry rock beneath a real ground hit.
	if height>.35 or w.altitude(p)<=.07:return
	if cause=="meteor":
		hit(p,ROCK,1.49,Vector2(-.187,-.04).angle())
	elif cause=="quake":
		var fault=w.sea_mat.get_shader_parameter("fault_axis")
		var axis=Vector2.RIGHT
		if fault is Vector4:
			axis=Vector2(fault.z,fault.w)
			if axis.dot(p-Vector2(fault.x,fault.y))<.0:axis=-axis
		hit(p,FAULT,1.21,axis.angle())

func clear():
	_end_bridge()
	active.clear()
	marks.visible_instance_count=0
	view.visible=false
	serial=0

func render(tail=.0):
	if crossing:_waterline(tail)
	if active.is_empty():return
	var now=g.elapsed+clampf(g.step_bank,.0,.02499)+tail
	var fade=1.-smoothstep(.0,.86,tail)
	for i in range(active.size()-1,-1,-1):
		if fade>.0 and now<active[i][3] and now>=active[i][2]:continue
		var last=active.pop_back()
		if i<active.size():
			active[i]=last
			_place(i,last)
	marks.visible_instance_count=active.size()
	view.visible=!active.is_empty()
	if view.visible:
		material.set_shader_parameter("clock",now)
		material.set_shader_parameter("gain",fade*g.fx.test_gain)
