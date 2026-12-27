extends RefCounted

# Bare trodden soil under what stands in the ground: kneeling stones, the pen,
# the cages of mission 8. One small patch each on the live ground, one material.
const SHADER=preload("res://foot_soil.gdshader")

static func paint(climate):
	# In climate's own list, so night, snow and rain reach it like everything else.
	if !climate.materials.has("foot_soil"):
		var mat=ShaderMaterial.new()
		mat.shader=SHADER
		mat.render_priority=-1
		mat.set_shader_parameter("field",climate.w.tex)
		mat.set_shader_parameter("currents",climate.w.sea_mat.get_shader_parameter("currents"))
		mat.set_shader_parameter("climate",climate.state)
		climate.materials.foot_soil=mat
	return climate.materials.foot_soil

# A net as fine as the ground itself, a quarter of a metre, with its diagonals.
static var nets={}
static func _net(radius:float)->ArrayMesh:
	var n=ceili((radius+.23)*2.)*2+2
	if nets.has(n):return nets[n]
	var verts=PackedVector3Array()
	var ind=PackedInt32Array()
	var wide=n*2+1
	for y in range(-n,n+1):
		for x in range(-n,n+1):
			var a=verts.size()
			verts.append(Vector3(x*.25,.0,y*.25))
			if x<n and y<n:ind.append_array(PackedInt32Array([a,a+1,a+wide,a+1,a+wide+1,a+wide]))
	var pack=[]
	pack.resize(Mesh.ARRAY_MAX)
	pack[Mesh.ARRAY_VERTEX]=verts
	pack[Mesh.ARRAY_INDEX]=ind
	var mesh=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,pack)
	nets[n]=mesh
	return mesh

# bare: metres from the middle that feet keep open. edge: how far it frays.
# wall: where the wood or stone goes into the ground.
static func lay(g,parent,p,bare,edge,wall,strength=1.):
	var node=g.marks.create(parent,bare+edge*1.7,1)
	node.mesh=_net(bare+edge*1.7)
	node.name="FootSoil"
	node.material_override=paint(g.climate)
	node.transform=(parent.global_transform.affine_inverse() if parent.is_inside_tree() else Transform3D.IDENTITY)*Transform3D(Basis.IDENTITY,g.world.spot(p))
	node.set_instance_shader_parameter("ground",Vector4(bare,edge,strength,wall))
	node.visible=true
	return node

# Soil and moss creep up the foot of a model painted by climate.draw_asset.
static func root(climate,mat,metres):
	mat.set_shader_parameter("rooted",metres)
	mat.set_shader_parameter("ground_field",climate.w.tex)
	mat.set_shader_parameter("climate",climate.state)
