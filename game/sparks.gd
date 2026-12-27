extends Node3D
var g
var casting
var cache={}
var bead=SphereMesh.new()
var beam=BoxMesh.new()
var arc_mesh=ArrayMesh.new()
var arc_pool=[]
var growth_pool=[]
var sheet=QuadMesh.new()
var flare_material=ShaderMaterial.new()
var streak_material=ShaderMaterial.new()
var bolts
var fronts
# Build 45 spell kit. While hushed, the build 44 flashes are not drawn but still
# take their random numbers, so a look can never change a match.
var kit
var hushed=false
var test_gain=1.
var closing=false
var finish_age=.0
const OUTRO=.86

func finish():
	# Only the presentation branch runs after the board is disabled. A pause
	# never takes this route. Keep persistent gate lights and relics attached.
	if closing:return
	closing=true
	process_mode=Node.PROCESS_MODE_ALWAYS

func _land(hit:Callable):
	if closing or !is_inside_tree() or !can_process() or !hit.is_valid():return
	var board=get_parent()
	if !board or board.is_queued_for_deletion():return
	var game=board.get_parent()
	if game and !game.get("exit_requested") and game.get("state")=="play" and game.get("fx")==self:
		hit.call()

func flame(parent,c,width,height,energy=1.):
	var flare=MeshInstance3D.new()
	flare.mesh=sheet
	flare.material_override=flare_material
	flare.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(flare)
	flare.scale=Vector3(width,height,1.)
	var dye=c.srgb_to_linear()
	flare.set_instance_shader_parameter("glaze",Vector4(dye.r,dye.g,dye.b,energy))
	return flare
func radiance(parent,c,radius,height,energy,falloff=1.4):
	var lamp=OmniLight3D.new()
	parent.add_child(lamp)
	lamp.light_color=c
	lamp.omni_range=radius
	lamp.omni_attenuation=falloff
	lamp.light_energy=test_gain*energy
	lamp.light_specular=.44
	lamp.position.y=height
	return lamp
var ribbon=preload("res://ritual.gdshader")
func build_arc(owner_node=self):
	var obj=MeshInstance3D.new()
	obj.mesh=arc_mesh
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obj.custom_aabb=AABB(Vector3(-52,-52,-52),Vector3.ONE*104)
	var mat=ShaderMaterial.new()
	# The Surge field carries its own clock and can be restored mid-wave.
	if owner_node!=self and fronts:
		mat.shader=preload("res://pressure_front.gdshader")
		mat.set_shader_parameter("grain",fronts.grain)
	else:mat.shader=ribbon
	mat.set_shader_parameter("field",g.tex)
	mat.set_shader_parameter("opacity",0.)
	obj.material_override=mat
	obj.visible=false
	owner_node.add_child(obj)
	return obj
func _ready():
	casting=preload("res://casting_light.gd").new(g)
	sheet.size=Vector2.ONE
	streak_material.shader=preload("res://ember.gdshader")
	bolts=preload("res://forklight.gd").new(self,g,sheet)
	flare_material.shader=preload("res://glint.gdshader")
	if OS.get_cmdline_user_args().has("--test-run"):
		if OS.get_cmdline_user_args().has("warm"):test_gain=1.4
		if OS.get_cmdline_user_args().has("cool"):test_gain=.74
	bead.radial_segments=10
	bead.rings=4
	# Allocate the three ribbons once. The shader conforms them to the live elevation texture.
	var v=PackedVector3Array()
	var idx=PackedInt32Array()
	for band in 3:
		var rows=7 if band==0 else 2
		for i in 161:
			var start=v.size()
			for side in rows:
				v.append(Vector3(TAU*i/160.,2.*side/(rows-1.)-1.,band))
				if i==160 or side==rows-1:continue
				var n=start+side
				idx.append_array(PackedInt32Array([n,n+1,n+rows,n+rows,n+1,n+rows+1]))
	for i in 36:
		var n=v.size()
		for corner in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,-1),Vector2(1,1)]:
			v.append(Vector3(corner.x,corner.y,3+i))
		idx.append_array(PackedInt32Array([n,n+1,n+2,n+2,n+1,n+3]))
	var arr=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=v
	arr[Mesh.ARRAY_INDEX]=idx
	arc_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	for i in 4:arc_pool.append(build_arc())
func gate_light(c:Color):
	var m=ShaderMaterial.new()
	m.shader=preload("res://beacon.gdshader")
	m.set_shader_parameter("tint",c)
	return m
func beacon(c:Color):
	var quad=QuadMesh.new()
	quad.size=Vector2(1.43,1.43)
	var o=MeshInstance3D.new()
	o.mesh=quad
	o.material_override=gate_light(c)
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.extra_cull_margin=.75
	add_child(o)
	return o
func light(c:Color):
	if !cache.has(c):
		var m=StandardMaterial3D.new()
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color=c*1.65
		m.albedo_color.a=.9
		cache[c]=m
	return cache[c]
func make(mesh,c,parent=self):
	var o=MeshInstance3D.new()
	o.mesh=mesh
	o.material_override=light(c)
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(o)
	return o
func line(a:Vector3,b:Vector3,c,w,parent):
	var o=make(beam,c,parent)
	o.position=(a+b)*.5
	o.basis=Basis(Quaternion(Vector3.BACK,(b-a).normalized())).scaled_local(Vector3(w,w,a.distance_to(b)+w*.5))
	return o
func timer(node,time):
	var tw=create_tween()
	tw.tween_property(node,"scale",Vector3.ONE*.001,time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(node.queue_free)
func burst(p,c,size=1.,number=14,h=.28):
	if hushed:
		for i in number*5:randf()
		return
	var origin=g.spot(p,h)
	var basis0=g.frame(p)
	if size>.39:_flash(p,c,size,h)
	# Under strain fewer sparks are drawn. The random numbers of the others are
	# still taken, so the match does not change.
	var few:int=ceili(number*(1.-.4*g_strain()))
	_motes(origin,basis0,c,size,few)
	for i in (number-few)*5:randf()

# Teeth closing on cloth, at a point of the world: four short, dull flecks thrown
# back to the side the bite came from. As many random numbers as the burst it
# stands in for, so the match does not change.
func nip(at:Vector3,back:Vector2):
	var dice=[]
	for i in 20:dice.append(randf())
	if hushed:return
	var p=g.coords(at)
	var away=Vector3(back.x,.0,back.y).normalized()
	var across=Vector3(-away.z,.0,away.x)
	var stream=MultiMesh.new()
	stream.transform_format=MultiMesh.TRANSFORM_3D
	stream.use_custom_data=true
	stream.mesh=sheet
	stream.instance_count=4
	for i in 4:
		var way=away*lerpf(.12,.3,dice[i*5])+across*((.34 if i%2 else -.34)*lerpf(.5,1.,dice[i*5+1]))+Vector3.UP*lerpf(.1,.34,dice[i*5+2])
		stream.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*lerpf(.010,.018,dice[i*5+3])),Vector3.ZERO))
		stream.set_instance_custom_data(i,Color(way.x*.55,way.y*.55,way.z*.55,lerpf(.1,.19,dice[i*5+4])))
	_fly(stream,g.frame(p),at+g.frame(p)*away*.012,Color(.55,.13,.07),.268,.2)

func g_strain()->float:
	var board=get_parent()
	var game=board.get_parent() if board else null
	return game.strain if game and "strain" in game else .0

func _flash(p,c,size,h):
	var lamp=OmniLight3D.new()
	add_child(lamp)
	lamp.position=g.spot(p,maxf(.53,h))
	lamp.light_color=Color(clampf(c.r,.0,1.),clampf(c.g,.0,1.),clampf(c.b,.0,1.))
	lamp.omni_range=clampf(2.8*size,1.86,6.9)
	lamp.omni_attenuation=1.43
	lamp.light_energy=test_gain*minf(4.3,1.94*size)
	lamp.light_specular=.3
	var tw=create_tween()
	tw.tween_property(lamp,"light_energy",0.,.44)
	tw.tween_callback(lamp.queue_free)

func _motes(origin,basis0,c,size,number):
	# One draw and one tween for all arcing sparks of this impact.
	if number<1:return
	var stream=MultiMesh.new()
	stream.transform_format=MultiMesh.TRANSFORM_3D
	stream.use_custom_data=true
	stream.mesh=sheet
	stream.instance_count=number
	var duration=.0
	for i in number:
		var a=randf_range(0,TAU)
		var span=randf_range(.27,.75)
		var dir=Vector3(cos(a),randf_range(.46,2.),sin(a))*size*randf_range(.43,1.3)
		var w=randf_range(.045,.15)*size
		stream.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*w),Vector3.ZERO))
		stream.set_instance_custom_data(i,Color(dir.x,dir.y,dir.z,span))
		duration=maxf(duration,span)
	_fly(stream,basis0,origin,c,size,duration)

func _fly(stream,basis0,origin,c,size,duration):
	var cloud=MultiMeshInstance3D.new()
	cloud.multimesh=stream
	var span0=3.8*size
	cloud.custom_aabb=AABB(-Vector3.ONE*span0,Vector3.ONE*span0*2.)
	cloud.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloud.material_override=streak_material
	cloud.transform=Transform3D(basis0,origin)
	add_child(cloud)
	var dye=c.srgb_to_linear()
	cloud.set_instance_shader_parameter("dye",Vector4(dye.r,dye.g,dye.b,size))
	var anim=create_tween()
	anim.tween_method(func(t):cloud.set_instance_shader_parameter("flight",t),.0,duration,duration)
	anim.tween_callback(cloud.queue_free)
# A healed person glimmers for a moment. The cards ride on the actor, so a
# running soldier keeps them. Repeated heals restart, never stack.
var leaves:ArrayMesh
var leaf_paint:ShaderMaterial
func shimmer(u):
	if !is_instance_valid(u.node) or !u.node.is_visible_in_tree():return
	if u.node.has_meta("shimmer"):return
	if !leaves:
		var v=PackedVector3Array()
		var uv=PackedVector2Array()
		var idx=PackedInt32Array()
		for i in 14:
			var n=v.size()
			for q in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,-1),Vector2(1,1)]:
				v.append(Vector3(q.x,q.y,i))
				uv.append(q*.5+Vector2(.5,.5))
			idx.append_array(PackedInt32Array([n,n+1,n+2,n+2,n+1,n+3]))
		var arr=[]
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX]=v
		arr[Mesh.ARRAY_TEX_UV]=uv
		arr[Mesh.ARRAY_INDEX]=idx
		leaves=ArrayMesh.new()
		leaves.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
		leaves.custom_aabb=AABB(Vector3(-.5,-.1,-.5),Vector3(1.,1.2,1.))
		leaf_paint=ShaderMaterial.new()
		leaf_paint.shader=preload("res://shimmer.gdshader")
	var o=MeshInstance3D.new()
	o.mesh=leaves
	o.material_override=leaf_paint
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	u.node.add_child(o)
	u.node.set_meta("shimmer",true)
	var turn=fposmod(u.id*2.399,TAU)
	var host=u.node
	var tw=o.create_tween()
	tw.tween_method(func(t):o.set_instance_shader_parameter("stage",Vector2(t,turn)),.0,1.,1.05)
	tw.tween_callback(func():
		if is_instance_valid(host):host.remove_meta("shimmer")
		o.queue_free())

func ground_strike(p,cause,h=.0):
	if hushed:return
	if fronts:fronts.ground(p,cause,h)

func thunder(p,h=.17,charge_tower=true,cloud=null):
	if cloud==null and kit and kit.takes("skyfire"):
		for i in 240+(215 if charge_tower and h>1. else 0):randf()
		kit.cast("skyfire",p,Vector2.RIGHT,0,null,{"h":h})
		return
	bolts.strike(p,h,cloud)
	if fronts and cloud!=null and h<.53:fronts.hit(p,fronts.STORM,.96)
	if cloud!=null:
		burst(p,Color(.422,.519,1.),1.16,26,h)
	else:
		burst(p,Color(.468,.651,1.),1.77,26,h)
	if charge_tower and h>1.:
		burst(p,Color("#ffaf45"),2.25,43,h)
		var pulse=radiance(self,Color("abcaff"),8.2,0.,10.4)
		pulse.position=g.spot(p,h*.56)
		var fade=create_tween()
		fade.tween_property(pulse,"light_energy",.0,.62).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		fade.tween_callback(pulse.queue_free)
func shot(p,q,c,hit,height=.67):
	var a=g.spot(p,height)
	var b=g.spot(q,.52)
	var obj=make(bead,c)
	obj.position=a
	obj.scale=Vector3.ONE*.21
	var tw=create_tween()
	var arc=(a+b).normalized()
	var flight=a.distance_to(b)/(9. if height>1. else 14.)
	var span=.64 if height>1. else .36
	if height>1.:
		var tail=[]
		for j in 9:
			var bead0=make(bead,c)
			bead0.scale=Vector3.ONE*(.105-.009*j)
			tail.append(bead0)
		tw.tween_method(func(t):
			obj.position=a.lerp(b,t)+arc*sin(t*PI)*span
			for j in tail.size():
				var h=maxf(0.,t-(j+1)*.025)
				tail[j].position=a.lerp(b,h)+arc*sin(h*PI)*span,0.,1.,flight)
		for dot in tail:tw.tween_callback(dot.queue_free)
	else:tw.tween_method(func(t):obj.position=a.lerp(b,t)+arc*sin(t*PI)*span,0.,1.,flight)
	tw.tween_callback(obj.queue_free)
	tw.tween_callback(_land.bind(hit))

var spells=[]
func ritual(p,kind,radius):
	if hushed:return
	if kind==2 and fronts:fronts.hit(p,fronts.SKY,radius)
	var col=[Color("ffbf43"),Color("38afff"),Color("74baff"),Color("69efab"),Color("fff0a0"),Color("ffa54d"),Color("ffcb73"),Color("74e9df")][kind]
	var growth=fronts!=null and kind in [0,1,3]
	var pool=growth_pool if growth else arc_pool
	var node
	if !pool.is_empty():node=pool.pop_back()
	else:node=fronts.make_growth(self) if growth else build_arc()
	var m=node.material_override
	m.set_shader_parameter("anchor",p)
	m.set_shader_parameter("effect",kind)
	m.set_shader_parameter("tint",col)
	m.set_shader_parameter("opacity",0.)
	node.visible=true
	var life=[1.72,1.7,.85,2.1,2.9,.775,1.82,1.39][kind]
	var lamp=radiance(self,col,.96*radius+2.6,.0,.0,1.26)
	lamp.position=g.spot(p,1.66)
	spells.append({"lamp":lamp,"p":p,"kind":kind,"age":0.0,"life":life,"r":radius,"node":node,"m":m,"pool":pool})
func _process(dt):
	if closing:finish_age=minf(OUTRO,finish_age+dt)
	var strength=1.-smoothstep(.0,OUTRO,finish_age) if closing else 1.
	bolts.advance(dt,strength)
	casting.advance(dt,strength)
	if spells.is_empty():return
	for a in spells.duplicate():
		a.age+=dt
		var t=minf(1.,a.age/a.life)
		var fade=(1.-smoothstep(.48,1.,t))*smoothstep(0.,.09,t)*strength
		var size=a.r*(.13+.87*(1.-pow(1.-t,3.)))
		if a.kind==1:size=a.r*(1.-t*.94)
		a.lamp.position=g.spot(a.p,1.31+sin(PI*t)*.38)
		a.lamp.light_energy=test_gain*fade*[4.13,4.14,5.74,4.65,3.1,4.72,4.43,3.75][a.kind]
		a.m.set_shader_parameter("age",t)
		a.m.set_shader_parameter("span",size)
		a.m.set_shader_parameter("opacity",fade*(.24 if a.kind==2 else 1.))
		if t>=1. or (closing and finish_age>=OUTRO):
			a.lamp.queue_free()
			a.node.visible=false
			a.pool.append(a.node)
			spells.erase(a)
