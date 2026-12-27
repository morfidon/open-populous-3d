extends RefCounted

# Static, single-surface scenes in models/ use metres with y=0 at the
# shoreline. The buried stone foot is intentional on the sloping banks.
func place(weather,kind,p,scale0,bearing):
	# The marker at the crossing is a leaning stone with a gold spiral. The rules
	# and old saves still call it tidestone.
	var root=weather.g.asset("needle" if kind=="tidestone" else kind)
	root.name="TideStone" if kind=="tidestone" else "FerryMooring"
	# Sight and damage handoff expect the mesh directly below the post.
	assert(root.get_child_count()==1 and root.get_child(0) is MeshInstance3D,kind+" must have one mesh child")
	var shape=root.get_child(0)
	assert(shape.mesh and shape.mesh.get_surface_count()==1,kind+" must have one surface")
	var key="ferry_"+kind
	if !weather.materials.has(key):
		var source=shape.get_active_material(0)
		assert(source is BaseMaterial3D and source.albedo_texture,kind+" needs a painted albedo")
		var paint=ShaderMaterial.new()
		paint.shader=load("res://landscape.gdshader")
		paint.set_shader_parameter("map",source.albedo_texture)
		# Keep the atlas detail intact. Climate still supplies rain, snow and rim light.
		paint.set_shader_parameter("detail",0)
		if kind=="tidestone":preload("res://foot_soil.gd").root(weather,paint,.22)
		weather.materials[key]=paint
	shape.material_override=weather.materials[key]
	shape.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	# Keep the legacy root scale for sinking and break-up. Cancel it only
	# on the artwork so its ground line and footprint stay in world metres.
	shape.scale=Vector3.ONE/scale0
	var w=weather.w
	# The spiral is on its front. Show it to the opening view, one stone a little
	# to each side, without rotating the registered post or its damage and save
	# anchors. Its loose foot stones go into the bank.
	if kind=="tidestone":
		var west=w.BRIDGES.size()>1 and p.distance_squared_to(w.BRIDGES[0])<p.distance_squared_to(w.BRIDGES[1])
		shape.rotate_y((.3 if west else -.25)-bearing)
		shape.position.y-=.10/scale0
	var facing=w.frame(p).rotated(w.up(p),bearing)
	root.transform=Transform3D(facing.scaled(Vector3.ONE*scale0),w.spot(p))
	weather.add_child(root)
	return root
