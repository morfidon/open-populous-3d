extends Node3D
# The sea of a storm (storm_sea.gdshader) and the boat that has to live on it.
#   var sea=Sea.spread(c,middle,wind)      wind: map direction the waves run to
#   sea.carry(boat)                        from now on the boat rides these waves
#   sea.wall={..}                          one wave higher than all others, see rise()
#   sea.mark(boat,.5)                      what a lens looks at: it takes half the heave
# Everything lies on c.stage and leaves with the scene.
const REACH=34.
var c
var w
var o=Vector3.UP
var e1=Vector3.RIGHT
var e2=Vector3.BACK
var middle=Vector2.ZERO
var wind=Vector2.RIGHT
var clock=20.
var born=.0
var power=1.
var rows=[]
var wall=Vector4(-99.,.0,.0,9.)
var mat:ShaderMaterial
var flash=.0
var flash_from=Vector3.UP
var lantern=null     # a lamp row whose light lies on the water
var riders=[]

static func spread(c0,p:Vector2,to:Vector2,power0:float=1.):
	var sea=load("res://storm_sea.gd").new()
	sea.c=c0
	sea.w=c0.w
	sea.middle=p
	sea.power=power0
	sea.born=c0.t
	var f:Basis=c0.w.frame(p)
	sea.o=f.y
	sea.e1=f.x
	sea.e2=f.z
	sea.wind=to.normalized()
	for r in [[.0,9.6,.60],[.42,6.1,.33],[-.60,4.0,.17],[.2,2.3,.065]]:
		var d:Vector2=sea.wind.rotated(r[0])
		sea.rows.append(Vector4(d.x,d.y,r[1],r[2]))
	sea.build()
	c0.stage.add_child(sea)
	return sea

func build():
	mat=ShaderMaterial.new()
	mat.shader=preload("res://storm_sea.gdshader")
	for pair in [["o",o],["e1",e1],["e2",e2],["radius",w.R],["reach",REACH],["wind",wind],["row",PackedVector4Array(rows)],["field",w.tex],["currents",w.sea_mat.get_shader_parameter("currents")]]:mat.set_shader_parameter(pair[0],pair[1])
	# Rings that lie close together in the middle, where the lens is.
	var v=PackedVector3Array()
	var idx=PackedInt32Array()
	var rings=190
	var sides=300
	for i in rings+1:
		var k=float(i)/rings
		var r=REACH*(.42*k+.58*k*k*k)
		for j in sides:
			var a=TAU*(j+.5*(i%2))/sides
			v.append(Vector3(cos(a)*r,sin(a)*r,.0))
	for i in rings:
		for j in sides:
			var a=i*sides+j
			var b=i*sides+(j+1)%sides
			idx.append_array(PackedInt32Array([a,b,a+sides,b,b+sides,a+sides]))
	var all=[]
	all.resize(Mesh.ARRAY_MAX)
	all[Mesh.ARRAY_VERTEX]=v
	all[Mesh.ARRAY_INDEX]=idx
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,all)
	var m=MeshInstance3D.new()
	m.mesh=mesh
	m.material_override=mat
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb=AABB(-Vector3.ONE*(w.R+12.),Vector3.ONE*(w.R+12.)*2.)
	add_child(m)

func _process(_dt):
	if !is_instance_valid(w) or c.dead:return
	clock=20.+c.t-born
	mat.set_shader_parameter("clock",clock)
	mat.set_shader_parameter("power",power)
	mat.set_shader_parameter("wall",wall)
	mat.set_shader_parameter("flash",flash)
	mat.set_shader_parameter("flash_from",flash_from)
	var low=w.sea_mat.get_shader_parameter("sea_horizon")
	var top=w.sea_mat.get_shader_parameter("sea_zenith")
	if low!=null and top!=null:
		mat.set_shader_parameter("sky_low",low)
		mat.set_shader_parameter("sky_top",top)
	var warm=Vector4.ZERO
	if lantern!=null and lantern.has("now"):
		var at:Vector3=lantern.now
		warm=Vector4(at.x,at.y,at.z,lantern.lit*lantern.power*.9)
	mat.set_shader_parameter("lamp",warm)
	for r in riders:_ride(r)

# --- the same sums as the shader ---------------------------------------------
func flat(p:Vector2)->Vector2:
	var u:Vector3=w.up(p)
	var x=u.dot(e1)
	var y=u.dot(e2)
	var s=sqrt(x*x+y*y)
	if s<.00001:return Vector2.ZERO
	return Vector2(x,y)/s*atan2(s,u.dot(o))*w.R

func globe(f:Vector2,up:float)->Vector3:
	var r=f.length()
	var d=f/maxf(r,.0001)
	return (o*cos(r/w.R)+(e1*d.x+e2*d.y)*sin(r/w.R))*(w.R+up)

func calm(f:Vector2)->float:
	var lie=-w.altitude(w.coords(globe(f,.0)))
	var wide=lie
	for i in 6:wide-=w.altitude(w.coords(globe(f+Vector2.from_angle(i*1.0472)*2.4,.0)))
	return smoothstep(.25,1.75,wide/7.)*smoothstep(.1,1.2,lie)*(1.-smoothstep(.82,1.,f.length()/REACH))

func wave(f:Vector2,still:float)->Vector3:
	var up=.0
	var lean=Vector2.ZERO
	var group0=.80+.20*sin(f.dot(Vector2(.21,.13))-clock*.23)*sin(f.dot(Vector2(-.11,.24))+clock*.17+1.3)
	for i in rows.size():
		var d=Vector2(rows[i].x,rows[i].y)
		var s=TAU/rows[i].z*f.dot(d)-sqrt(22./rows[i].z)*clock+i*1.7
		var h=.5+.5*sin(s)
		up+=rows[i].w*2.*h*h*sqrt(h)
		lean+=d*rows[i].w*.62*cos(s)
	var hump=power*group0*still
	up*=hump
	lean*=hump
	var across=f.dot(Vector2(-wind.y,wind.x))-wall.y
	var y=across/wall.w
	var x=f.dot(wind)-wall.x+1.6*y*y
	var body=exp(-pow(x/(2.1 if x>.0 else 3.8),2.))*(1.-smoothstep(.45,1.,absf(y)))*still
	up=up*(1.-.45*body)+wall.z*body*(.95+.05*sin(across*.9+clock*1.3))
	lean+=wind*wall.z*.30*body*body
	return Vector3(up,lean.x,lean.y)

func surface(f:Vector2,still:float)->Vector3:
	var v=wave(f,still)
	return globe(f+Vector2(v.y,v.z),v.x+.17)

# --- the boat ----------------------------------------------------------------
# more: "lift" how high she floats, "sink" 0..1 she goes under, "roll" extra.
func carry(b,more:Dictionary={}):
	c.boats.erase(b)
	var r={"b":b,"lift":.06,"sink":.0,"roll":.0,"spray":null,"was":.0,"slam":-9.}
	r.merge(more,true)
	riders.append(r)
	_ride(r)
	return r

func _ride(r:Dictionary):
	var b=r.b
	if !is_instance_valid(b.node):return
	var f=flat(b.p)
	var still=calm(f)
	# Her bow is +x of the node, the map direction (cos,-sin) of the heading.
	var ahead=Vector2(cos(b.heading),-sin(b.heading))
	var side=Vector2(-ahead.y,ahead.x)
	var long=.80*b.span/1.94
	var bow=surface(f+ahead*long,still)
	var stern=surface(f-ahead*long,still)
	var left=surface(f-side*.42,still)
	var right=surface(f+side*.42,still)
	var mid=surface(f,still)
	var x=(bow-stern).normalized()
	var z=(right-left).normalized()
	var y=z.cross(x).normalized()
	if y.dot(mid)<.0:y=-y
	z=x.cross(y).normalized()
	var turn=Basis(x,y,z).orthonormalized()
	turn=turn.rotated(turn.x,.10*sin(clock*1.7)+r.roll)
	# She never sits deeper than the water at her ends allows.
	var at=mid.lerp((bow+stern)*.5,.45)+mid.normalized()*(r.lift-r.sink*1.9)
	# Wood is slower than water: it follows, a little late.
	if r.has("xf"):
		var k=1.-exp(-c.lapse*7.)
		var old:Transform3D=r.xf
		turn=Basis(old.basis.orthonormalized().get_rotation_quaternion().slerp(turn.get_rotation_quaternion(),k))
	r.xf=Transform3D(turn,at)
	b.node.transform=r.xf
	if b.lamp and !b.lamp.has("who"):b.lamp.at=b.node.transform*(Vector3(1.47,.62,.0)*b.span/1.94)
	# Her bow falls into the next wave: that throws water.
	var tilt=x.dot(mid.normalized())
	if r.spray and tilt<-.02 and r.was>=-.02 and clock>r.slam+1.1:
		r.slam=clock
		r.spray.call(b.node.transform*Vector3(.95*b.span/1.94,.12,.0),ahead)
	r.was=tilt

# Something a lens can look at in a boat: {"now"}. share = how much of the rise
# and fall it goes along with. The rest is what makes one see the sea move.
func mark(b,h:float=.45,share:float=.5,mean:float=.85)->Dictionary:
	var m={"now":b.node.position}
	var step=func():
		if !is_instance_valid(b.node):return
		var up=b.node.position.normalized()
		var high=b.node.position.length()-w.R
		m.now=w.up(b.p)*(w.R+lerpf(mean,high,share)+h)
	step.call()
	preload("res://stagecraft.gd").drive(c,self,step)
	return m

# One wave higher than the boat: it comes along the wind from `from` metres
# behind the middle, grows to `high` and runs on until the scene says stop.
func rise(from:float,to:float,high:float,secs:float,side:float=.0,half:float=11.):
	var t0=c.t
	while c.running() and c.t<t0+secs:
		var k=(c.t-t0)/secs
		wall=Vector4(lerpf(from,to,k),side,high*smoothstep(.0,.35,k),half)
		await c.beat
	wall=Vector4(to,side,high,half)
