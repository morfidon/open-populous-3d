extends RefCounted

# One authored shell, one material and one draw group shared by the
# visible beach animals. TEXCOORD_0 keeps the actual atlas coordinates.
# TEXCOORD_1 holds the per-vertex joint and its two continuous skin weights.
const Model=preload("res://models/crab.glb")
const Paint=preload("res://shore_crab.gdshader")
const STRIDE=.105
const FEET=[
	Vector3(0.203764,0,-0.04235),
	Vector3(0.20812,0,0.010164),
	Vector3(0.202554,0,0.100188),
	Vector3(0.13794,0,0.174724),
	Vector3(-0.203764,0,-0.04235),
	Vector3(-0.20812,0,0.010164),
	Vector3(-0.202554,0,0.100188),
	Vector3(-0.13794,0,0.174724)]
const GROUP=[.0,.5,.0,.5,.5,.0,.5,.0]
const HIP=[
	Vector3(0.085668,0.0607032,-0.0065021),
	Vector3(0.08349,0.0621207,0.0151683),
	Vector3(0.082764,0.0531973,0.0378962),
	Vector3(0.06534,0.042263,0.0630554),
	Vector3(-0.085668,0.0607032,-0.0065021),
	Vector3(-0.08349,0.0621207,0.0151683),
	Vector3(-0.082764,0.0531973,0.0378962),
	Vector3(-0.06534,0.042263,0.0630554)]
const BEND=[
	Vector3(0.1662421,0.0705191,-0.0459567),
	Vector3(0.1620945,0.0821349,-0.0007897),
	Vector3(0.1271535,0.0944609,0.0501151),
	Vector3(0.0939753,0.0911445,0.0897695),
	Vector3(-0.1662107,0.070663,-0.0459846),
	Vector3(-0.1620837,0.0821719,-0.0007962),
	Vector3(-0.1267768,0.0949352,0.0498645),
	Vector3(-0.0940086,0.0910922,0.0898293)]
const PALM=[
	Vector4(0.071632,0.0585531,-0.0406533,0.),
	Vector4(-0.071632,0.0585531,-0.0406533,0.)]
const PIN=[
	Vector4(0.078892,0.0808347,-0.1173423,0.),
	Vector4(-0.078892,0.0808347,-0.1173423,0.)]
const AXIS=[
	Vector4(0,-0.9940654,0.1087843,0.),
	Vector4(0,0.9940654,-0.1087843,0.)]
const STALK=[
	Vector4(0.034848,0.0516968,-0.0704835,0.),
	Vector4(-0.034848,0.0516968,-0.0704835,0.)]
var mesh:Mesh
var paint=ShaderMaterial.new()
var contacts=PackedVector4Array()
var gestures=PackedVector4Array()
var world

func _init(g):
	world=g.world
	var model=Model.instantiate()
	var body=model if model is MeshInstance3D else model.find_children("*","MeshInstance3D",true,false)[0]
	mesh=body.mesh
	var surface=body.get_active_material(0)
	paint.shader=Paint
	paint.set_shader_parameter("shell_atlas",surface.albedo_texture)
	paint.set_shader_parameter("shell_normal",surface.normal_texture)
	paint.set_shader_parameter("shell_rough",surface.roughness_texture)
	var leg_root=PackedVector4Array()
	var leg_knee=PackedVector4Array()
	var leg_tip=PackedVector4Array()
	for joint in FEET.size():
		var toe=FEET[joint]
		var root=HIP[joint]
		var knee=BEND[joint]
		leg_root.append(Vector4(root.x,root.y,root.z,knee.distance_to(toe)))
		leg_knee.append(Vector4(knee.x,knee.y,knee.z,knee.distance_to(root)))
		leg_tip.append(Vector4(toe.x,toe.y,toe.z,GROUP[joint]))
	paint.set_shader_parameter("hip",leg_root)
	paint.set_shader_parameter("crook",leg_knee)
	paint.set_shader_parameter("sole",leg_tip)
	paint.set_shader_parameter("grip",PackedVector4Array(PALM))
	paint.set_shader_parameter("claw_joint",PackedVector4Array(PIN))
	paint.set_shader_parameter("claw_axis",PackedVector4Array(AXIS))
	paint.set_shader_parameter("stalk",PackedVector4Array(STALK))
	model.free()
	contacts.resize(16)
	gestures.resize(8)
	submit()

func pose(tp,pool,index,c,age,t,gait,anchor:Vector3,basis:Basis,up:Vector3):
	# A stroke always completes before either pause. The hind legs relax
	# while the eye stalks look around. The raised pincer changes between
	# stops and is back out of the way before the next sidestep.
	var returning=age>=c.dash+c.rest
	var local=age-(c.dash+c.rest if returning else .0)
	var wait=c.period-2.*c.dash-c.rest if returning else c.rest
	var still=clampf((local-c.dash)/maxf(.001,wait),.0,1.)
	var idle=smoothstep(.0,.28,still)*(1.-smoothstep(.68,1.,still))
	var tempo=smoothstep(.0,.391,minf(local,c.dash-local))
	var side=-1. if returning else 1.
	var claw=side*(-1. if c.pigment<.47 else 1.)
	var pinch=smoothstep(.317,.466,still)*(1.-smoothstep(.486,.693,still))
	var glance=sin(TAU*still)*idle
	gestures[index]=Vector4(claw*idle,pinch,glance,side*tempo)
	var stride=c.stride
	var phase=fposmod(t*c.rate+c.offset,1.)
	pool.set_instance_custom_data(index,Color(gait,stride,phase,c.pigment))
	# Project each planted toe to the same exposed triangle as the globe.
	# Two vec4 values per crab suffice, with no additional scene nodes.
	# Distance taper keeps far crabs cheap and avoids LOD switches.
	var detail=1.-smoothstep(68.,201.,tp.g.cam.position.distance_squared_to(anchor))
	var gain=up.dot(anchor.normalized())/c.size
	for group in 2:
		var y=Vector4(-FEET[group*4].y,-FEET[group*4+1].y,-FEET[group*4+2].y,-FEET[group*4+3].y)
		if detail>.001:
			for leg in 4:
				var joint=group*4+leg
				var step_t=fposmod(gait+GROUP[joint],1.)
				var sweep=.25-step_t+smoothstep(.5,1.,step_t)
				var foot=FEET[joint]+Vector3.RIGHT*(stride*sweep)
				var point=anchor+basis*foot
				var altitude=tp._ground(world.coords(point)).x
				var delta=world.R+altitude-point.length()
				y[leg]=lerpf(y[leg],clampf(delta*gain,-.053,.053),detail)
		contacts[index*2+group]=y

func submit():
	paint.set_shader_parameter("floor_lift",contacts)
	paint.set_shader_parameter("gesture",gestures)
