extends Node3D
const LIGHTS=preload("res://omen_motes.gdshader")
const INSECTS=preload("res://hornets.gdshader")
var g
var w
var guests={}
var art={}
var cloth
var hawk
const STAGE_B=preload("res://spells/b_stage.gd")
var mesh=QuadMesh.new()

func _init(game):
	g=game
	w=g.world
	mesh.size=Vector2.ONE

func camps(list):
	var lib=g.clips.guard
	if !cloth:
		cloth=g.mats.guard0.duplicate()
		cloth.next_pass=null
		cloth.set_shader_parameter("banner",Vector3(.92,.74,.43))
	for s in list:
		if s.state in ["lost","joined"]:continue
		var m=g.asset("guardrun")
		add_child(m)
		m.find_children("*","MeshInstance3D")[0].material_override=cloth
		var player=m.get_node("AnimationPlayer")
		var local=player.get_animation_library("")
		if !local.has_animation("idle"):local.add_animation("idle",lib.get_animation("idle"))
		player.play("idle",.0,.76)
		player.seek(.025*posmod(s.id*47+g.map_seed,111),true)
		guests[s.id]={"node":m,"anim":player,"last":s.p}
		place(s,guests[s.id])
		if s.state=="sinking":submerge(s)

func place(s,a):
	if s.state=="lost" or s.state=="joined":
		a.node.visible=false
		a.node.queue_free()
		guests.erase(s.id)
		return
	var active=g.visible_at(s.p) and g.distance<70.
	a.node.visible=active
	a.anim.active=active and g.state in ["menu","play"]
	if !active:return
	if a.last!=s.p:
		a.last=s.p
		a.motion=g.elapsed+.078
	var running=a.get("motion",-2.)>=g.elapsed and s.state=="free"
	var pose="Running" if running else "idle"
	if a.anim.current_animation!=pose:a.anim.play(pose,.14,.81 if running else .76)
	a.anim.speed_scale=g.settings.speed
	var sink=smoothstep(.0,56.,s.sink)
	var axis=w.frame(s.p).rotated(w.up(s.p),s.yaw)
	axis=axis.rotated(axis.x,sink*.72)
	a.node.transform=Transform3D(axis.scaled_local(Vector3.ONE*.299),w.spot(s.p,.012-sink*1.12))

func body_info(s,a):
	return {"id":-s.id,"p":s.p,"node":a.node,"model":a.node,"anim":a.anim,
		"body":a.node.find_children("*","MeshInstance3D")[0],"yaw":s.yaw}

func submerge(s):
	var a=guests.get(s.id)
	if a and g.bodies.sink_neutral(body_info(s,a),s.sink):guests.erase(s.id)

func swept(s,velocity,loft,duration):
	var a=guests.get(s.id)
	if !a:return
	place(s,a)
	var proxy=body_info(s,a)
	if g.bodies.toss_neutral(proxy,velocity,loft,duration):guests.erase(s.id)

func welcome(s,u):
	var a=guests.get(s.id)
	if !a:return
	if a.anim.current_animation=="idle":
		u.anim.play("idle",.0,.76)
		u.anim.seek(a.anim.current_animation_position,true)
	a.node.visible=false
	a.node.queue_free()
	guests.erase(s.id)
	u.anim.speed_scale=g.settings.speed

func motes(parent,shape,count,tint):
	var a=MultiMeshInstance3D.new()
	parent.add_child(a)
	a.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mm=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=mesh
	mm.instance_count=count
	for i in count:mm.set_instance_transform(i,Transform3D.IDENTITY)
	mm.custom_aabb=AABB(Vector3(-5.,-1.,-5.),Vector3(10.,6.,10.))
	a.multimesh=mm
	var m=ShaderMaterial.new()
	m.shader=INSECTS if shape==3 else LIGHTS
	if shape!=3:
		m.set_shader_parameter("shape",shape)
		m.set_shader_parameter("tint",tint)
	a.material_override=m
	return a

func create(f):
	var a=Node3D.new()
	add_child(a)
	var v={"root":a,"layers":[]}
	var color=g.omens.COLORS[f.kind]
	var plain=!STAGE_B.handles(f.kind)
	match f.kind if plain or f.kind=="osprey" else "":
		"shove":
			# Pose from field age, including immediately after loading a save.
			v.wave=g.fx.build_arc(a)
			v.wave.visible=true
			v.wave.material_override.set_shader_parameter("effect",5)
			v.wave.material_override.set_shader_parameter("tint",color)
			v.wave.material_override.set_shader_parameter("anchor",f.p)
			v.lamp=g.fx.radiance(a,color,4.83,0.,0.,1.22)
			if g.fx.kit.cast("shove",f.p,f.p-g.leader.p if g.leader else Vector2.RIGHT):
				v.look=true
				v.wave.visible=false
				v.lamp.visible=false
		"trance":v.layers.append(motes(a,1,64,color))
		"hornets":v.layers.append(motes(a,3,118,color))
		"recall":
			v.layers.append(motes(a,2,114,color))
			v.layers.append(motes(a,2,114,color))
		"osprey":
			if !hawk:hawk=preload("res://osprey.gd").new(g.craft)
			v.bird=hawk.spawn(a,g)
	if STAGE_B.handles(f.kind):v.look_b=g.rites.stage_b.begin(f.kind,f,f.age*.025)
	art[f.id]=v
	return v

func return_scale(u):
	var mid=absf(22.-u.home_phase)
	var envelope=smoothstep(1.,20.,mid)
	u.model.scale=Vector3.ONE*(.46 if u.hero else u.model.get_meta("size",.299))*(.003+.997*envelope)

func draw(list,fields):
	cloth.set_shader_parameter("climate",g.climate.state)
	for s in list:
		if guests.has(s.id):place(s,guests[s.id])
	for f in fields:
		var v=art[f.id] if art.has(f.id) else create(f)
		if f.kind=="shove":
			if v.has("look"):continue
			var t=clampf(float(f.age)/f.life,.0,1.)
			var alpha=smoothstep(.0,.076,t)*(1.-smoothstep(.42,.99,t))
			var radius=g.A.ACTIONS.shove.radius*(.116+.96*(1.-pow(1.-t,3.)))
			var material=v.wave.material_override
			material.set_shader_parameter("age",t)
			material.set_shader_parameter("span",radius)
			material.set_shader_parameter("opacity",alpha)
			v.lamp.position=w.spot(f.p,.69+.57*sin(PI*t))
			v.lamp.light_energy=g.fx.test_gain*alpha*(4.52-2.27*t)
			continue
		if f.kind=="osprey":
			hawk.pose(v.bird,f,g)
			continue
		var p=f.p
		if f.kind=="trance":
			var u=g.by_id(f.owner)
			if u==null:
				v.root.visible=false
				continue
			p=u.p
		for i in v.layers.size():
			var layer=v.layers[i]
			var alpha=smoothstep(.0,minf(11.,.12*f.life),f.age)*(1.-smoothstep(f.life*.88,float(f.life),f.age))
			var point=p
			if f.kind=="recall":
				if i==1:
					point=g.BASE
					alpha*=smoothstep(8.,24.,f.age)
				else:alpha*=1.-smoothstep(20.,34.,f.age)
			if f.kind=="trance" and f.life-f.age<104:alpha*=.71+.29*sin(f.age*.28)
			layer.transform=Transform3D(w.frame(point),w.spot(point))
			layer.material_override.set_shader_parameter("time",f.age*.025)
			layer.material_override.set_shader_parameter("fade",alpha)

func retire(id):
	if !art.has(id):return
	var v=art[id]
	if v.has("look_b"):v.look_b.finish()
	art.erase(id)
	v.root.visible=false
	v.root.queue_free()

func reset():
	for id in art.keys():retire(id)
	for a in guests.values():
		a.node.visible=false
		a.node.queue_free()
	guests.clear()
