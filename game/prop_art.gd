extends RefCounted

# Dressing for the models of the campaign's props: cloth that was draped
# beforehand, one lantern for every lamp, snow on wood and stone, and trees
# that step back from what has to be seen. Pictures only.

# A model with cloth, rope and wood in it. Every painted surface gets the
# cloth shader; only what is cloth lets light through. Returns its materials.
static func cloth(root,values={}):
	var shades=[]
	for part in root.find_children("*","MeshInstance3D",true,false):
		for i in part.mesh.get_surface_count():
			var raw=part.mesh.surface_get_material(i)
			var paint=ShaderMaterial.new()
			paint.shader=preload("res://story_cloth.gdshader")
			paint.set_shader_parameter("map",raw.albedo_texture)
			paint.set_shader_parameter("thin",0. if raw.resource_name in ["rope","bark","iron"] else 1.)
			for key in values:paint.set_shader_parameter(key,values[key])
			part.set_surface_override_material(i,paint)
			shades.append(paint)
		# The wind takes it a little way out of its own box.
		part.custom_aabb=part.mesh.get_aabb().grow(.3)
	return shades

# Wood and stone under the sky: the same paint, and snow on it in the winter.
static func weather(g,art,id,foot=.16):
	var part=art.get_child(0)
	var key="snow_"+id
	if !g.climate.materials.has(key):
		var paint=ShaderMaterial.new()
		paint.shader=preload("res://story_snow.gdshader")
		paint.set_shader_parameter("map",part.get_active_material(0).albedo_texture)
		paint.set_shader_parameter("foot",foot)
		paint.set_shader_parameter("climate",g.climate.state)
		g.climate.materials[key]=paint
	part.material_override=g.climate.materials[key]
	return art

# The lantern, `size` high, hanging by its ring from `hang` or standing on it.
# light(o,k) below says how brightly it burns; 0 is a cold lamp.
static var glass:ShaderMaterial
static func lantern(g,parent,at,size,stands=false):
	var o=g.asset("hand_lantern")
	var part=o.get_child(0)
	if !glass:
		glass=ShaderMaterial.new()
		glass.shader=preload("res://story_lamp.gdshader")
		glass.set_shader_parameter("map",part.get_active_material(0).albedo_texture)
	part.material_override=glass
	part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var box=part.transform*part.get_aabb()
	var k=size/box.size.y
	o.scale=Vector3.ONE*k
	o.position=at-Vector3.UP*k*(box.position.y if stands else box.end.y)
	parent.add_child(o)
	return o

static func light(o,k):
	o.get_child(0).set_instance_shader_parameter("lit",k)

# Trees that stand on p, or between it and the usual camera south of it, are
# not drawn. They stay where they are for everybody else. low: shrubs as well.
static func open_view(w,p,r,south=0.,low=false):
	for tree in w.props:
		if tree.small and !low or tree.get("site_hush",false):continue
		var off=tree.p-p
		off.y-=clampf(off.y,0.,south)
		if off.length()>r+.25*tree.size:continue
		tree.site_hush=true
		w.position_prop(tree)
