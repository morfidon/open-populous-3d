extends RefCounted
# Inner sheer traced at the deck level of the supplied skiff. The board edge
# beds inside the solid section of each strake. Dimensions here are GLB-local.
const HALF=[9,23,45,68,83,96,107,117,126,133,138,142,146,148,150,151,151,150,149,146,143,139,134,129,123,116,108,97,85,72,56,36,11]
const X0=-.788
const DX=.05
const TOP=-.48
var planking
func install(hull):
	if planking==null:planking=build()
	var instance=MeshInstance3D.new()
	instance.name="Fitted cedar floor"
	instance.mesh=planking
	hull.add_child(instance)
	return instance

func build():
	var panels=SurfaceTool.new()
	panels.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://cedar.gdshader")
	panels.set_material(mat)
	for i in HALF.size()-1:
		var left=X0+i*DX
		var right=left+DX
		var a=Vector3(left,TOP,-HALF[i]*.001)
		var b=Vector3(left,TOP,HALF[i]*.001)
		var c=Vector3(right,TOP,HALF[i+1]*.001)
		var d=Vector3(right,TOP,-HALF[i+1]*.001)
		var e=a+Vector3(.0,-.018,.006)
		var f=b+Vector3(.0,-.018,-.006)
		var g=c+Vector3(.0,-.018,-.006)
		var h=d+Vector3(.0,-.018,.006)
		quad(panels,a,b,c,d)
		quad(panels,h,g,f,e)
		quad(panels,a,d,h,e)
		quad(panels,c,b,f,g)
		if i==0:quad(panels,b,a,e,f)
		if i==HALF.size()-2:quad(panels,d,c,g,h)
	panels.index()
	return panels.commit()
func quad(s,a,b,c,d):
	s.set_normal((b-a).cross(c-a).normalized())
	for v in [a,c,b,a,d,c]:
		s.set_uv(Vector2(v.x,v.z))
		s.add_vertex(v)
