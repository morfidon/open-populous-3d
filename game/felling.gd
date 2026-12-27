extends RefCounted

# A closed split of the original painted surface rides the physics slots
# reserved by Debris. The authored UV islands stay intact. All sections
# of a structure share one mesh, texture, pass and set of rigid transforms.
# No node, draw timing or camera value enters simulation state.
const COURSES=preload("res://courses.tres")
const PAINT=preload("res://collapse_skin.gdshader")
const CONTACTS=preload("res://frame_support.tres")
const TIMBER=preload("res://frame_skin.gdshader")
const MAX_VIEWS=16
const ROWS=64
const KITS={"lantern":3,"house":-1,"longhouse":1,"stockade":0,"beacon":0,"shrine":0,"spire":0,"sanctum":2,"oracle":0,"mooring":0,"tidestone":0,"boatyard":0}
const LAYERS={"base":"plate","buried":"plate","column":"log","wall":"panel","thatch":"shingle","ridge":"shingle","deck":"deck","stone":"arch","gable":"rib","relic":"arch"}
static var library={}
var scaffold={}
var requests=[]
var active=[]
var empty=[]
var count={"built":0,"returned":0,"crowded":0,"beats":0,"peak":0,"current":0}

# Packed vector and index arrays only. The deterministic offline cutter
# checks directed edges, winding, area and volume after packing each set.
static func recipe(key:String):
	if library.has(key):return library[key]
	if !COURSES.has_meta(key):return null
	var page:Dictionary=COURSES.get_meta(key)
	var payload=Marshalls.base64_to_raw(page.surface)
	var data=payload.decompress(page.count,FileAccess.COMPRESSION_DEFLATE)
	if data.size()!=page.count:return null
	var buffers=bytes_to_var(data)
	if !(buffers is Array) or buffers.size()!=5:return null
	var slots=[]
	slots.resize(Mesh.ARRAY_MAX)
	slots[Mesh.ARRAY_VERTEX]=buffers[0]
	slots[Mesh.ARRAY_NORMAL]=buffers[1]
	slots[Mesh.ARRAY_TEX_UV]=buffers[2]
	slots[Mesh.ARRAY_TEX_UV2]=buffers[3]
	slots[Mesh.ARRAY_INDEX]=buffers[4]
	var model=ArrayMesh.new()
	model.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,slots)
	if model.get_surface_count()!=1:return null
	var packet={"mesh":model,"parts":page.parts,"triangles":buffers[4].size()/3}
	library[key]=packet
	return packet

func prime(renderer):
	# A cold decode on the first failure can exceed a whole frame.
	# Each variant is built once under the loading curtain, using
	# one shared library across matches. Never warm a headless match.
	if DisplayServer.get_name()=="headless":return
	if library.size()<14:
		for key in KITS:
			recipe(key+"0")
			if key in ["house","lantern","longhouse"]:recipe(key+"1")
	var stage=take(renderer)
	if library.has("lantern0"):stage.node.mesh=library.lantern0.mesh
	empty.append(stage)

# Existing loading pass owns this one-frame stack. Use the same meshes,
# shaders and vertex formats as live destruction. No new texture load.
func swatch(game,stack):
	var rows=PackedVector4Array()
	for i in 16:
		rows.append(Vector4(1.,.0,.0,.0))
		rows.append(Vector4(.0,1.,.0,.0))
		rows.append(Vector4(.0,.0,1.,.0))
		rows.append(Vector4.ZERO)
	if game.prototypes.has("lantern") and library.has("lantern0"):
		var tower=game.asset("lantern")
		var parts=tower.find_children("*","MeshInstance3D")
		if !parts.is_empty():
			var fields=garment(parts[0],"lantern",0)
			if fields:
				var skin=ShaderMaterial.new()
				skin.shader=PAINT
				for key in fields:skin.set_shader_parameter(key,fields[key])
				skin.set_shader_parameter("motion",rows)
				var shell=MeshInstance3D.new()
				shell.mesh=library.lantern0.mesh
				shell.material_override=skin
				shell.transform=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.037),Vector3(.32,.08,-1.7))
				stack.add_child(shell)
		tower.free()
	var craft=game.craft
	if !craft.meshes.has("lodge00"):
		var sample=Node3D.new()
		var old_seed=craft.rng.seed
		var old_state=craft.rng.state
		craft.frame(sample,"lodge",1.,0)
		craft.rng.seed=old_seed
		craft.rng.state=old_state
		sample.free()
	var finish=ShaderMaterial.new()
	finish.shader=TIMBER
	finish.set_shader_parameter("motion",rows)
	finish.set_shader_parameter("middle",1008)
	finish.set_shader_parameter("course_end",2016)
	var timber=MeshInstance3D.new()
	timber.mesh=craft.meshes.lodge00
	timber.material_override=finish
	timber.transform=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.03),Vector3(.27,.08,-1.7))
	stack.add_child(timber)

func take(renderer):
	if !empty.is_empty():return empty.pop_back()
	var node=MeshInstance3D.new()
	var coat=ShaderMaterial.new()
	coat.shader=PAINT
	node.material_override=coat
	node.custom_aabb=AABB(Vector3(-12.,-12.,-12.),Vector3.ONE*24.)
	node.visible=false
	renderer.add_child(node)
	var matrix=PackedVector4Array()
	matrix.resize(ROWS)
	return {"node":node,"paint":coat,"rows":matrix,"group":[],"ties":[],"stamp":null}

func queue(profile,main,trim,kick,side):
	if main.is_empty():return
	# The shell can be retired either before or after destruction in
	# the same tick. Bind only when both sides have registered.
	requests.append({"stamp":profile,"main":main,"trim":trim,"kick":kick,"side":side})

func source_for(root,piece):
	if !is_instance_valid(piece) or !piece.mesh:return ""
	var path=root.scene_file_path.get_file().get_basename().to_lower()
	if KITS.has(path):return path
	path=piece.mesh.resource_path.get_slice("::",0).get_file().get_basename().to_lower()
	return path if KITS.has(path) else ""

func garment(piece,asset,side):
	# Read the material AFTER sight.release_structure restores its original.
	var material=piece.get_active_material(0)
	var albedo
	var detail=KITS[asset]
	var red=side==1
	var hull=false
	var yard=0
	var stripe=Vector3.ZERO
	var taper=Vector2.ZERO
	if material is ShaderMaterial and material.shader:
		var file=material.shader.resource_path.get_file()
		if file=="team.gdshader":
			detail=-1
			albedo=material.get_shader_parameter("dye")
		elif file=="landscape.gdshader":
			detail=int(material.get_shader_parameter("detail"))
			albedo=material.get_shader_parameter("map")
			hull=material.get_shader_parameter("hull")==true
			if material.get_shader_parameter("yard"):yard=material.get_shader_parameter("yard")
			if detail==3:
				var stand=piece.get_instance_shader_parameter("sentry_frame")
				if stand is Vector2:taper=stand
		if file in ["team.gdshader","landscape.gdshader"]:
			red=material.get_shader_parameter("red")==true
			var dye=material.get_shader_parameter("banner")
			if dye is Vector3:stripe=dye
	if !albedo:
		var original=piece.mesh.surface_get_material(0)
		if original is BaseMaterial3D:albedo=original.albedo_texture
	if !albedo:return null
	return {"map":albedo,"detail":detail,"red":red,"hull":hull,"yard":yard,"banner":stripe,"sentry_frame":taper}

# Construction already owns complete painted, capped timber meshes.
# Keep the actual resources, vertex colours, grain seeds and knots. The
# two banks share one draw per visible stage and two existing body slots.
# The verified contact table avoids reading back a GPU mesh during
# an impact. Measure the live supports once if the mesh changes.
func measure_timber(points:PackedVector3Array,first:int,last:int,role:String):
	var volume=.0
	var weighted=Vector3.ZERO
	var low=points[first]
	var high=low
	for i in range(first,last,3):
		var a=points[i]
		var b=points[i+1]
		var c=points[i+2]
		var weight=a.dot(b.cross(c))
		volume+=weight
		weighted+=(a+b+c)*weight
		low=low.min(a).min(b).min(c)
		high=high.max(a).max(b).max(c)
	if absf(volume)<.00001:return null
	var pivot=weighted/(4.*volume)
	var extent=high-low
	if extent.x<.001 or extent.y<.001 or extent.z<.001:return null
	# Each side of a post is four triangles. AA and BA supply its
	# two extremes, the next side supplies AB and BB. Caps close them.
	var edges=PackedVector3Array()
	for i in range(first,last,12):
		edges.append(points[i])
		edges.append(points[i+1])
	var hull=PackedVector3Array()
	for k in 13:
		var axis=Vector3(k%3-1,(k/3)%3-1,k/9-1)
		var lower=INF
		var upper=-INF
		var bottom=0
		var top=0
		for i in edges.size():
			var d=edges[i].dot(axis)
			if d<lower:
				bottom=i
				lower=d
			if d>upper:
				top=i
				upper=d
		for index in [bottom,top]:
			var local=(edges[index]-pivot)/extent
			if !hull.has(local):hull.append(local)
	if hull.size()<4:return null
	return {"pivot":pivot,"volume":absf(volume)/6.,"extent":extent,"role":role,"hull":hull}

func timber_plan(g,member,measure=false):
	var mesh=member.mesh
	if !mesh:return null
	if !measure and scaffold.has(mesh):return scaffold[mesh]
	# Survey cords and completed wall meshes must never turn into beams.
	var phase=-1
	var id=""
	for kind in ["lodge","hall","lookout"]:
		for index in 4:
			for side in 2:
				var key=kind+str(index)+str(side)
				if mesh==g.craft.meshes.get(key):
					phase=index
					id=key
					break
			if phase>=0:break
		if phase>=0:break
	if phase<0 or !(mesh is ArrayMesh) or mesh.get_surface_count()!=1:return null
	var length=mesh.surface_get_array_len(0)
	if length!=[2016,1008,1536,1296][phase] or mesh.surface_get_array_index_len(0)>0:return null
	# Only the second rafter bank has the longitudinal ridge beam.
	var middle=(length-(96 if phase==3 else 0))/2
	if !measure and CONTACTS.has_meta(id):
		var source=CONTACTS.get_meta(id)
		var bounds=mesh.get_aabb()
		if bounds.position.is_equal_approx(source.bounds.position) and bounds.size.is_equal_approx(source.bounds.size):
			var packed={"mesh":mesh,"phase":phase,"key":id,"middle":middle,"parts":source.parts,"triangles":length/3,"compiled":true}
			scaffold[mesh]=packed
			return packed
	var data=mesh.surface_get_arrays(0)
	var points:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
	var ties:PackedVector2Array=data[Mesh.ARRAY_TEX_UV2]
	if points.size()!=length or ties.size()!=length:return null
	if ties[middle-1].x==ties[middle].x:return null
	var role=["buried","column","column","gable"][phase]
	# The ladder steps and coloured wraps slide off the third and
	# fourth draw's base transform. They ride the uprights they bind.
	var tail=[0,0,480,120][phase]
	var left=measure_timber(points,0,middle-tail,role)
	var right=measure_timber(points,middle,length-tail,role)
	if !left or !right:return null
	var plan={"mesh":mesh,"phase":phase,"key":id,"middle":middle,"parts":[left,right],"triangles":length/3}
	if !measure:scaffold[mesh]=plan
	return plan

# The carpenters install ladder steps and bindings with the upper
# rails. In a collapse they belong on the post below, even when the
# next course was only half seated. Use the same donor body and ease
# just that little remaining construction offset into its socket.
func fasten_knots(row,layer,posts,feet,roof):
	var count0=0
	var bottom=0
	var coupled=row.layer==2 and row.pattern.get("coupled",false) and roof!=null
	if row.layer>=2 and posts and (feet or row.layer==3):
		count0=480 if row.layer==2 else 120
		if row.layer==2:
			# One lower rung on the tall lookout. Four on the lodge
			# and the hall. Sills are driven to the same depth in each.
			bottom=96 if row.key.begins_with("lookout") else 384
		var placed=layer.pose.orthonormalized()
		var carriers=[posts,feet] if bottom else [posts]
		if coupled:carriers.append(roof)
		for carrier in carriers:
			for i in 2:
				var body=carrier.group[i]
				var relative=body.origin_pose.inverse()*placed
				var aligned=Transform3D(Basis.IDENTITY,-carrier.pattern.parts[i].pivot*carrier.stretch)
				row.ties.append({"body":body,"start":relative,"home":aligned})
	row.paint.set_shader_parameter("joined_rail",coupled)
	row.paint.set_shader_parameter("tail_count",count0)
	row.paint.set_shader_parameter("foot_count",bottom)
	row.paint.set_shader_parameter("course_end",row.pattern.triangles*3)

# A finished rafter set is seated on its matching side beam. Transfer
# that whole beam (96 vertices), with measured supporting hulls for both
# the residual cross-brace and the heavier roof. Leave partial sets alone.
func join_rails(layers):
	if layers.size()!=4 or layers[2].strength<.999 or layers[3].strength<.999:return
	var paired=[]
	for i in [2,3]:
		var plan=layers[i].plan
		var id=plan.key.left(-2)+"p"+plan.key.right(2)
		if !CONTACTS.has_meta(id) or !plan.get("compiled",false):return
		var bundle=plan.duplicate()
		bundle.parts=CONTACTS.get_meta(id).parts
		bundle.coupled=true
		paired.append(bundle)
	layers[2].plan=paired[0]
	layers[3].plan=paired[1]
	# Render the carriers before their attachments.
	var rail=layers[2]
	layers[2]=layers[3]
	layers[3]=rail

func bind_frame(renderer,shell,request):
	var m=request.stamp
	var layers=[]
	var frame_found=false
	var relative=renderer.global_transform.affine_inverse()
	for member in shell.parts:
		if !is_instance_valid(member):continue
		if !member.visible:
			var paint=member.get_active_material(0) if member.mesh else null
			if paint and paint==renderer.g.craft.scaffold_paint:frame_found=true
			continue
		var plan=timber_plan(renderer.g,member)
		if !plan:continue
		frame_found=true
		var current=relative*member.global_transform
		if current.basis.determinant()<.000001:continue
		# Separate construction's own partial reveal from visibility
		# inherited through a close camera. Never reveal unbuilt rafters.
		var strength=clampf((1.-member.transparency)/(1.-m.cover),.0,1.) if m.cover<.99999 else 1.
		if strength<.001:continue
		layers.append({"part":member,"plan":plan,"pose":current,"strength":strength})
	if !frame_found:return false
	if layers.is_empty():
		# At the surveyed-stakes stage no structural timber exists yet.
		# Preserve its own slumping survey lines, plus onset dust.
		for spare in request.main+request.trim:
			spare.life=.0
			spare.warmth=.0
		return true
	if active.size()+layers.size()>MAX_VIEWS or request.main.size()<2*layers.size():
		count.crowded+=1
		trim_to_splinters(request,0)
		return true
	layers.sort_custom(func(a,b):return a.plan.phase<b.plan.phase)
	join_rails(layers)
	var start=0
	var roof=null
	var feet=null
	var posts=null
	var crest=.0
	for layer in layers:
		var plan=layer.plan
		var row=take(renderer)
		row.layer=plan.phase
		row.strength=layer.strength
		row.node.mesh=plan.mesh
		row.node.position=m.origin
		row.stamp=m
		row.stretch=layer.pose.basis.get_scale().abs()
		row.pattern=plan
		row.key=plan.key
		if row.paint.shader!=TIMBER:row.paint.shader=TIMBER
		row.paint.set_shader_parameter("stretch",row.stretch)
		row.paint.set_shader_parameter("middle",plan.middle)
		var pair={"stamp":m,"main":request.main.slice(start,start+2),"kick":request.kick}
		fasten(row,pair,layer.pose,Vector2.ZERO)
		if row.layer==0:feet=row
		elif row.layer==1:posts=row
		elif row.layer==3:roof=row
		fasten_knots(row,layer,posts,feet,roof)
		crest=maxf(crest,float(row.layer)+layer.strength)
		layer.part.hide()
		activate(row)
		start+=2
	m.parts=start
	m.frame_level=crest
	trim_to_splinters(request,start)
	return true

func activate(row):
	active.append(row)
	count.built+=1
	count.current+=row.pattern.triangles
	count.peak=maxi(count.peak,count.current)

func bind(renderer):
	if requests.is_empty():return
	for request in requests:
		var m=request.stamp
		if !m.get("attached",false):continue
		var captured=false
		for shell in renderer.get_parent().shells:
			if !is_same(m,shell.impact) or !shell.reclaim or !is_instance_valid(shell.node):continue
			if m.kind=="frame":
				if bind_frame(renderer,shell,request):
					captured=true
					break
				continue
			var attached=false
			for member in shell.parts:
				var source=source_for(shell.node,member)
				if source.is_empty() or !member.visible:continue
				# Only take the actual model, not an attached torch or decal.
				if member.get_parent()!=shell.node and !member.mesh.resource_path.contains(source+".glb"):continue
				var garment0=garment(member,source,request.side)
				if !garment0:continue
				var variation=posmod(m.seed,2) if source in ["lantern","house","longhouse"] else 0
				var key=source+str(variation)
				var pattern=recipe(key)
				if !pattern:
					push_error("Missing sealed surface for "+source)
					continue
				# A crowd can consume every slot. Let the original shell
				# complete its slump and shed just the small material then.
				if active.size()>=MAX_VIEWS or request.main.size()<pattern.parts.size():
					count.crowded+=1
					trim_to_splinters(request,0)
					attached=true
					break
				var at=renderer.global_transform.affine_inverse()*member.global_transform
				if at.basis.determinant()<.000001:continue
				var row=take(renderer)
				row.layer=-1
				row.strength=1.
				if row.paint.shader!=PAINT:row.paint.shader=PAINT
				row.node.mesh=pattern.mesh
				row.node.position=m.origin
				row.stamp=m
				row.stretch=at.basis.get_scale().abs()
				row.pattern=pattern
				row.key=key
				for field in garment0:row.paint.set_shader_parameter(field,garment0[field])
				row.paint.set_shader_parameter("stretch",row.stretch)
				m.cover=maxf(m.cover,member.transparency)
				fasten(row,request,at,garment0.sentry_frame)
				trim_to_splinters(request,pattern.parts.size())
				member.hide()
				activate(row)
				attached=true
				break
			if attached:break
		if m.kind=="frame" and !captured:trim_to_splinters(request,0)
	requests.clear()

func trim_to_splinters(request,first):
	# The older kit supplies only light splinters, plaster chips and
	# loose battens. Do not duplicate a second wall or a thatched roof.
	var m=request.stamp
	for b in request.main.slice(first)+request.trim:
		var longest=b.size.length()
		var limit0=(.093+.147*b.anchor) if b.detail else (.122+.189*b.anchor)
		if b.shape in ["rib","log"]:limit0*=1.33
		if m.tall:limit0*=1.16
		if m.kind=="frame":
			limit0*=.51
			var height=.134+.287*m.get("frame_level",.0)
			var excess=(b.centre-m.origin).dot(m.up)-height
			if excess>.0:
				b.centre-=m.up*excess
				b.origin_pose.origin=b.centre
				b.old=b.centre
			b.v*=.464+.087*m.get("frame_level",.0)
		var amount=minf(1.,limit0*clampf(m.scale0,.16,1.15)/maxf(.001,longest))
		if amount<.999:
			b.size*=amount
			b.span*=amount
			b.inverse/=amount*amount
		b.reveal=maxf(.04,b.reveal)

func narrow_foot(spec,scale0:Vector3,taper:Vector2):
	if taper.y<=.0 or spec.role!="base":return spec.hull
	# Match landscape's foot clearance at a manned lookout. The gallery
	# itself stays full size. The inverse scale in the shader remains exact.
	var points=spec.hull.duplicate()
	for i in points.size():
		var p=spec.pivot+points[i]*spec.extent
		var level=taper.x+taper.y*p.y
		var radius=Vector2(p.x*scale0.x,p.z*scale0.z).length()
		var excess=maxf(.0,radius-(.518-.151*level)+.026)
		var pin=1.-(1.-smoothstep(.49,.72,level))*excess*excess/maxf(.00001,radius*(excess+.026))
		points[i]=(p*Vector3(pin,1.,pin)-spec.pivot)/spec.extent
	return points

func fasten(row,request,at:Transform3D,taper:Vector2):
	var m=row.stamp
	var light_house=m.kind in ["house","lodge"] and m.scale0<.76
	var amount=clampf(sqrt(m.scale0/.76),.22,1.) if light_house else 1.
	var wood=m.kind in ["lantern","lookout","watch","tower","house","lodge","hall","longhouse","hearth"]
	var rr=RandomNumberGenerator.new()
	rr.seed=m.seed+4193
	# Broad timber buildings fail under the eaves. A tall lookout first
	# pivots at a broken joint, transferring angular speed to the upper
	# deck. Blasts pry it apart faster. Heat undermines the roof inward.
	m.falling_for=clampf(m.life*(1.55 if m.tall else 1.33)*amount,.094,.582)
	m.lean=m.angle*rr.randf_range(.93,1.26)
	m.crush=.33 if m.wind else .62 if m.shock else .82 if m.heat else 1.
	m.pivot=m.origin+m.up*(.24 if m.tall else .049*amount)
	m.parts=row.pattern.parts.size()
	m.roof_hit=false
	m.roof_slot=-1
	m.section_key=row.key
	var highest=-INF
	if row.layer>=0:rr.seed=m.seed+17681*(1+row.layer)
	var axes=at.basis.orthonormalized()
	var riser=at.basis.y.length()
	var top=maxf(.05,(at.origin-m.origin).dot(m.up)+riser*row.node.mesh.get_aabb().end.y)
	for slot in m.parts:
		var b=request.main[slot]
		var part=row.pattern.parts[slot]
		var role=part.role
		var dimensions=part.extent*row.stretch
		var origin=at*part.pivot
		var delta=origin-m.origin
		var level=clampf(delta.dot(m.up)/top,.0,1.)
		var away=delta.slide(m.up).normalized()
		if away.length_squared()<.2:away=axes.x.rotated(m.up,rr.randf_range(.0,TAU))
		var roll=m.up.cross(away)
		var fraction=rr.randf()
		var root=role in ["base","buried"]
		var rush=role in ["thatch","ridge"]
		var solid=role in ["base","buried","stone","relic"] or (role=="column" and m.tall)
		var cap=role in ["thatch","ridge","deck","gable"]
		var lip=away.dot(m.dir)
		var drag=.41 if root else .79 if solid else .92 if role=="deck" else 1.13 if rush else 1.
		var size0=clampf(pow(dimensions.length(),-.32),.73,1.58)
		var split=.12+.596*level+.198*fraction-.084*lip
		if root:split=.044+.121*fraction
		elif cap:split=.47+.31*level+.19*fraction-.119*lip
		if m.shock:split=.09+.26*(1.-level)+.21*fraction-.069*lip
		elif m.wind:split=.17+.39*(1.-level)+.19*fraction+.093*lip
		elif m.heat:split=.136+.49*(1.-level)+.28*fraction
		elif m.quake and root:split*=.38
		elif m.wave:split+=.051+.069*lip
		if role=="ridge" and fraction<.52:split*=.68
		if root:split=minf(.225,split)
		var spread=m.scatter*drag*rr.randf_range(.73,1.32)*size0
		if m.shock:spread*=1.33
		elif m.wave:spread*=.57
		elif m.heat and cap:spread*=-.36
		var drive=request.kick*drag*(.62+level*.33)
		if m.wave:drive*=1.21
		# A separated course kicks out from under the one above.
		# Preserve the inward fold of a slow fire and the directional
		# pressure of a gale rather than splaying every roof equally.
		if rush and !m.heat:spread*=1.24 if m.tall else 1.53
		var lift=rr.randf_range(.065,.476)+.137*level
		if rush and !m.tall and !m.heat:lift+=.23
		if m.wind:lift+=level*(1.63 if rush else .96)
		elif m.shock:lift+=rr.randf_range(.39,1.22)
		elif m.quake:lift+=.816 if root else .31
		elif m.heat:lift*=.24
		var vel=drive+away*spread+m.up*(lift*m.lift)
		if m.wind:vel+=roll*signf(m.twist)*(.62+.54*level)
		var turn=roll*rr.randf_range(.89,2.63)+m.up*rr.randf_range(-1.73,1.73)+away*rr.randf_range(-1.18,1.18)
		if rush and !m.wind:turn+=roll*(.56+.61*fraction)
		turn*=size0*drag*(1.41 if m.wind or m.shock else .97)
		var hull0=narrow_foot(part,row.stretch,taper)
		b.origin_pose=Transform3D(axes,origin)
		b.setup(LAYERS[role],dimensions,hull0,b.origin_pose,vel*amount,turn,b.shade,fraction,.71 if rush else .29 if solid else .16)
		b.course=role
		b.reveal=.0
		b.cutaway=m
		b.release=m.falling_for*clampf(split,.03,.976)
		b.elasticity=.098 if rush else .146 if solid else .204
		b.waterlogged=solid or role=="wall"
		b.warmth=(.94 if rush else .51 if cap else .34) if wood and !solid else .0
		b.life=rr.randf_range(4.29,5.48)*lerpf(.41,1.,amount)
		b.kg=part.volume*row.stretch.x*row.stretch.y*row.stretch.z*(1.94 if solid else .42 if rush else .81)
		b.core=minf(dimensions.length()*.282,.453*pow(part.volume*absf(at.basis.determinant()),.333333))
		b.span=dimensions.length()*.61
		if row.layer>0:
			b.warmth=.41
			b.release=m.falling_for*clampf(.065+.191*row.layer+.266*fraction-.084*lip,.069,.947)
			b.life*=lerpf(.27,.907,row.strength)
		if role=="buried":
			b.life=1.77
			b.v=Vector3.ZERO
			b.spin=Vector3.ZERO
		if cap and wood and !light_house:
			var score=b.kg*(.67+level*.52)
			if score>highest:
				highest=score
				m.roof_slot=slot
		row.group.append(b)
	if m.roof_slot>=0:
		row.group[m.roof_slot].crown=true

# Short-range response only between the substantial cores of two newly
# separated regions. The outer mesh is intentionally not a bounding
# sphere. In particular a gallery must initially interlock with its roof.
func separate(group,dt):
	for i in range(1,group.size()):
		var b=group[i]
		if !b.detached or b.rest or b.wet or b.contacts>6:continue
		for j in i:
			var a=group[j]
			if !a.detached or a.wet or a.rest or a.contacts>6:continue
			var delta=b.centre-a.centre
			var r=a.core+b.core
			var d2=delta.length_squared()
			if d2>=r*r or d2<.000001:continue
			var d=sqrt(d2)
			r=minf(r,.94*b.origin_pose.origin.distance_to(a.origin_pose.origin))
			if d>=r:continue
			var axis=delta/d
			var closing=(a.v-b.v).dot(axis)
			if closing<-.09:continue
			var inverse=a.kg/maxf(.00001,a.kg+b.kg)
			var change=axis*(maxf(.0,closing)*1.13+minf(.26,(r-d)*7.))
			var move=axis*minf(dt*.392,(r-d)*.218)
			a.v-=change*(1.-inverse)
			b.v+=change*inverse
			a.centre-=move*(1.-inverse)
			b.centre+=move*inverse

func update(dt):
	for i in range(active.size()-1,-1,-1):
		var row=active[i]
		var live=false
		for b in row.group:
			if b.age<b.life:
				live=true
				break
		if live:
			if row.group[0].age<1.46:separate(row.group,dt)
			continue
		row.node.hide()
		if row.layer<0:row.paint.set_shader_parameter("map",null)
		row.stamp=null
		count.current-=row.pattern.triangles
		count.returned+=1
		row.group.clear()
		row.ties.clear()
		active.remove_at(i)
		empty.append(row)

func render(renderer,t,sight):
	for row in active:
		var m=row.stamp
		var matrix:PackedVector4Array=row.rows
		var age=maxf(.0,row.group[0].age-.025*(1.-t))
		var shown=false
		for i in row.group.size():
			var b=row.group[i]
			var k=i*4
			if b.age>=b.life:
				matrix[k+3]=Vector4(1.,1.,.0,.0)
				continue
			var pose=b.transform_at(t)
			var shade=renderer.coverage(b,pose,t,sight)
			# Retire the last exposed silhouette over several frames even
			# when a shoreline changes under a resting section.
			shade=lerpf(shade,1.,smoothstep(b.life-.267,b.life,b.age))
			var travel=smoothstep(.04,m.falling_for+.18,age)
			var heat=.0 if b.wet else b.warmth*m.light
			var soaked=1. if b.wet else .67*smoothstep(.011,.231,age) if m.wave else .0
			if row.layer>=0:shade=1.-(1.-shade)*row.strength
			b.drawn=1.-shade
			if b.drawn>.002:shown=true
			var rotation=pose.basis.scaled_local(Vector3.ONE/b.size)
			var offset=pose.origin-m.origin-rotation*(row.pattern.parts[i].pivot*row.stretch)
			matrix[k]=Vector4(rotation.x.x,rotation.x.y,rotation.x.z,offset.x)
			matrix[k+1]=Vector4(rotation.y.x,rotation.y.y,rotation.y.z,offset.y)
			matrix[k+2]=Vector4(rotation.z.x,rotation.z.y,rotation.z.z,offset.z)
			matrix[k+3]=Vector4(shade,travel,heat,soaked)
		if !row.ties.is_empty():
			var socket=smoothstep(.025,.176,age)
			for i in row.ties.size():
				var joint=row.ties[i]
				var leader=joint.body
				var rail=row.group[i%2]
				var base0=8+4*i
				if leader.age>=leader.life or rail.age>=rail.life or leader.drawn<.002:
					matrix[base0+3]=Vector4(1.,1.,.0,.0)
					continue
				var at=leader.transform_at(t)
				at.basis=at.basis.scaled_local(Vector3.ONE/leader.size)
				var seated=at*(joint.start.interpolate_with(joint.home,socket) if socket<1. else joint.home)
				var orientation=seated.basis
				var relative=seated.origin-m.origin
				var state=matrix[(i%2)*4+3]
				state.x=1.-leader.drawn*row.strength*(1.-smoothstep(rail.life-.267,rail.life,rail.age))
				if leader.wet:
					state.z=.0
					state.w=1.
				if state.x<.998:shown=true
				matrix[base0]=Vector4(orientation.x.x,orientation.x.y,orientation.x.z,relative.x)
				matrix[base0+1]=Vector4(orientation.y.x,orientation.y.y,orientation.y.z,relative.y)
				matrix[base0+2]=Vector4(orientation.z.x,orientation.z.y,orientation.z.z,relative.z)
				matrix[base0+3]=state
		row.rows=matrix
		if shown:
			row.paint.set_shader_parameter("motion",matrix)
			row.paint.set_shader_parameter("age",age)
			row.paint.set_shader_parameter("climate",renderer.g.climate.state)
			row.paint.set_shader_parameter("charred",smoothstep(.0,.68,age) if m.ignited else .0)
		row.node.visible=shown
