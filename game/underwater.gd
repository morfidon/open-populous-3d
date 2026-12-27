extends RefCounted
# What stands in the sea goes on a little below its surface: the end of a
# boatyard's way with its posts, the bottom of a boat, the legs of somebody who
# wades. The sea is opaque and stays so. A second, sliced copy of the thing is
# drawn over it, only below the water line (underwater.gdshader).
const SHADER=preload("res://underwater.gdshader")
const LIMIT=12
var hulls:MultiMeshInstance3D
var known:={}
var paints=[]
var waders=[]

# The triangles that can get below the surface, nothing of the rest.
# Of a hull ("skin") only the outer side, not the floor inside; and the shallow
# ones come first, because the first layer is the one seen.
static func slice(mesh:Mesh,low:Callable,skin=false)->ArrayMesh:
	var a=mesh.surface_get_arrays(0)
	var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var n:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
	var tone=a[Mesh.ARRAY_COLOR]
	var index:PackedInt32Array=a[Mesh.ARRAY_INDEX]
	var wet=PackedByteArray()
	wet.resize(v.size())
	for i in v.size():wet[i]=int(low.call(v[i]))
	var out=[]
	out.resize(Mesh.ARRAY_MAX)
	var ov=PackedVector3Array()
	var on=PackedVector3Array()
	var ot=PackedVector2Array()
	var oc=PackedColorArray()
	var oi=PackedInt32Array()
	var put={}
	var order=range(0,index.size(),3)
	if skin:
		var box=mesh.get_aabb().size
		var along=Vector3.RIGHT if box.x>box.z else Vector3.BACK
		order=order.filter(func(i):
			if !(wet[index[i]] or wet[index[i+1]] or wet[index[i+2]]):return false
			var middle=(v[index[i]]+v[index[i+1]]+v[index[i+2]])/3.
			return (n[index[i]]+n[index[i+1]]+n[index[i+2]]).dot(middle-along*middle.dot(along))>.0)
		order.sort_custom(func(p,q):return v[index[p]].y+v[index[p+1]].y+v[index[p+2]].y>v[index[q]].y+v[index[q+1]].y+v[index[q+2]].y)
	for i in order:
		if !(wet[index[i]] or wet[index[i+1]] or wet[index[i+2]]):continue
		for k in 3:
			var j=index[i+k]
			if !put.has(j):
				put[j]=ov.size()
				ov.append(v[j])
				on.append(n[j])
				ot.append(uv[j])
				oc.append(Color(tone[j].r,tone[j].g,tone[j].b) if tone else Color.WHITE)
			oi.append(put[j])
	if oi.is_empty():return null
	out[Mesh.ARRAY_VERTEX]=ov
	out[Mesh.ARRAY_NORMAL]=on
	out[Mesh.ARRAY_TEX_UV]=ot
	out[Mesh.ARRAY_COLOR]=oc
	out[Mesh.ARRAY_INDEX]=oi
	var mesh1=ArrayMesh.new()
	mesh1.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,out)
	return mesh1

func paint(w,map,order=0)->ShaderMaterial:
	var m=ShaderMaterial.new()
	m.shader=SHADER
	m.render_priority=order
	m.set_shader_parameter("field",w.tex)
	m.set_shader_parameter("currents",w.sea_mat.get_shader_parameter("currents"))
	m.set_shader_parameter("map",map)
	paints.append(m)
	return m

static func sheet(mesh:Mesh,material:Material,count:int)->MultiMeshInstance3D:
	var o=MultiMeshInstance3D.new()
	o.name="Under water"
	o.multimesh=MultiMesh.new()
	o.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	o.multimesh.use_colors=true
	o.multimesh.mesh=mesh
	o.multimesh.instance_count=count
	o.material_override=material
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return o

# The foot of a boatyard's way. Hangs on the way itself, so it goes with it.
func way(w,pose:Transform3D,o:MeshInstance3D,map):
	if DisplayServer.get_name()=="headless" or !w.sea_mat:return
	var part=slice(o.mesh,func(v):return (pose*v).length()<w.R+.16)
	if !part:return
	if !known.has("way"):known.way=paint(w,map)
	var under=sheet(part,known.way,1)
	under.multimesh.set_instance_transform(0,Transform3D.IDENTITY)
	under.multimesh.set_instance_color(0,Color.WHITE)
	under.visibility_range_end=46.
	o.add_child(under)

# Every hull the sea mirrors this frame (atmosphere.gd has chosen them). SEAT is
# how high the middle of the skiff's model lies over the water line.
const SEAT=Vector3(.0,.5514,.0)
const TURNED=preload("res://boatyard.gd").TURNED
func fleet(g,poses:Array,shown:PackedFloat32Array,count:int):
	if !hulls:
		if count==0:return
		var o=g.asset("skiff")
		var m=o.find_children("*","MeshInstance3D",true,false)[0]
		# The model stands on its keel .098 under the water line of a boat.
		var part=slice(m.mesh,func(v):return v.y<-.42,true)
		hulls=sheet(part,paint(g.world,m.get_active_material(0).albedo_texture,1),LIMIT)
		# Its bottom turns away from the eye right under the water line, so both sides count.
		var both=Shader.new()
		both.code=SHADER.code.replace("cull_back","cull_disabled")
		hulls.material_override.shader=both
		for pair in [["raise",-.45],["edge",-.01],["draught",.135]]:hulls.material_override.set_shader_parameter(pair[0],pair[1])
		o.free()
		hulls.custom_aabb=AABB(-Vector3.ONE*(g.world.R+6.),Vector3.ONE*(g.world.R+6.)*2.)
		g.world.add_child(hulls)
	hulls.visible=count>0
	hulls.multimesh.visible_instance_count=count
	for i in count:
		hulls.multimesh.set_instance_transform(i,poses[i].translated_local(SEAT)*TURNED)
		hulls.multimesh.set_instance_color(i,Color(1.,1.,1.,shown[i]))

# Somebody with a rig of their own who wades or swims: the same mesh on the same
# bones, hung beside it, so it leaves with the body.
func wader(w,root:Node):
	if DisplayServer.get_name()=="headless" or !w.sea_mat or !is_instance_valid(root) or root.has_meta("wades"):return
	root.set_meta("wades",true)
	for m in root.find_children("*","MeshInstance3D",true,false):
		if !m.skin:continue
		var coat=m.material_override if m.material_override else m.get_active_material(0)
		var map=coat.get_shader_parameter("dye") if coat is ShaderMaterial else coat.albedo_texture if coat is BaseMaterial3D else null
		if !map:continue
		if !known.has(map):known[map]=paint(w,map)
		var o=MeshInstance3D.new()
		o.name="Under water"
		o.mesh=m.mesh
		o.skin=m.skin
		o.transform=m.transform
		o.material_override=known[map]
		o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Internal, so whoever counts the parts of a rig still counts the same.
		m.get_parent().add_child(o,false,Node.INTERNAL_MODE_BACK)
		o.skeleton=m.skeleton
		waders.append([m,o])

# A soldier of the drawn crowd (crowd.gd), in his own cloth.
func crew(w,shader:Shader,map)->ShaderMaterial:
	var m=paint(w,map)
	m.shader=shader
	return m

# The same swell, at the same moment, as the sea itself (water_motion.gd).
func tick(water,t):
	for m in paints:
		m.set_shader_parameter("climate",water.g.climate.state)
		water.upload(m,t)
	# A body that fades away does so on both sides of the surface.
	for i in range(waders.size()-1,-1,-1):
		var pair=waders[i]
		if !is_instance_valid(pair[0]) or !is_instance_valid(pair[1]):waders.remove_at(i)
		elif pair[1].transparency!=pair[0].transparency:pair[1].transparency=pair[0].transparency
