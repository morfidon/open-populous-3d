extends "res://reaction.gd"

# A hit may land mid-action. Blend with the current animation, keep the
# actor's gameplay root untouched and preserve the last visible pose if a
# second hit takes this body into the physical fall solver.
var pivots=PackedInt32Array()
var displayed:Array[Quaternion]=[]
var position0=Vector3.ZERO
var pose_time=-1.
var loaded=false

# Longitudes converge. Apply just the difference in *displayed* heading
# at the hip. The actor root, navigation, current target and turn-rate
# budget remain in map space. All wrist and back sockets inherit this turn.
var course=-1.
# Waist, chest and thigh: how far the cloth is from the joint to the side, in
# front and behind, in the metres of the rig (wolf_gauge.gd measures it).
const COAT=[Vector3(.22,.25,.14),Vector3(.25,.21,.18),Vector3(.15,.24,.13)]
const LIP=.055          # the teeth close this far before it, the nose is longer
const WAG=4.5           # shakes a second, as in grey_wolf.gd
# How a body gives way to teeth in the waist, the chest or the thigh, in shares of
# the pull: hips after the wolf, back, breast and neck towards it (minus: away from
# it), and how far the knees give, in metres.
const GIVE=[[.95,-.62,.42,.75,.045],[.55,.34,.16,-.75,.03],[.70,.62,.50,.35,.055]]
var before=.0
var after=.0
var full_pose=false
var hips0=Quaternion.IDENTITY

# Teeth in the coat: pull and shake until `clutch_end`, then a stagger away.
var clutch_from=-1.
var clutch_end=-1.
var clutch_dir=Vector2.ZERO
var clutch_pull=.17
var clutch_shake=.0
var clutch_side=1.
var clutch_part=1
var bend0=Vector2.ZERO  # the pull of this moment, for the back, breast and neck
var wag0=.0
var tugged=Vector3.ZERO  # as it was drawn last
var carry=Vector3.ZERO   # what a second wolf takes over from the first
var bitten=-1.          # until when somebody asks for the points below
var shown=[Transform3D.IDENTITY,Transform3D.IDENTITY,Transform3D.IDENTITY,Transform3D.IDENTITY]
var shown_at=-1.

func clutch(away:Vector2,span:float):
	clutch_dir=away.normalized()
	carry=tugged if clutch_from>=.0 else Vector3.ZERO
	clutch_from=game.elapsed
	gripped=true
	clutch_end=clutch_from+span
	clutch_pull=.34
	clutch_shake=.0
	clutch_part=1
	clutch_side=1. if posmod(unit.id*79+game.tick_count,7)>=3 else -1.
	loaded=true
	fading=-1.
	active=true
	if !arena and game.crowd:game.crowd.touch(unit)

func tug(now:float)->Vector3:
	sag=.0
	bend0=Vector2.ZERO
	wag0=.0
	if clutch_from<.0:return Vector3.ZERO
	var t=now-clutch_from
	var over=now-clutch_end
	if over>.22:
		clutch_from=-1.
		tugged=Vector3.ZERO
		gripped=false
		return Vector3.ZERO
	if over>=.0 and clutch_side!=.0:
		super.impulse(clutch_dir,.34,clutch_side*.13,.56)
		clutch_side=.0
	# The weight comes on over several frames, and nobody is ever moved at once.
	var hold=smoothstep(.0,.21,t)*(1.-smoothstep(.0,.22,over))
	var wag=sin(TAU*WAG*t)*clutch_shake*hold
	var lean=-clutch_dir*clutch_pull*hold+clutch_dir.orthogonal()*wag*.35
	tugged=Vector3(lean.x,lean.y,wag*.7)+carry*(1.-smoothstep(.0,.2,t))
	var give=GIVE[clutch_part]
	bend0=Vector2(tugged.x,tugged.y)
	sag=give[4]*hold
	return Vector3(tugged.x*give[0],tugged.y*give[0],tugged.z)

# Hips, back, breast and neck each give in their own way: a body that is dragged by
# the waist bends round the teeth, one that has them in the thigh folds over them.
func fold(rig:Skeleton3D):
	if bend0.length_squared()<.00001:return
	var give=GIVE[clutch_part]
	var b:Vector2=bend0.rotated(unit.yaw)*free_torso()
	var way=Vector3(b.y,.0,-b.x)
	# The hips have leaned the back by their own share already.
	turn(rig,spine,way*(give[1]-give[0]*.664))
	turn(rig,chest,way*(give[2]-give[0]*.336))
	turn(rig,neck,way*(give[3]-give[0]*.1))

# Arms: a wolf tells every frame where its head is and how near the bite. One hand
# goes to its neck, the other is thrown out for balance, and both are out of the way
# before the head arrives.
var holds={}            # wolf -> [clock, head joint, mouth, radius, weight], in the world
var joints2=[]          # shoulder, elbow, wrist, left and right
func beware(id,head:Vector3,mouth:Vector3,radius:float,weight:float):
	holds[id]=[game.elapsed,head,mouth,radius,weight]
	active=true

func arms(rig:Skeleton3D):
	var best=null
	for id in holds.keys():
		if game.elapsed-holds[id][0]>.09:holds.erase(id)
		elif best==null or holds[id][4]>best[4]:best=holds[id]
	if best==null or joints2.size()!=2 or chest<0:return
	var w:float=best[4]
	if unit.get("spell_left",.0)>.0 or (unit.get("grip") and unit.grip.get("carried")):return
	w*=free_torso()
	if w<.004:return
	var inv:Transform3D=rig.global_transform.affine_inverse()
	var head:Vector3=inv*best[1]
	var mouth:Vector3=inv*best[2]
	var r:float=best[3]*inv.basis.get_scale().x
	var heart:Vector3=rig.get_bone_global_pose(chest).origin
	var d=Vector3(head.x-heart.x,.0,head.z-heart.z)
	if d.length_squared()<.0001:return
	d=d.normalized()
	var side=Vector3.UP.cross(d)
	var tops=[]
	for j in 2:tops.append(rig.get_bone_global_pose(joints2[j][0]).origin)
	var near:int=0 if (tops[0]-tops[1]).dot(d)>.0 else 1
	if absf((tops[0]-tops[1]).dot(d))<.09:near=posmod(unit.id,2)
	for j in 2:
		var top:Vector3=tops[j]
		var out:float=signf((top-tops[1-j]).dot(side))
		if out==.0:out=1.
		var elbow:Vector3=rig.get_bone_global_pose(joints2[j][1]).origin
		var wrist:Vector3=rig.get_bone_global_pose(joints2[j][2]).origin
		var a:float=top.distance_to(elbow)
		var c:float=elbow.distance_to(wrist)
		var goal:Vector3
		var pole:Vector3
		if j==near:
			goal=head.lerp(mouth,.12)+Vector3.UP*(r*1.45+.07)+side*(out*r*.55)
			pole=side*out*.8+Vector3.UP*.45-d*.2
		else:
			goal=top-d*(a+c)*.34+side*(out*(a+c)*.66)+Vector3.UP*(a+c)*.30
			pole=side*out*.3-Vector3.UP*.7-d*.4
		var far:Vector3=goal-top
		goal=top+far.limit_length((a+c)*.93)
		goal=wrist.lerp(goal,w)
		far=goal-top
		var l=clampf(far.length(),absf(a-c)*1.05+.001,(a+c)*.985)
		var line=far.normalized()
		pole=(elbow-top).normalized().lerp(pole.normalized(),w)
		pole=(pole-line*pole.dot(line)).normalized()
		var along=(a*a-c*c+l*l)/(2.*l)
		var knee=top+line*along+pole*sqrt(maxf(.0,a*a-along*along))
		var hand=top+line*l
		var upper=(Quaternion(top.direction_to(elbow),top.direction_to(knee))*rig.get_bone_global_pose(joints2[j][0]).basis.orthonormalized().get_rotation_quaternion()).normalized()
		var lower=(Quaternion(elbow.direction_to(wrist),knee.direction_to(hand))*rig.get_bone_global_pose(joints2[j][1]).basis.orthonormalized().get_rotation_quaternion()).normalized()
		orient(rig,joints2[j][0],upper)
		orient(rig,joints2[j][1],lower)

# The wolf is drawn before this body is. It asks how the body will stand in this
# very frame, so that the teeth close on the cloth and not where it was one frame
# ago. The answer is kept and used again when the engine bends the skeleton.
var ready_at=-1.
var ready_pose=[]
func foresee(rig:Skeleton3D):
	var now:float=game.elapsed+clampf(game.step_bank,.0,.0249)
	if ready_at==now or clutch_from<.0 or !active:return
	var kept=[rig.get_bone_pose_position(hips),rig.get_bone_pose_rotation(hips)]
	for bone in pivots:kept.append(rig.get_bone_pose_rotation(bone))
	_react(rig,now,.0)
	if active:
		ready_at=now
		ready_pose=[rig.get_bone_pose_position(hips),rig.get_bone_pose_rotation(hips)]
		for bone in pivots:ready_pose.append(rig.get_bone_pose_rotation(bone))
	_put(rig,kept)

func _put(rig,pose):
	rig.set_bone_pose_position(hips,pose[0])
	rig.set_bone_pose_rotation(hips,pose[1])
	for i in pivots.size():rig.set_bone_pose_rotation(pivots[i],pose[i+2])

# The joints a wolf bites at, as they are drawn.
func joints(rig:Skeleton3D):
	var out=[rig.get_bone_global_pose(spine),rig.get_bone_global_pose(chest)]
	for limb in legs:
		var thigh=rig.get_bone_global_pose(limb[0])
		thigh.origin=thigh.origin.lerp(rig.get_bone_global_pose(limb[1]).origin,.35)
		out.append(thigh)
	return out

# With `held` the point stays on the same patch of cloth, however the body leans,
# until this body has turned it away from the wolf: then the answer is null.
var patch={}
func coat(from:Vector3,part:int,id=0,held=false):
	var rig=get_skeleton()
	if !rig or spine<0 or chest<0 or legs.size()!=2:return game.world.spot(unit.p,.3)
	bitten=game.elapsed+1.5
	foresee(rig)
	var at=shown if active and game.elapsed-shown_at<.06 else joints(rig)
	var frame=rig.global_transform
	var eye=frame.affine_inverse()*from
	var k0=0
	if held and patch.has(id):
		var bone=at[patch[id][0]]
		var point=bone*patch[id][1]
		var line=Vector2(point.x-bone.origin.x,point.z-bone.origin.z)
		var off=line.angle_to(Vector2(eye.x-bone.origin.x,eye.z-bone.origin.z))
		if absf(off)>1.15:
			# He has turned that side away: the teeth slip round the cloth with him.
			line=line.rotated(off-1.15*signf(off))
			point=Vector3(bone.origin.x+line.x,point.y,bone.origin.z+line.y)
			patch[id][1]=bone.affine_inverse()*point
		return frame*point
	if part==2:
		k0=2 if eye.distance_squared_to(at[2].origin)<eye.distance_squared_to(at[3].origin) else 3
		# In a wide stride or a deep stance the thigh lies across: then the waist.
		var limb=legs[k0-2]
		var bone0=rig.get_bone_global_pose(limb[0]).origin.direction_to(rig.get_bone_global_pose(limb[1]).origin)
		if -bone0.y<.9:part=0
	var k:int=k0 if part==2 else part
	var wide=COAT[part]
	var o:Vector3=at[k].origin
	var dir=Vector2(eye.x-o.x,eye.z-o.z).normalized()
	var r=1./sqrt(pow(dir.x/wide.x,2.)+pow(dir.y/(wide.y if dir.y>.0 else wide.z),2.))+LIP
	var place=o+Vector3(dir.x*r,.0,dir.y*r)
	patch[id]=[k,at[k].affine_inverse()*place]
	return frame*place

func course_angle(now:float)->float:
	if course<.0:return .0
	var age=now-course
	return lerpf(before,after,clampf(age/.025,.0,1.))*(1.-smoothstep(.028,.149,age))

func steer(angle:float,dt:float):
	var now:float=game.elapsed
	before=course_angle(now)
	after=move_toward(before,angle,dt*6.32)
	course=now
	active=true
	if !arena and game.crowd:game.crowd.touch(unit)

func align_body(rig:Skeleton3D,angle:float):
	var rotation=Quaternion(Vector3.UP,angle)
	var parent=rig.get_bone_parent(hips)
	if parent>=0:
		var frame=rig.get_bone_global_pose(parent).basis.orthonormalized().get_rotation_quaternion()
		rotation=(frame.inverse()*rotation*frame).normalized()
	rig.set_bone_pose_rotation(hips,(rotation*rig.get_bone_pose_rotation(hips)).normalized())
	rig.set_bone_pose_position(hips,rotation*rig.get_bone_pose_position(hips))

func bind(g,u,rig):
	super.bind(g,u,rig)
	for bone in [spine,chest,neck,left,right]:
		if bone>=0:pivots.append(bone)
	for tip in ["Left","Right"]:
		var joint=[]
		for part in ["Arm","ForeArm","Hand"]:joint.append(rig.find_bone("mixamorig_"+tip+part))
		if -1 not in joint:
			joints2.append(joint)
			pivots.append(joint[1])
	if joints2.size()!=2:joints2.clear()
	for limb in legs:
		for bone in limb:pivots.append(bone)
	displayed.resize(pivots.size())

func quiet():
	pose_time=-1.
	loaded=false
	course=-1.
	full_pose=false
	clutch_from=-1.
	gripped=false
	patch.clear()
	holds.clear()
	ready_at=-1.
	sag=.0
	super.quiet()

func impulse(direction:Vector2,bend:float,twist:float,span:float):
	if !arena and game.crowd:game.crowd.touch(unit)
	# A simultaneous volley is a single shove. Combining only this tick's
	# hits leaves room for the previous recoil to run smoothly to rest.
	if !pulses.is_empty() and pulses.back()[0]==game.elapsed:
		var old=pulses.back()
		old[1]=(old[1]+direction.normalized()*bend).limit_length(.47)
		old[2]=clampf(old[2]+twist,-.268,.268)
		old[3]=maxf(old[3],span)
		return
	super.impulse(direction,bend,twist,span)

func brace(direction:Vector2,bend:float,twist:float,span:float):
	loaded=true
	impulse(direction,bend,twist,span)

func free_torso()->float:
	# The worker's separate contact timer is not an attack wind-up. Protect
	# both measured tool times while the head can still acknowledge a hit.
	if unit.attack_style=="hand" and unit.cast>.0 and unit.anim.current_animation=="hew":
		var t:float=.86-unit.cast
		return 1.-smoothstep(.325,.429,t)+smoothstep(.54,.657,t)
	return super.free_torso()

func _process_modification_with_delta(delta:float):
	pose_time=-1.
	if !active or !is_instance_valid(game):return
	if unit.ragdoll or unit.hp<=.0:
		quiet()
		return
	var rig=get_skeleton()
	if !rig or hips<0:return
	var now:float=game.elapsed+clampf(game.step_bank,.0,.0249)
	if ready_at==now:_put(rig,ready_pose)
	else:_react(rig,now+(game.final_t if game.state in ["won","lost"] else .0),delta)
	if !holds.is_empty():arms(rig)
	if !active:
		loaded=false
		return
	position0=rig.get_bone_pose_position(hips)
	hips0=rig.get_bone_pose_rotation(hips)
	if full_pose:
		for i in pivots.size():displayed[i]=rig.get_bone_pose_rotation(pivots[i])
	pose_time=game.elapsed

func _react(rig:Skeleton3D,now:float,delta:float):
	var steering=course>=.0 and now-course<.149
	var angle=course_angle(now) if steering else .0
	if absf(angle)>.00001:align_body(rig,angle)
	if !pulses.is_empty() or now-step_last<.19 or clutch_from>=.0:
		super._process_modification_with_delta(delta)
		if clutch_from>=.0:fold(rig)
		full_pose=active
	else:
		last_bend=.0
		full_pose=false
	if !holds.is_empty():full_pose=true
	active=full_pose or steering
	if !active:
		loaded=false
		return
	# Bring the free forequarter toward the blow, keeping the carrying wrist
	# on its existing socket. An archer never shields with the drawing hand
	# while the bow is nocked. Never disturb a work stroke or an invocation.
	if loaded and holds.is_empty() and (!pulses.is_empty() or clutch_from>=.0) and unit.cast<=.0 and unit.get("spell_left",.0)<=.0:
		var raised=last_bend
		match unit.attack_style:
			"archer":turn(rig,right,Vector3(-.62,.21,-.19)*raised)
			"mender":turn(rig,left,Vector3(-.78,-.19,.16)*raised)
			"hand":turn(rig,left,Vector3(-.48,-.17,.54)*raised)
			"navigator":
				turn(rig,left,Vector3(-.39,.31,.17)*raised)
				turn(rig,right,Vector3(-.47,-.24,-.14)*raised)
	elif pulses.is_empty() and clutch_from<.0:loaded=false
	if bitten>game.elapsed+1.2 and spine>=0 and chest>=0 and legs.size()==2:
		shown=joints(rig)
		shown_at=game.elapsed

func yield_to_fall():
	# SkeletonModifier3D restores the animation's underlying keys after
	# posing. Hand the actual drawn joint transforms, not that background
	# animation, to the solver. Never rewind a paused or replaced actor.
	if active and pose_time>=.0 and game.elapsed-pose_time<=.102 and !unit.ship and !unit.garrison:
		var rig=get_skeleton()
		if rig:
			rig.set_bone_pose_position(hips,position0)
			rig.set_bone_pose_rotation(hips,hips0)
			if full_pose:
				for i in pivots.size():rig.set_bone_pose_rotation(pivots[i],displayed[i])
	quiet()
