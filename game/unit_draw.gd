extends RefCounted

# A downward line of fire sends the bottom limb of a longbow back
# through the standing leg. Step out to one side, then lower the sight.
# Preserve the hand and string endpoints at full draw and release. This
# is another animation on the same player, so interruption, climbing and
# save/load use exactly the ordinary transitions. No work during playback.
const JOINTS=[
	"Hips","Spine","Head",
	"LeftUpLeg","LeftLeg","LeftFoot","RightUpLeg","RightLeg","RightFoot",
	"LeftArm","LeftForeArm","LeftHand","RightArm","RightForeArm","RightHand"
]
const CHEST=[
	"Spine","Spine1","Spine2","Neck","Head",
	"LeftShoulder","LeftArm","LeftForeArm","LeftHand",
	"RightShoulder","RightArm","RightForeArm","RightHand"
]
const GRIP=Vector3(.0,.109,.0)
const OFFSET=Vector3(.311,-.096,.019)
const LIFT=Vector3(.0,.198,.209)

static func shape(s,clip:Animation,tracks:Dictionary,at:float)->Array:
	var world:Array=s.fixed.duplicate()
	for name in CHEST:
		var i:int=s.bone[name]
		var q:Quaternion=s.bases[i]
		if tracks.has(name):q=clip.rotation_track_interpolate(tracks[name],at).normalized()
		world[i]=world[s.parents[i]]*Transform3D(Basis(q),s.initial[i])
	return world

# One boot is always loaded. Plant the second foot before transferring
# the whole weight, reverse the steps on return and keep both soles level.
static func leg(s,out:Dictionary,side:String,t:float,weight:float,pivot:Transform3D):
	var left=side=="Left"
	var leg0=side+"UpLeg"
	var leg1=side+"Leg"
	var leg2=side+"Foot"
	var i:int=s.bone[leg0]
	var j:int=s.bone[leg1]
	var k:int=s.bone[leg2]
	var hip:Vector3=s.fixed[i].origin
	var ankle:Vector3=s.fixed[k].origin
	var knee:Vector3=s.fixed[j].origin
	var rest=(knee-hip).slide(hip.direction_to(ankle)).normalized()
	var start=pivot*hip
	var foot=ankle
	var progress:float
	if left:
		progress=smoothstep(.0,.114,t)*(1.-smoothstep(.823,.946,t))
		foot+=Vector3(.139,.0,.176)*progress
	else:
		progress=smoothstep(.114,.242,t)*(1.-smoothstep(.691,.823,t))
		foot+=Vector3(.329,.0,-.168)*progress
	foot.y+=.24*progress*(1.-progress)
	var line=start.direction_to(foot)
	var a:float=s.lengths[j]
	var b:float=s.lengths[k]
	var span=clampf(start.distance_to(foot),absf(a-b)+.009,a+b-.001)
	var x=(a*a-b*b+span*span)/(2.*span)
	var pole=rest.lerp(Vector3(-.03 if left else -.078,.0,1.),weight)
	var bend=line*x+pole.slide(line).normalized()*sqrt(maxf(.0,a*a-x*x))
	var base0:Quaternion=(pivot.basis*s.fixed[s.parents[i]].basis).get_rotation_quaternion()
	var upper:Quaternion=s.rotated(base0*s.bases[i],bend)
	var lower:Quaternion=s.rotated(upper*s.bases[j],line*span-bend)
	out[leg0]=(base0.inverse()*upper).normalized()
	out[leg1]=(upper.inverse()*lower).normalized()
	out[leg2]=(lower.inverse()*s.fixed[k].basis.get_rotation_quaternion()).normalized()

static func arm(s,out:Dictionary,side:String,t:float,world:Array,turn:Transform3D):
	var first=side+"Arm"
	var middle=side+"ForeArm"
	var last=side+"Hand"
	var i:int=s.bone[first]
	var j:int=s.bone[middle]
	var k:int=s.bone[last]
	var shoulder:Vector3=s.fixed[i].origin
	var elbow:Vector3=s.fixed[j].origin
	var wrist:Vector3=s.fixed[k].origin
	var rest=(elbow-shoulder).slide(shoulder.direction_to(wrist)).normalized()
	var base0:Quaternion=(turn.basis*world[s.parents[i]].basis).get_rotation_quaternion()
	var start:Vector3=turn*world[i].origin
	var end:Vector3=world[k]*GRIP
	var pole:Vector3
	if side=="Left":
		var sweep=smoothstep(.005,.092,t)*(1.-smoothstep(.196,.29,t))+smoothstep(.683,.776,t)*(1.-smoothstep(.861,.922,t))
		end+=LIFT*sweep
		end.x-=.215*sweep*smoothstep(.064,.139,t)
		pole=Vector3(.84,-.81,-.43)
	else:
		# Reach around the shoulder rather than taking the nock directly
		# through the chest on the way out of the quiver.
		var gather=smoothstep(.0,.145,t)
		var lower:Vector3=s.fixed[k]*GRIP-shoulder
		var draw=lower.lerp(Vector3(-.283,.253,-.03),gather)+Vector3(-.243,.0,.221)*sin(gather*PI)
		end=(start+draw).lerp(end,smoothstep(.14,.308,t))
		end=end.lerp(start+lower,smoothstep(.697,.919,t))
		pole=Vector3(-.43,-.241,-1.)
	var line=start.direction_to(end)
	var a:float=s.lengths[j]
	var b:float=s.lengths[k]+GRIP.y
	# Soften the last few millimeters before full extension. The wrist
	# stays aligned with the leading forearm all the way to the socket.
	var slack=a+b-.004
	var span=maxf(absf(a-b)+.003,slack-log(1.+exp((slack-start.distance_to(end))*130.))/130.)
	var x=(a*a-b*b+span*span)/(2.*span)
	pole=rest.lerp(pole,smoothstep(.0,.092,t)*(1.-smoothstep(.838,.952,t)))
	var bend=line*x+pole.slide(line).normalized()*sqrt(maxf(.0,a*a-x*x))
	var upper:Quaternion=s.rotated(s.fixed[i].basis.get_rotation_quaternion(),bend)
	var fore:Quaternion=s.rotated(upper*s.bases[j],line*span-bend)
	var palm:Quaternion=s.rotated(fore*s.bases[k],line*span-bend)
	var fade=smoothstep(.0,.038,t)*(1.-smoothstep(.918,.952,t))
	for joint in [[first,i,base0,upper],[middle,j,upper,fore],[last,k,fore,palm]]:
		var parent:int=s.parents[joint[1]]
		var reference:Quaternion=(world[parent].basis.inverse()*world[joint[1]].basis).get_rotation_quaternion()
		var value:Quaternion=(joint[2].inverse()*joint[3]).normalized()
		out[joint[0]]=reference.slerp(value,fade).normalized()

static func pose(s,source:Animation,tracks:Dictionary,t:float)->Dictionary:
	var world=shape(s,source,tracks,t)
	var hips:int=s.bone.Hips
	var spine:int=s.bone.Spine
	var head:int=s.bone.Head
	var parent:int=s.parents[hips]
	var ref:Basis=world[parent].basis if parent>=0 else Basis.IDENTITY
	var qty=smoothstep(.021,.263,t)*(1.-smoothstep(.669,.938,t))
	var base0=Basis(Vector3.UP,-.859*qty)
	var aim=Basis(Vector3.RIGHT,.216*qty)*Basis(Vector3.BACK,.437*qty)*Basis(Vector3.UP,-.511*qty)
	var origin:Vector3=world[hips].origin
	var pivot=Transform3D(base0,origin+OFFSET*qty-base0*origin)
	var waist:Vector3=world[spine].origin
	var turn=Transform3D(aim,pivot*waist-aim*waist)
	var out={}
	out.position=s.initial[hips]+ref.inverse()*(OFFSET*qty)
	out.Hips=(ref.inverse()*base0*world[hips].basis).get_rotation_quaternion()
	out.Spine=((base0*world[hips].basis).inverse()*aim*world[spine].basis).get_rotation_quaternion()
	out.Head=((aim*world[s.parents[head]].basis).inverse()*world[head].basis).get_rotation_quaternion()
	for side in ["Left","Right"]:
		leg(s,out,side,t,qty,pivot)
		arm(s,out,side,t,world,turn)
	return out

# Ease the elbow through the rapid change of plane between the quiver
# and string. Leave both hands on their exact targets around release.
static func ease_arm(keys:Array,times:PackedFloat32Array):
	for pass0 in 13:
		var old=keys.duplicate()
		for j in range(1,keys.size()-1):
			var t=times[j]
			if t>=.46 and t<=.601:continue
			var weight=.74*(1.-smoothstep(.292,.46,t)+smoothstep(.601,.72,t))
			var ratio=inverse_lerp(times[j-1],times[j+1],t)
			keys[j]=old[j].slerp(old[j-1].slerp(old[j+1],ratio),weight).normalized()

static func bake(s,source:Animation,tracks:Dictionary)->Animation:
	if !tracks.has_all(JOINTS) or !s.bone.has_all(CHEST):return null
	var root=-1
	for t in source.get_track_count():
		if source.track_get_type(t)==Animation.TYPE_POSITION_3D and String(source.track_get_path(t)).ends_with("Hips"):
			root=t
			break
	if root<0:return null
	var times=PackedFloat32Array([.114,.242,.315,.54,.552,.575,.617,.691,.823])
	for j in 57:times.append(source.length*j/56.)
	times.sort()
	var result:Animation=source.duplicate()
	var poses=[]
	for at in times:poses.append(pose(s,source,tracks,at))
	for i in range(result.track_get_key_count(root)-1,-1,-1):result.track_remove_key(root,i)
	for j in times.size():result.position_track_insert_key(root,times[j],poses[j].position)
	for name in JOINTS:
		var channel:int=tracks[name]
		var keys=[]
		for row in poses:keys.append(row[name])
		if name.ends_with("Arm") or name.ends_with("Hand"):ease_arm(keys,times)
		for j in range(result.track_get_key_count(channel)-1,-1,-1):result.track_remove_key(channel,j)
		for j in times.size():result.rotation_track_insert_key(channel,times[j],keys[j])
	return result
