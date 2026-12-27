extends RefCounted
# A sea of cloud with a real inside: marched through a small repeating volume
# of round heads, lit by a moon and by one warm lamp.
# One sheet before the lens does it all, so there is no mesh to see an edge of.
const SIDE=96
const ROCKS=6
# Both textures live as long as a cloud that is drawn with them.
static var kept:WeakRef

class Tiles extends RefCounted:
	var heads:ImageTexture3D
	var rolls:ImageTexture

static func tiles()->Tiles:
	if DisplayServer.get_name()=="headless":return null
	var old=kept.get_ref() if kept else null
	if old:return old
	var bytes=(load("res://atmo_billow.res") as Image).get_data()
	var slices:Array[Image]=[]
	var n=SIDE
	var at=0
	while true:
		for i in n:
			slices.append(Image.create_from_data(n,n,false,Image.FORMAT_RGBA8,bytes.slice(at,at+n*n*4)))
			at+=n*n*4
		if n==1:break
		n=n/2
	var o=Tiles.new()
	o.heads=ImageTexture3D.new()
	if o.heads.create(Image.FORMAT_RGBA8,SIDE,SIDE,SIDE,true,slices)!=OK:
		push_error("Cloud volume upload failed")
		return null
	o.rolls=ImageTexture.create_from_image(Image.create_from_data(256,256,false,Image.FORMAT_RH,bytes.slice(at,at+256*256*2)))
	kept=weakref(o)
	return o

# frame: y is up, its origin lies on the level of the cloud.
# moon: towards it, in that frame. rocks: [[place in the world, radius],..], what stands in it.
static func spread(parent:Node,frame:Transform3D,moon:Vector3,quality:String,params:Dictionary={},rocks:Array=[])->ShaderMaterial:
	var m=_sheet(parent,frame,"CloudSea",preload("res://cloud_sea.gdshader"))
	put(m,"moon",moon.normalized())
	tier(m,quality)
	var list=[]
	for r in rocks:
		var q:Vector3=frame.affine_inverse()*r[0]
		list.append(Vector3(q.x,q.z,r[1]))
	put(m,"rock_count",mini(list.size(),ROCKS))
	while list.size()<ROCKS:list.append(Vector3(9999.,9999.,.1))
	put(m,"rocks",PackedVector3Array(list.slice(0,ROCKS)))
	for k in params:put(m,k,params[k])
	return m

# What a step of the march costs is what the settings page buys.
static func tier(m:ShaderMaterial,quality:String):
	put(m,"steps",{"High":150,"Medium":130}.get(quality,110))
	put(m,"pace",{"High":1.35,"Medium":1.6}.get(quality,1.9))
	put(m,"stride",{"High":1.3,"Medium":1.6}.get(quality,2.1))
	put(m,"far",{"High":120.,"Medium":100.}.get(quality,75.))
	put(m,"rich",quality!="Low")
	put(m,"fine",.6 if quality=="Low" else 1.)

# The sheet and the twin that keeps the edges of what stands before it.
static func put(m:ShaderMaterial,key:String,value):
	m.set_shader_parameter(key,value)
	if m.next_pass:m.next_pass.set_shader_parameter(key,value)

# Thin mist on a level: thick is how much of it, reach how far it lies.
static func mist(parent:Node,frame:Transform3D,quality:String,params:Dictionary)->ShaderMaterial:
	var m=_sheet(parent,frame,"ValleyMist",preload("res://cloud_mist.gdshader"))
	# Round heads need a closer look than a smooth breath.
	var heads=params.get("lump",0.)>0.
	m.set_meta("steps",[42,30,20] if heads else [26,18,11])
	haze_tier(m,quality)
	for k in params:put(m,k,params[k])
	return m

static func haze_tier(m:ShaderMaterial,quality:String):
	put(m,"steps",m.get_meta("steps")[{"High":0,"Medium":1}.get(quality,2)])

static func _sheet(parent:Node,frame:Transform3D,title:String,code:Shader)->ShaderMaterial:
	var quad=QuadMesh.new()
	quad.size=Vector2(2,2)
	var o=MeshInstance3D.new()
	o.name=title
	o.mesh=quad
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
	o.custom_aabb=AABB(-Vector3.ONE*400.,Vector3.ONE*800.)
	var m=ShaderMaterial.new()
	m.shader=code
	# Under every glow, spark and lantern.
	m.render_priority=-20
	# Its twin draws only where edges are, on the near side of them.
	var rim=ShaderMaterial.new()
	rim.shader=Shader.new()
	rim.shader.resource_name="cloud_rim"
	rim.shader.code=code.code.replace("depth_draw_never;","depth_draw_never,depth_test_inverted;").replace("#define RIM false","#define RIM true")
	rim.render_priority=-20
	m.next_pass=rim
	var art=tiles()
	if art:
		put(m,"heads",art.heads)
		put(m,"rolls",art.rolls)
		o.set_meta("tiles",art)
	o.material_override=m
	parent.add_child(o)
	o.global_transform=frame
	return m

static func lamp(m:ShaderMaterial,frame:Transform3D,at:Vector3,color:Color,reach:float,power:float=1.):
	var q=frame.affine_inverse()*at
	put(m,"lamp",Vector4(q.x,q.y,q.z,reach))
	put(m,"lamp_tone",Vector3(color.r,color.g,color.b)*power)
