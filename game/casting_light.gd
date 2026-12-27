extends RefCounted

# A spell and a hero's hands have different clocks. Follow the animated
# skeleton for as long as it is visible. Gameplay targets and hit times
# stay on the fixed simulation path.
const INVOKE=preload("res://invocation.gdshader")
const STONE=preload("res://meteor.gdshader")
const JET=preload("res://palm_arc.gdshader")
const STYLE={
	"upwell":"ffc350","undertow":"4dbaff","skyfire":"77bdff","bloom":"69ffa5",
	"earthquake":"ff8b38","firestorm":"ff5d21","miasma":"abd750",
	"gale":"99d9ff","ward":"69baff","veil":"86bde9","terrace":"ffd983",
	"purify":"adffce","caldera":"ff571d","echo":"ffcc7b","tempest":"969bff",
	"rally":"ffd661","tsunami":"47e5da","shove":"ffae3e","kinship":"ffdc6b",
	"hornets":"ffc746","trance":"b88aff","osprey":"ffdf9a","recall":"5deddb","slack":"8fe6e0"
}
var mat=ShaderMaterial.new()
var mesh=ArrayMesh.new()
var active=[]
var jets=[]
var jet_mat=ShaderMaterial.new()
var w
var boulder=SphereMesh.new()
var crust=ShaderMaterial.new()

func _init(world):
	w=world
	mat.shader=INVOKE
	jet_mat.shader=JET
	crust.shader=STONE
	boulder.radius=.164
	boulder.height=.355
	boulder.radial_segments=13
	boulder.rings=6
	boulder.material=crust
	var v=PackedVector3Array()
	var idx=PackedInt32Array()
	for band in 2:
		for i in 45:
			var n=v.size()
			for side in [-1,1]:v.append(Vector3(i/44.,side,band))
			if i<44:idx.append_array(PackedInt32Array([n,n+1,n+2,n+2,n+1,n+3]))
	for j in 15:
		var n=v.size()
		for q in [Vector2(-1,-1),Vector2(-1,1),Vector2(1,-1),Vector2(1,1)]:
			v.append(Vector3(q.x,q.y,j+2))
		idx.append_array(PackedInt32Array([n,n+1,n+2,n+2,n+1,n+3]))
	var arr=[]
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX]=v
	arr[Mesh.ARRAY_INDEX]=idx
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
	mesh.custom_aabb=AABB(Vector3(-2,-2,-2),Vector3.ONE*4.)

func emit(parent,u,col,mode):
	var glow=MeshInstance3D.new()
	glow.mesh=mesh
	glow.material_override=mat
	glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(glow)
	var c=col.srgb_to_linear()
	glow.set_instance_shader_parameter("tint",Vector4(c.r,c.g,c.b,mode))
	var e={"node":glow,"age":.0,"mode":mode,"body":u.node,"player":u.anim,"lifetime":.74 if mode==0 else .96}
	active.append(e)
	return e

func _dye(u,id):
	var col=Color(STYLE.get(id,"86ceff"))
	if u and u.team==1:col=col.lerp(Color("ff6841"),.42)
	return col

func _hands(parent,u,p,id):
	var col=_dye(u,id)
	var e=emit(parent,u,col,0)
	e.gain=parent.test_gain
	e.lamp=parent.radiance(e.node,col,2.89,.0,.0,1.32)
	e.heading=p-u.p
	if e.heading.length_squared()<.04:e.heading=Vector2.from_angle(PI/2-u.yaw)
	e.heading=e.heading.normalized()
	e.id=id
	e.rig=null
	var rigs=u.model.find_children("*","Skeleton3D")
	if !rigs.is_empty():
		# The keeper cups both hands. Godot normalizes colons in imported
		# bone names on some paths, so retain the anatomical suffix.
		var rig=rigs[0]
		for i in rig.get_bone_count():
			var name0=String(rig.get_bone_name(i))
			if name0.ends_with("RightHand"):
				e.rig=rig
				e.bone=i
			elif name0.ends_with("LeftHand"):e.other=i
	return e

# Sample the same fixed clock as the queued cast. Never advance gameplay,
# charge a spell or play a cue from the visual clock.
func _stamp(parent,seconds,progress):
	var game=parent.get_parent().get_parent()
	var length0=maxf(.025,seconds)
	return {"game":game,"start":game.tick_count*.025-length0*clampf(progress,.0,1.),"duration":length0}

func _elapsed(clock):
	var game=clock.game
	return maxf(.0,game.tick_count*.025+clampf(game.step_bank,.0,.02499)-clock.start)

func windup(parent,u,p,id,seconds,progress=.0):
	if !u or !is_instance_valid(u.node):return
	interrupt(u)
	var e=_hands(parent,u,p,id)
	e.gather=_stamp(parent,seconds,progress)
	# If casts overlap, let the old hand light yield to this chant on
	# the same clock, without resetting the bolt already in flight.
	for prior in active:
		if prior.mode==0 and prior.body==u.node and !prior.has("gather") and !prior.has("yield_clock"):
			prior.yield_clock=e.gather
	e.cancel=-1.
	_gather_pose(e,clampf(progress,.0,1.),1.)

func _gather_pose(e,f,strength):
	var rise=smoothstep(.0,.17,f)
	var hum=.83+.17*sin(15.71*f-.89)
	var pulse=lerpf((.61+.28*f)*hum,1.,smoothstep(.64,.99,f))
	var t=.04+.39*f
	var intensity=strength*rise*pulse
	if e.cancel>=.0 and e.node.visible:
		# A hit may have switched the living mesh to a ragdoll, or
		# removed it during this very tick. Let the light decay from
		# the last good world position instead of chasing a missing hand.
		e.node.set_instance_shader_parameter("stage",Vector2(t,intensity))
		e.lamp.light_energy=e.gain*intensity*(1.59+1.66*exp(-62.*(t-.43)*(t-.43)))
	else:pose(e,t,intensity)

func interrupt(u):
	if !u:return
	for e in active:
		if e.has("gather") and e.body==u.node and e.cancel<.0:
			e.cancel=.0
			e.frozen=minf(1.,_elapsed(e.gather)/e.gather.duration)

# Transfer the existing pair of winding strands into the cast in place.
# A rival or an immediate test spell can still start from an empty pose.
func release(parent,u,p,id,travel=.0):
	if !u or !is_instance_valid(u.node):return null
	var e=null
	for entry in active:
		if entry.has("gather") and entry.body==u.node and entry.id==id and entry.cancel<.0:
			e=entry
			break
	if e!=null:
		e.erase("gather")
		e.age=.43*e.lifetime
		pose(e,.43,1.)
	elif u.node.is_visible_in_tree():
		e=_hands(parent,u,p,id)
		pose(e,.0,.0)
	var start=e.node.global_position if e and e.node.visible else u.node.to_global(Vector3(.0,.546,.205))
	if travel>.0:_launch(parent,start,p,_dye(u,id),travel,.0)
	return start

# The game may reload after the launch when the caster has already died.
# The restored cast has its own source and requires no actor or hand flare.
func resume(parent,u,p,id,travel,progress,origin=null):
	if travel<=.0 or progress>=1.:return
	var start:Vector3
	if origin is Vector3:start=origin
	elif origin is Vector2:
		# The save stores chart coordinates, not an animation sample.
		# Rebuild the cup of the hands at the measured cast frame.
		var forward=w.frame(origin).rotated(w.up(origin),PI/2.-(p-origin).angle())
		start=w.spot(origin,.561)+forward.z*.188
	elif u:start=w.spot(u.p,.57)
	else:return
	if !start.is_finite() or start.length()<.1:return
	_launch(parent,start,p,_dye(u,id),travel,progress)

# The flatter crown and steeper ends preserve clearance just before
# a ridge. Keep the same curve and its derivative in palm_arc.
func vault(t):
	var arc=4.*t*(1.-t)
	return arc*(1.48-.48*arc)

# A short bowed path follows the sphere. Solve its height in metres once
# so the wake clears intervening ridges without snapping to each contour.
func _launch(parent,start:Vector3,p:Vector2,col:Color,travel:float,progress:float):
	var end:Vector3=w.spot(p,.112)
	var distance=start.distance_to(end)
	if distance<.22:return
	var n=clampi(ceili(distance*1.25),5,32)
	var lift=.29+minf(1.09,distance*.092)
	var base=lift
	for i in range(1,n):
		var k=float(i)/n
		var pos=start.lerp(end,k)
		var surface=w.R+maxf(.0,w.altitude(w.coords(pos)))
		var arc=vault(k)
		lift=maxf(lift,(surface-pos.length()+arc*base+.087)/arc)
	lift=minf(lift,7.36)
	var jet=MeshInstance3D.new()
	jet.mesh=mesh
	jet.material_override=jet_mat
	jet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(jet)
	jet.global_position=start
	var delta=end-start
	jet.custom_aabb=AABB(Vector3.ZERO,Vector3.ZERO).expand(delta).grow(lift+.89)
	var dye=col.srgb_to_linear()
	jet.set_instance_shader_parameter("flame",Vector4(dye.r,dye.g,dye.b,clampf(4.5/distance,.225,.77)))
	jet.set_instance_shader_parameter("end_lift",Vector4(end.x,end.y,end.z,lift))
	var lamp=parent.radiance(jet,col,2.51,.0,.0,1.36)
	var v={"node":jet,"lamp":lamp,"gain":parent.test_gain,"a":start,"b":end,"lift":lift,"clock":_stamp(parent,travel,progress)}
	jets.append(v)
	_fly(v,travel*progress,1.)

func _fly(v,elapsed,strength):
	var t=clampf(elapsed/v.clock.duration,.0,1.)
	var after=maxf(.0,elapsed-v.clock.duration)
	var fade=strength*(1.-smoothstep(.0,.197,after))
	var pos=v.a.lerp(v.b,t)
	v.lamp.global_position=pos+pos.normalized()*(vault(t)*v.lift+.065+.246*smoothstep(.86,1.,t))
	v.lamp.light_energy=v.gain*(1.87+.61*t)*fade*smoothstep(.0,.17,t)
	v.node.set_instance_shader_parameter("flight",Vector4(t,after,fade,v.clock.duration))

func grace(parent,u,col,mode):
	if !is_instance_valid(u.node) or !u.node.is_visible_in_tree():return
	var e=emit(parent,u,col,mode)
	pose(e,.0,.0)

func pose(e,t,strength):
	var body=e.body
	if !is_instance_valid(body) or body.is_queued_for_deletion() or !body.is_visible_in_tree():
		e.node.visible=false
		return
	e.node.visible=true
	var root=body.global_transform
	var base=root.basis.orthonormalized()
	if e.mode==0:
		var hand=root.origin+base*Vector3(.0,.546,.205)
		var half_span=base.x*.094
		if is_instance_valid(e.rig):
			var palm=Vector3(.0,.1,.0)
			var local=e.rig.get_bone_global_pose(e.bone)*palm
			if e.has("other"):
				var other=e.rig.get_bone_global_pose(e.other)*palm
				half_span=(e.rig.global_transform.basis*((local-other)*.5)).limit_length(.43)
				local=local.lerp(other,.5)
			var found=e.rig.global_transform*local
			if found.is_finite() and found.distance_squared_to(root.origin)<3.61:hand=found
		var point=w.coords(root.origin)
		var aim=w.frame(point).rotated(w.up(point),PI/2.-e.heading.angle())
		var axis=base.slerp(aim,smoothstep(.22,.48,t))
		e.node.global_transform=Transform3D(axis,hand)
		if e.has("gather"):
			var gap=axis.inverse()*half_span
			e.node.set_instance_shader_parameter("palms",Vector4(gap.x,gap.y,gap.z,clampf((t-.04)/.39,.0,1.)))
		else:e.node.set_instance_shader_parameter("palms",Vector4.ZERO)
		e.lamp.light_energy=e.gain*strength*(1.59+1.66*exp(-62.*(t-.43)*(t-.43)))
	else:
		e.node.global_transform=Transform3D(base,root.origin)
	e.node.set_instance_shader_parameter("stage",Vector2(t,strength))

func advance(dt,strength):
	for j in range(jets.size()-1,-1,-1):
		var v=jets[j]
		var elapsed=_elapsed(v.clock)
		if strength<1.:
			elapsed=maxf(elapsed,v.get("end_time",elapsed)+dt)
			v.end_time=elapsed
		if elapsed>=v.clock.duration+.197 or strength<=.0:
			v.node.queue_free()
			jets.remove_at(j)
		else:_fly(v,elapsed,strength)
	for i in range(active.size()-1,-1,-1):
		var e=active[i]
		if e.has("gather") and strength>.0:
			var elapsed=_elapsed(e.gather)
			var f=minf(1.,elapsed/e.gather.duration)
			# Expire even if an interrupted cast never got its cancel call.
			var gone=!is_instance_valid(e.body) or e.body.is_queued_for_deletion()
			if e.cancel<.0 and (gone or strength<1. or elapsed>e.gather.duration+.22):
				e.cancel=.0
				e.frozen=f
			if e.cancel>=.0:
				e.cancel+=dt
				f=e.frozen
			if e.cancel<.174:
				_gather_pose(e,f,strength*(1.-smoothstep(.0,.174,e.cancel)))
				continue
			e.node.queue_free()
			active.remove_at(i)
			continue
		var speed=e.player.speed_scale if is_instance_valid(e.player) else 1.
		e.age+=dt*clampf(speed,.1,4.)
		var t=minf(1.,e.age/e.lifetime)
		var power=strength
		if e.has("yield_clock"):power*=1.-smoothstep(.0,.12,_elapsed(e.yield_clock))
		if t>=1. or power<=.0 or !is_instance_valid(e.body):
			e.node.queue_free()
			active.remove_at(i)
		else:pose(e,t,power*smoothstep(.0,.19,t)*(1.-smoothstep(.48,1.,t)))

# Replace the shower of small sphere meshes with two surfaces. One rotating
# opaque core, one transparent curling envelope and its shedding sparks.
func rock(fx,group,serial):
	var stone=MeshInstance3D.new()
	stone.mesh=boulder
	stone.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	group.add_child(stone)
	var jet=MeshInstance3D.new()
	jet.mesh=mesh
	jet.custom_aabb=AABB(Vector3(-2,-.54,-2),Vector3(4.,4.7,4.))
	jet.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	jet.material_override=mat
	group.add_child(jet)
	jet.set_instance_shader_parameter("tint",Vector4(1.,.181,.022,3.+serial%56))
	var lamp=fx.radiance(group,Color("ff6d2b"),3.73,.14,.0,1.23)
	lamp.visible=false

func rock_pose(group,t,serial):
	if group.get_child_count()<3:return
	var phase=serial%56
	group.get_child(0).set_instance_shader_parameter("stone",Vector2(t,phase))
	group.get_child(1).set_instance_shader_parameter("stage",Vector2(t,smoothstep(.0,.08,t)))
	var lamp=group.get_child(2)
	var warm=smoothstep(.69,.975,t)*(1.-smoothstep(.964,1.,t))
	lamp.visible=warm>.006
	lamp.light_energy=2.27*warm

func touchdown(fx,group,f):
	if group.get_child_count()<3:return
	# A grounded meteor loses its head immediately to the actual strike.
	# Its wake continues to fall and evaporate for a few frames.
	var jet=group.get_child(1)
	group.position=f.to
	jet.reparent(fx,true)
	var tail=fx.create_tween()
	tail.tween_method(func(t):jet.set_instance_shader_parameter("stage",Vector2(1.+t*.187,1.-smoothstep(.0,1.,t))),.0,1.,.218)
	tail.tween_callback(jet.queue_free)
