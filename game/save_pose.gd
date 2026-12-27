extends RefCounted

const Rig=preload("res://ragdoll.gd")

# A clip and time alone reproduce the destination of a cross-fade. Preserve
# the actual joint pose, then ease out the residual over the live player.
# The transient visual layer never issues another movement or animation.
static func active(u):
	if u.ragdoll:return false
	if u.role=="mender" and u.anim.current_animation=="renew":return true
	if u.get("egress") is Dictionary and !u.egress.is_empty():return true
	return u.ship or u.get("debark",.0)>.0 or u.garrison or u.reserved_watch

static func capture(model):
	var rig=model.find_children("*","Skeleton3D",true,false)[0]
	var result=[]
	for i in rig.get_bone_count():result.append(rig.get_bone_pose(i))
	return result

static func valid(values):
	if !(values is Array) or values.size()<1 or values.size()>512:return false
	for pose in values:
		if !Rig.valid_frame(pose) or pose.origin.length_squared()>4096.:return false
		var scale0=pose.basis.get_scale()
		if scale0[scale0.min_axis_index()]<=.00001 or scale0[scale0.max_axis_index()]>32.:return false
	return true

static func resume(u):
	var poses=u._bones
	u.erase("_bones")
	if !active(u):return
	blend(u.model,u,poses)

static func blend(model,u,poses):
	var rig=model.find_children("*","Skeleton3D",true,false)[0]
	if poses.size()!=rig.get_bone_count():return
	var changed=[]
	for i in poses.size():
		var a=poses[i]
		var b=rig.get_bone_pose(i)
		if a.basis.get_rotation_quaternion().angle_to(b.basis.get_rotation_quaternion())<.001 and a.origin.distance_squared_to(b.origin)<.00000001:continue
		rig.set_bone_pose(i,a)
		changed.append(i)
	if changed.is_empty():return
	var tween=model.create_tween()
	tween.tween_method(fade.bind(u,rig,poses,changed),.0,1.,.30/maxf(.25,absf(u.anim.speed_scale)))

static func fade(weight,u,rig,poses,changed):
	if !is_instance_valid(rig) or !u.anim.active or !u.anim.is_playing() or u.get("ragdoll",false) or u.get("hp",1.)<=0.:return
	var t=smoothstep(.0,1.,weight)
	for i in changed:
		rig.set_bone_pose(i,poses[i].interpolate_with(rig.get_bone_pose(i),t))
