extends RefCounted
# The planet's surface is one very fine sphere (about a million triangles). Cut
# into tiles, only those in the picture and in each shadow cascade are drawn.
# Same vertices, same shader, so the picture does not change.
const ACROSS=16
const DOWN=8
const STRIP=14

static func cut(ground:MeshInstance3D,mesh:SphereMesh):
	var data=mesh.get_mesh_arrays()
	var wide:int=mesh.radial_segments+1
	var tall:int=mesh.rings+2
	var vs:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var ns:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
	var uv:PackedVector2Array=data[Mesh.ARRAY_TEX_UV]
	if vs.size()!=wide*tall:return false
	var cache={}
	for b in DOWN:
		var y0:int=(tall-1)*b/DOWN
		var y1:int=(tall-1)*(b+1)/DOWN
		for a in ACROSS:
			var x0:int=(wide-1)*a/ACROSS
			var x1:int=(wide-1)*(a+1)/ACROSS
			var out=[]
			out.resize(Mesh.ARRAY_MAX)
			var v=PackedVector3Array()
			var n=PackedVector3Array()
			var t=PackedVector2Array()
			for y in range(y0,y1+1):
				v.append_array(vs.slice(y*wide+x0,y*wide+x1+1))
				n.append_array(ns.slice(y*wide+x0,y*wide+x1+1))
				t.append_array(uv.slice(y*wide+x0,y*wide+x1+1))
			out[Mesh.ARRAY_VERTEX]=v
			out[Mesh.ARRAY_NORMAL]=n
			out[Mesh.ARRAY_TEX_UV]=t
			var key=Vector2i(x1-x0,y1-y0)
			if !cache.has(key):cache[key]=_order(key)
			out[Mesh.ARRAY_INDEX]=cache[key]
			var tile=ArrayMesh.new()
			tile.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,out)
			var node=MeshInstance3D.new()
			node.mesh=tile
			node.material_override=ground.material_override
			node.extra_cull_margin=ground.extra_cull_margin
			node.cast_shadow=ground.cast_shadow
			node.layers=ground.layers
			ground.add_child(node)
	ground.set_meta("whole",mesh)
	return true

# Narrow strips, so neighbours find their shared corners still in the cache.
static func _order(size:Vector2i)->PackedInt32Array:
	var out=PackedInt32Array()
	var row=size.x+1
	for left in range(0,size.x,STRIP):
		for y in size.y:
			for x in range(left,mini(left+STRIP,size.x)):
				var i=y*row+x
				out.append_array(PackedInt32Array([i,i+1,i+row,i+1,i+row+1,i+row]))
	return out
