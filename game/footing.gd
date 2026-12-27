extends RefCounted
# Contact shade under every person. One mesh and one material for all, so the
# renderer batches the whole army and no script runs per person per frame.
const SHADE=preload("res://footing.gdshader")
static var sheet:ArrayMesh
static var paint:ShaderMaterial

static func prepare(w)->ArrayMesh:
	if !sheet:
		var points=PackedVector3Array()
		var links=PackedInt32Array()
		for y in 5:
			for x in 5:
				points.append(Vector3(x*.5-1.,.0,y*.5-1.))
				if x<4 and y<4:
					var i=y*5+x
					links.append_array(PackedInt32Array([i,i+1,i+5,i+1,i+6,i+5]))
		var data=[]
		data.resize(Mesh.ARRAY_MAX)
		data[Mesh.ARRAY_VERTEX]=points
		data[Mesh.ARRAY_INDEX]=links
		sheet=ArrayMesh.new()
		sheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
		paint=ShaderMaterial.new()
		paint.shader=SHADE
		paint.render_priority=-2
	paint.set_shader_parameter("field",w.tex)
	return sheet

static func under(parent,w,radius):
	var o=MeshInstance3D.new()
	o.mesh=prepare(w)
	o.material_override=paint
	o.scale=Vector3.ONE*radius
	o.extra_cull_margin=1.6
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.set_meta("contact_shade",true)
	parent.add_child(o)
	return o

# The body rolls away or fades: the shade leaves first, without a pop.
static func release(node):
	if !is_instance_valid(node) or node.is_queued_for_deletion():return
	for o in node.get_children():
		if !o.has_meta("contact_shade"):continue
		o.create_tween().tween_property(o,"scale",Vector3.ONE*.004,.55).set_trans(Tween.TRANS_QUAD)
		return
