extends "res://ragdoll.gd"

# A fallen archer, carpenter or priest can be interrupted in any pose.
# Let the original solver lift the shoulders, plant a knee and establish
# the body's balance. Exchange the struck pose for a supported stance
# during that lift, instead of standing back up in a half-fired shot.
const Movement=preload("res://unit_motion.gd")
var variation_seed=0
var rest=""
var at=.0
var rate=1.
var slots=PackedInt32Array()
var correction:Array[Quaternion]=[]
var raw:Array[Quaternion]=[]
var hips_from=Vector3.ZERO
var hips_to=Vector3.ZERO
var weight0=.0
var parked=false
# Which track turns which bone is the same for everybody on this rig and clip.
static var maps={}

func _tracks(clip:Animation)->Array:
	var key=[clip.get_instance_id(),rig.get_bone_count(),bones]
	var found=maps.get(key)
	if found!=null:return found
	found=[]
	for i in clip.get_track_count():
		var path=clip.track_get_path(i)
		if !path.get_subname_count():continue
		var b=rig.find_bone(path.get_subname(0))
		if b<0:continue
		found.append([i,b,clip.track_get_type(i)])
	maps[key]=found
	return found

func landing_pose():
	if parked:return
	parked=true
	var label=Movement.IDLE_VARIANTS[posmod(actor.id+variation_seed,4)]
	if !actor.anim.has_animation(label):return
	var clip:Animation=actor.anim.get_animation(label)
	# Both feet are loaded in this part of the idle. Continue forward
	# from the very same sample when the animation player takes over.
	at=clip.length*(.554+.295*fposmod(actor.id*.61803399+variation_seed*.136,1.))
	rate=.847+.151*fposmod(actor.id*.41421356+variation_seed*.071,1.)
	rest=label
	hips_from=original[bones[0]].origin
	hips_to=hips_from
	for row in _tracks(clip):
		var i:int=row[0]
		var b:int=row[1]
		var type:int=row[2]
		if type==Animation.TYPE_POSITION_3D and b==bones[0]:
			hips_to=clip.position_track_interpolate(i,at)
		elif type==Animation.TYPE_ROTATION_3D:
			var start=original[b].basis.orthonormalized().get_rotation_quaternion()
			var finish=clip.rotation_track_interpolate(i,at).normalized()
			if absf(start.dot(finish))>.9999999:continue
			slots.append(b)
			correction.append((start.inverse()*finish).normalized())
	raw.resize(LIMBS.size())

func straighten(weight:float):
	if !parked:landing_pose()
	if rest=="":return
	# Preserve the solver output across renders. Blending repeated draws
	# into the previous draw instead makes standing speed depend on FPS.
	for k in LIMBS.size():raw[k]=rig.get_bone_pose_rotation(bones[LIMBS[k]])
	weight0=weight
	for j in slots.size():
		var b=slots[j]
		var q=rig.get_bone_pose_rotation(b)
		var offset=Quaternion.IDENTITY.slerp(correction[j],weight)
		rig.set_bone_pose_rotation(b,(q*offset).normalized())
	rig.set_bone_pose_position(bones[0],hips_from.lerp(hips_to,weight))

func restore_physical():
	if weight0<=.0:return
	for b in slots:rig.set_bone_pose_rotation(b,original[b].basis.orthonormalized().get_rotation_quaternion())
	for k in LIMBS.size():rig.set_bone_pose_rotation(bones[LIMBS[k]],raw[k])
	rig.set_bone_pose_position(bones[0],hips_from)
	weight0=.0

func render(alpha:float,sight=null):
	if !dirty or dropped or !is_instance_valid(node):return
	restore_physical()
	super.render(alpha,sight)
	if corpse or viewer or neutral or final_water or wet or blend<=.0:return
	var left=timeleft+STEP*2.*(1.-alpha)
	var weight=1.-smoothstep(.017,.451,left)
	if weight>.0:straighten(weight)

func dispose():
	var recover=!dropped and !corpse and !viewer and !neutral and !final_water and actor.hp>.0 and !actor.ship and is_instance_valid(node)
	if recover:landing_pose()
	super.dispose()
	if recover and rest!="":
		actor.anim.stop(true)
		actor.anim.play(rest,.0,rate)
		# The player applies it itself, later in this same frame.
		actor.anim.seek(at,false)

func snapshot():
	var data=super.snapshot()
	if weight0>.0:
		# Keep the raw joint turns and the one number needed to restore
		# their displayed offset. Older snapshots have no such offset.
		data.display.rotations=raw.duplicate()
		data.display.stand=weight0
	return data

func restore(data):
	super.restore(data)
	if data.get("display",{}).get("stand",.0)>.0:
		straighten(data.display.stand)
		rig.force_update_all_bone_transforms()
