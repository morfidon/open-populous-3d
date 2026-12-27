extends SkeletonModifier3D

# Additive reactions live on the rendered skeleton. The locomotion root,
# hitbox, current action, reload and navigation path never move with them.
var game
var unit
var arena=false
var legs=[]
var direct_legs:=false
var hips=-1
var spine=-1
var chest=-1
var neck=-1
var left=-1
var right=-1
var pulses=[]
var fading=-1.
var applied=0
var last_bend=.0
var gripped=false       # something has hold of this body, see tug()
var sag:float=.0            # how far the knees give way under it, in metres
var step_phase=.0
var step_last=-1.
var step_vector=Vector2.ZERO

func balance(motion:Vector2,dt:float):
	if game.elapsed-step_last>.18:step_phase=.0
	step_phase+=motion.length()*(9.6 if unit.hero else 14.5)
	step_vector=step_vector.lerp(motion/maxf(dt,.001),.46)
	step_last=game.elapsed
	active=true
	if game.crowd:game.crowd.touch(unit)

func bind(g,u,rig):
	game=g
	unit=u
	active=false
	hips=rig.find_bone("mixamorig_Hips")
	for side in ["Left","Right"]:
		var joint=[]
		for tip in ["UpLeg","Leg","Foot"]:joint.append(rig.find_bone("mixamorig_"+side+tip))
		if -1 not in joint:legs.append(joint)
	# Recognise the actual, unscaled hip-knee-ankle chains. Rigs with
	# helper joints or scaled limbs still use the per-bone solver.
	direct_legs=hips>=0 and legs.size()==2
	for chain in legs:
		var parent:int=hips
		for bone:int in chain:
			if rig.get_bone_parent(bone)!=parent or !rig.get_bone_rest(bone).basis.get_scale().is_equal_approx(Vector3.ONE):
				direct_legs=false
			parent=bone
	spine=rig.find_bone("mixamorig_Spine")
	chest=rig.find_bone("mixamorig_Spine2")
	neck=rig.find_bone("mixamorig_Neck")
	left=rig.find_bone("mixamorig_LeftArm")
	right=rig.find_bone("mixamorig_RightArm")
	rig.add_child(self)

func quiet():
	pulses.clear()
	step_last=-1.
	last_bend=.0
	active=false

func impulse(direction:Vector2,bend:float,twist:float,span:float):
	if pulses.size()>=4:pulses.pop_front()
	pulses.append([game.elapsed,direction.normalized()*bend,twist,span])
	fading=-1.
	active=true

static func curve(t:float)->float:
	if t<.237:return smoothstep(.0,.237,t)
	if t<.689:return 1.-1.149*smoothstep(.237,.689,t)
	return -.149*(1.-smoothstep(.689,1.,t))

func turn(rig:Skeleton3D,bone:int,angles:Vector3):
	if bone<0:return
	var parent:=rig.get_bone_parent(bone)
	var ref:=rig.get_bone_global_pose(parent).basis.orthonormalized().get_rotation_quaternion()
	var delta:=Quaternion.from_euler(angles)
	rig.set_bone_pose_rotation(bone,(ref.inverse()*delta*ref*rig.get_bone_pose_rotation(bone)).normalized())


func orient(rig:Skeleton3D,bone:int,goal:Quaternion):
	var parent:=rig.get_bone_parent(bone)
	var ref:=rig.get_bone_global_pose(parent).basis.orthonormalized().get_rotation_quaternion()
	rig.set_bone_pose_rotation(bone,(ref.inverse()*goal).normalized())

# Move the centre of mass, then solve the two knee hinges to the ankle
# locations from the current clip. Keep boot orientation and limb length.
func brace_legs(rig:Skeleton3D,swing:Vector2,weight_shift:=.0):
	# Arena ranks have an independently interpolated march. Restrict
	# their recoil to the spine and head and leave both feet on the clip.
	if arena:return
	if hips<0 or legs.size()!=2 or (swing.length_squared()<.000001 and weight_shift<=.0):return
	if unit.ragdoll or unit.air>.0 or unit.ship or unit.garrison:return
	var weight:=.353 if unit.moving else 1.
	var shift:=Vector3(swing.x,.0,swing.y)*(.365*weight)
	var dip:=swing.length()*.158*weight+weight_shift*.063+sag*weight
	var base=[]
	var local_step:=Vector2.ZERO
	if weight_shift>.0:local_step=step_vector.normalized().rotated(unit.yaw)
	for limb in legs:
		var hip:=rig.get_bone_global_pose(limb[0])
		var knee:=rig.get_bone_global_pose(limb[1])
		var foot:=rig.get_bone_global_pose(limb[2])
		if weight_shift>.0:
			# The support leg sweeps backwards at the same speed as the
			# displacement. Lift the other knee during its return swing.
			var phase:float=step_phase+PI*base.size()
			var extent:=.209*weight_shift
			foot.origin+=Vector3(local_step.x*sin(phase),.37*maxf(.0,cos(phase)),local_step.y*sin(phase))*extent
		var a:=hip.origin.distance_to(knee.origin)
		var b:=knee.origin.distance_to(foot.origin)
		var target:=hip.origin+shift-foot.origin
		var budget:float=(a+b)*(a+b)-target.x*target.x-target.z*target.z
		if budget<=.003 or target.y<.03:return
		dip=maxf(dip,target.y-sqrt(budget)+.00003)
		base.append([hip,knee,foot,a,b])
	shift.y=-dip
	var local:=shift
	var root:=rig.get_bone_parent(hips)
	if root>=0:local=rig.get_bone_global_pose(root).basis.inverse()*shift
	var pelvis_inverse:=Quaternion.IDENTITY
	if direct_legs:pelvis_inverse=rig.get_bone_global_pose(hips).basis.orthonormalized().get_rotation_quaternion().inverse()
	rig.set_bone_pose_position(hips,rig.get_bone_pose_position(hips)+local)
	for j in 2:
		var limb=legs[j]
		var hip:Transform3D=base[j][0]
		var knee:Transform3D=base[j][1]
		var foot:Transform3D=base[j][2]
		var a:float=base[j][3]
		var b:float=base[j][4]
		var top:=hip.origin+shift
		var anchor:=foot.origin-top
		var line:=anchor.normalized()
		var span:=clampf(anchor.length(),absf(a-b)+.00001,a+b)
		var axial:float=(a*a-b*b+span*span)/(2.*span)
		var radial:=sqrt(maxf(.0,a*a-axial*axial))
		var thigh:=knee.origin-hip.origin
		var shin:=foot.origin-knee.origin
		var initial:=hip.origin.direction_to(foot.origin)
		var driver:=thigh-initial*thigh.dot(initial)
		var travel:=minf(.109,shift.length()*.86)
		driver+=Vector3(.158 if j==0 else -.158,.0,1.)*travel
		driver=(driver-line*driver.dot(line)).normalized()
		var bend:=top+line*axial+driver*radial
		var thigh_rot:=Quaternion(thigh.normalized(),top.direction_to(bend))
		var shin_rot:=Quaternion(shin.normalized(),bend.direction_to(foot.origin))
		var upper:=thigh_rot*hip.basis.orthonormalized().get_rotation_quaternion()
		var lower:=shin_rot*knee.basis.orthonormalized().get_rotation_quaternion()
		var boot:=foot.basis.orthonormalized().get_rotation_quaternion()
		if direct_legs:
			# Each solved world rotation is already the parent frame for
			# the next joint. Reading it back would re-evaluate the rig
			# after each write, once per hinge on every reacting fighter.
			rig.set_bone_pose_rotation(limb[0],(pelvis_inverse*upper).normalized())
			rig.set_bone_pose_rotation(limb[1],(upper.inverse()*lower).normalized())
			rig.set_bone_pose_rotation(limb[2],(lower.inverse()*boot).normalized())
		else:
			orient(rig,limb[0],upper)
			orient(rig,limb[1],lower)
			orient(rig,limb[2],boot)

# Keep the nock and spell hand on their exact analytic release point.
# The head can still react during that fraction of a second.
func free_torso()->float:
	if arena:
		if unit.windup>.0:return smoothstep(.025,.14,unit.windup)
		if unit.anim.current_animation.begins_with("loose"):
			return smoothstep(.576,.648,unit.anim.current_animation_position)
		return 1.
	if unit.cast<=.0:return 1.
	if unit.delay>.0:return smoothstep(.025,.14,unit.delay)
	var strike=.47 if unit.attack_style=="guardian" else (.363 if unit.attack_style=="archer" else .535)
	return smoothstep(.004,.097,strike-unit.cast)

# Something that has hold of this body: lean and twist. Nothing here.
func tug(_now:float)->Vector3:
	return Vector3.ZERO

func _process_modification_with_delta(_dt:float):
	if !active or !is_instance_valid(game):return
	var rig=get_skeleton()
	if !rig:return
	var now:float=game.elapsed+clampf(game.step_bank,.0,.0249)
	if game.state=="won" or game.state=="lost":now+=game.final_t
	if arena:
		if unit.down>.0 or !game.basin.active or !unit.anim.active:
			quiet()
			return
	else:
		if game.bodies.active.has(unit.id):pulses.clear()
		if fading<.0 and (unit.hp<=0 or unit.ship or unit.garrison or unit.debark>0. or unit.air>.0 or unit.drown>.0 or unit.ragdoll or unit.home_phase):fading=now
	var fade:=1. if fading<.0 else 1.-smoothstep(.0,.107,now-fading)
	if fade<=.0:pulses.clear()
	var body:=Vector2.ZERO
	var head:=Vector2.ZERO
	var twist:=.0
	for i in range(pulses.size()-1,-1,-1):
		var hit=pulses[i]
		var phase:float=(now-hit[0])/hit[3]
		if phase>=1.099:
			pulses.remove_at(i)
			continue
		var force:=curve(phase)*fade
		body+=hit[1]*force
		head+=hit[1]*(curve(phase-.091)*fade)
		twist+=hit[2]*force
	var held:=tug(now)*fade
	body+=Vector2(held.x,held.y)
	head+=Vector2(held.x,held.y)*.6
	twist+=held.z
	var transfer=.0
	if !arena and step_last>=.0 and !unit.moving and fade>.0:
		transfer=clampf(step_vector.length()/.81,.0,1.)*(1.-smoothstep(.028,.181,now-step_last))*fade
		body+=step_vector.normalized()*(transfer*.138)
		twist+=sin(step_phase)*transfer*.083
	if pulses.is_empty() and transfer<=.0 and !gripped:
		last_bend=.0
		active=false
		return
	var permit:=free_torso()
	body=body.rotated(unit.yaw).limit_length(.441)*permit
	head=head.rotated(unit.yaw).limit_length(.504)
	twist=clampf(twist,-.258,.258)
	var swing:=Vector3(body.y,twist*permit,-body.x)
	var lag:=Vector3(head.y,twist,-head.x)
	brace_legs(rig,body,transfer*permit)
	turn(rig,spine,swing*.664)
	turn(rig,chest,swing*.336)
	turn(rig,neck,lag*.576-swing*.249)
	if !arena and unit.attack_style=="guardian" and unit.cast<=.0:
		# Elbows come in to guard the side that took the blow.
		var brace:=swing.length()
		turn(rig,left,Vector3(-brace*.63,.108*brace,maxf(.0,body.x)*.83))
		turn(rig,right,Vector3(-brace*.63,-.108*brace,minf(.0,body.x)*.83))
	applied+=1
	last_bend=swing.length()
