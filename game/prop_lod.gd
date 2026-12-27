extends RefCounted
# Leaf meshes import without lower levels of detail: the engine's simplifier
# will not join separate leaves. Here every leaf (one connected piece) snaps its
# corners to a grid and loses the triangles that fold flat. Only the index list
# changes, so colour, wind and normals stay as they are. The engine picks the
# level when the grid is about a pixel wide, in the picture and in the shadows.
const CELLS=[.03,.055,.1,.18]

static func lighten(mesh:Mesh,scale:float)->Mesh:
	if !preload("res://looks.gd").on("leaf_detail") or !(mesh is ArrayMesh) or mesh.get_surface_count()!=1:return mesh
	var info=RenderingServer.mesh_get_surface(mesh.get_rid(),0)
	var data=mesh.surface_get_arrays(0)
	var ix:PackedInt32Array=data[Mesh.ARRAY_INDEX]
	var vs:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	if ix.is_empty() or info.get("lods",[]).size()>2:return mesh
	var root=PackedInt32Array(range(vs.size()))
	for i in range(0,ix.size(),3):
		var a=_top(root,ix[i])
		for k in [1,2]:
			var b=_top(root,ix[i+k])
			if a!=b:root[b]=a
	for i in root.size():root[i]=_top(root,i)
	var levels={}
	var last=ix.size()
	var span=mesh.get_aabb().size
	for cell in CELLS:
		var size:float=cell*maxf(span.x,maxf(span.y,span.z))*.5
		var known={}
		var to=PackedInt32Array()
		to.resize(vs.size())
		for i in vs.size():
			var key=[root[i],Vector3i((vs[i]/size).round())]
			var middle:Vector3=Vector3(key[1])*size
			if !known.has(key) or vs[i].distance_squared_to(middle)<vs[known[key]].distance_squared_to(middle):known[key]=i
		for i in vs.size():to[i]=known[[root[i],Vector3i((vs[i]/size).round())]]
		var out=PackedInt32Array()
		var seen={}
		for i in range(0,ix.size(),3):
			var a=to[ix[i]]
			var b=to[ix[i+1]]
			var c=to[ix[i+2]]
			if a==b or b==c or a==c:continue
			var mark=[a,b,c]
			mark.sort()
			if seen.has(mark):continue
			seen[mark]=true
			out.append_array(PackedInt32Array([a,b,c]))
		if out.size()<last*.8 and out.size()>90:
			levels[size*scale]=out
			last=out.size()
	if levels.is_empty():return mesh
	var made=ArrayMesh.new()
	made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],levels,info.format&~((1<<Mesh.ARRAY_MAX)-1))
	made.surface_set_material(0,mesh.surface_get_material(0))
	made.custom_aabb=mesh.custom_aabb
	made.resource_name=mesh.resource_name
	if OS.get_cmdline_user_args().has("mode=crowd_trial"):print("LEAF ",ix.size()/3," -> ",levels.keys()," ",levels.values().map(func(x):return x.size()/3))
	return made

static func _top(root:PackedInt32Array,i:int)->int:
	while root[i]!=i:i=root[i]
	return i
