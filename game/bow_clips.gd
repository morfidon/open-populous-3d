extends RefCounted

# Bake a two-bone solution against the actual supplied skeleton. The track
# elbows and knees fold without stretching. Only the pelvis translates.
const BINS=[-.44,-.15,.095,.33,.57,.84,1.08,-.682,-.912,-1.132]
const WHEN=[.0,.085,.178,.262,.315,.421,.504,.552,.572,.617,.718,.839,.952]
const DRAW=[.0,.0,.0,.0,.04,.57,.976,1.,1.,.89,.52,.163,.0]
const YAW=[.0,-.076,-.286,-.549,-.642,-.922,-1.14,-1.15,-1.15,-1.16,-.977,-.423,.0]
const LIFT=[.0,.27,.68,.94,1.,1.,1.,1.,1.,1.,.88,.41,.0]
const WEIGHT=[.0,.25,.73,.975,1.,1.,1.,1.,1.,1.,.88,.39,.0]
# Contact is 0.400 s for both hands. The feet accept the weight first.
const JAB=[.0,.09,.04,-.05,.31,1.,.959,.66,.28,.13,.08,.028,.0]
const TWIST=[.0,-.076,-.206,-.267,.067,.548,.585,.479,.173,-.053,-.064,-.021,.0]
const SHIFT=[.0,-.04,-.08,-.053,.052,.154,.155,.145,.082,.054,.021,.0,.0]
const DIP=[.0,.052,.112,.127,.089,.059,.067,.104,.125,.11,.08,.026,.0]
const PLANT=[.0,.09,.37,.75,1.,1.,1.,1.,1.,.93,.53,.15,.0]
const LIFT_FOOT=[.0,.036,.095,.064,.0,.0,.0,.0,.0,.036,.072,.036,.0]
const HOOK=[.0,.03,.27,.66,1.,.24,-.047,-.173,-.037,.19,.12,.021,.0]
const TIMES=[.0,.094,.184,.259,.324,.398,.424,.469,.576,.668,.759,.831,.91]
var bone={}
var fixed=[]
var bases=[]
var initial=[]
var lengths=[]
var parents=[]
var rig:Skeleton3D
var knuckles=[Vector3.ZERO,Vector3.ZERO]

# Freeze the actual contact point from each clip at the 16th simulation
# tick. A rendered frame may arrive before or after it, or be skipped.
func contact_point(keys,index):
	var i=bone.RightHand if index else bone.LeftHand
	var time=16.*.025
	var next=1
	while next<TIMES.size()-1 and TIMES[next]<time:next+=1
	var t=inverse_lerp(TIMES[next-1],TIMES[next],time)
	var r=Vector3(.0,.193,.0)
	while i>=0:
		var q:Quaternion=keys[next-1].get(i,bases[i])
		var spin=q.slerp(keys[next].get(i,bases[i]),t).normalized()
		r=initial[i]+spin*(r*rig.get_bone_pose_scale(i))
		if i==bone.Hips:r+=keys[next-1].transfer.lerp(keys[next].transfer,t)
		i=parents[i]
	knuckles[index]=r

func read_rig(s):
	rig=s
	for i in rig.get_bone_count():
		bone[String(rig.get_bone_name(i)).trim_prefix("mixamorig_")]=i
		fixed.append(rig.get_bone_global_pose(i).orthonormalized())
		bases.append(rig.get_bone_pose_rotation(i))
		initial.append(rig.get_bone_pose_position(i))
		lengths.append(initial.back().length())
		parents.append(rig.get_bone_parent(i))

func choose(tilt):
	var best=100.
	var slot=0
	for i in BINS.size():
		var diff=absf(tilt-BINS[i])
		if diff<best:slot=i;best=diff
	return slot

func rotated(q,dir):
	var from=(q*Vector3.UP).normalized()
	var to=dir.normalized()
	if from.dot(to)>.999999:return q
	if from.dot(to)<-.99999:return Quaternion(Vector3.RIGHT if absf(from.x)<.001 else from.cross(Vector3.UP).normalized(),PI)*q
	return (Quaternion(from,to)*q).normalized()

func arm(out,t,side,grip,pole,forward,weight):
	var first=bone[side+"Arm"]
	var fore=bone[side+"ForeArm"]
	var last=bone[side+"Hand"]
	var top=t*fixed[first].origin
	var end=grip-forward*.109
	var reach=top.distance_to(end)
	var upper=lengths[fore]
	var lower=lengths[last]
	var d=clampf(reach,absf(upper-lower)+.014,upper+lower-.001)
	var line=top.direction_to(end)
	if line.length_squared()<.2:line=Vector3.BACK
	var off=(pole-line*pole.dot(line)).normalized()
	if off.length_squared()<.1:off=line.cross(Vector3.RIGHT).normalized()
	var x=(upper*upper-lower*lower+d*d)/(2.*d)
	var y=sqrt(maxf(.0,upper*upper-x*x))
	var elbow=top+line*x+off*y
	var hip=(t*fixed[parents[first]]).basis.get_rotation_quaternion()
	var b1=rotated(hip*bases[first],elbow-top)
	var b2=rotated(b1*bases[fore],top+line*d-elbow)
	var b3=rotated(b2*bases[last],forward)
	out[first]=bases[first].slerp((hip.inverse()*b1).normalized(),weight)
	out[fore]=bases[fore].slerp((b1.inverse()*b2).normalized(),weight)
	out[last]=bases[last].slerp((b2.inverse()*b3).normalized(),weight)

# A fully extended shoulder has less reach steeply above or below the
# horizontal. Bring both hands back together and keep the string taut.
func extension(pitch):
	var z=absf(sin(pitch))
	return .592-.019*z-.062*z*z

# Pivot the pelvis over one planted ankle. The lead foot takes a step,
# catches the centre of mass before impact and pushes back to guard.
func step_leg(keys,side,root,step,w):
	var thigh=bone[side+"UpLeg"]
	var knee=bone[side+"Leg"]
	var ankle=bone[side+"Foot"]
	var origin=(root*fixed[parents[thigh]]).basis.get_rotation_quaternion()
	var start=root*fixed[thigh].origin
	var end=fixed[ankle].origin+step
	var line=start.direction_to(end)
	var a=lengths[knee]
	var b=lengths[ankle]
	var span=clampf(start.distance_to(end),absf(a-b)+.009,a+b-.001)
	var projection=(a*a-b*b+span*span)/(2.*span)
	var pole=Vector3(.32 if side=="Left" else -.32,.0,1.)
	var pivot=start+line*projection+(pole-line*pole.dot(line)).normalized()*sqrt(maxf(.0,a*a-projection*projection))
	var upper=rotated(origin*bases[thigh],pivot-start)
	var lower=rotated(upper*bases[knee],start+line*span-pivot)
	keys[thigh]=bases[thigh].slerp((origin.inverse()*upper).normalized(),w)
	keys[knee]=bases[knee].slerp((upper.inverse()*lower).normalized(),w)
	keys[ankle]=bases[ankle].slerp((lower.inverse()*fixed[ankle].basis.get_rotation_quaternion()).normalized(),w)

func pose(j,bow,step0,lead):
	var out={}
	var hook=lead<.0 and !bow
	var turn=YAW[j] if bow else TWIST[j]*lead*(1.26 if hook else 1.)
	var tilt=(.035*DRAW[j]) if bow else .105*WEIGHT[j]+.175*JAB[j]
	var r=Basis(Vector3.RIGHT,tilt)*Basis(Vector3.UP,turn)
	var s=bone.Spine
	var pos=fixed[s].origin
	var delta=Transform3D(r,pos-r*pos)
	var torso=fixed[parents[s]].basis
	if !bow:
		var rot=Basis(Vector3.UP,turn*.49)
		var hip=fixed[bone.Hips]
		var parent=parents[bone.Hips]
		var parent_basis=fixed[parent].basis if parent>=0 else Basis.IDENTITY
		var shift=Vector3(-lead*(TWIST[j]*.101),-DIP[j]*(1.21 if hook else 1.),SHIFT[j])
		var pivot=Transform3D(rot,hip.origin+shift-rot*hip.origin)
		out.transfer=parent_basis.inverse()*shift
		out[bone.Hips]=((parent_basis.inverse()*rot*parent_basis).get_rotation_quaternion()*bases[bone.Hips]).normalized()
		var step=Vector3(-lead*.106*PLANT[j],LIFT_FOOT[j],PLANT[j]*(.223 if hook else .296))
		step_leg(out,"Right" if lead>0 else "Left",pivot,step,WEIGHT[j])
		step_leg(out,"Left" if lead>0 else "Right",pivot,Vector3(lead*.022,.0,.0)*PLANT[j],WEIGHT[j])
		delta.origin=pivot*pos-r*pos
		r=rot.inverse()*r
	out[s]=((torso.inverse()*r*torso).get_rotation_quaternion()*bases[s]).normalized()
	var neck=fixed[parents[bone.Head]].basis
	out[bone.Head]=((neck.inverse()*Basis(Vector3.UP,-turn*.89)*Basis(Vector3.RIGHT,-tilt*.81)*neck).get_rotation_quaternion()*bases[bone.Head]).normalized()
	if !bow:
		var punch=JAB[j]
		var w=WEIGHT[j]
		var arm0="Right" if lead>0 else "Left"
		var arm1="Left" if lead>0 else "Right"
		var arc=HOOK[j] if hook else .0
		var hand=Vector3(-lead*(.239-.218*punch+.282*arc),1.299+.098*punch+.176*arc-DIP[j],.322+.553*punch+.063*arc)
		var shield=Vector3(lead*(.168+.075*punch),1.508-DIP[j]-.084*punch,.333+.42*SHIFT[j])
		var forward=Vector3(lead*(.121+arc*.73),.693*(1.-punch),.51+.61*punch).normalized()
		arm(out,delta,arm0,hand,Vector3(-lead*(.414+arc),-.95+arc*1.1,-.38),forward,w)
		arm(out,delta,arm1,shield,Vector3(lead*.32,-.96,-.24),Vector3(-lead*.11,.897,.42).normalized(),w)
	else:
		var pull=DRAW[j]
		var rise=LIFT[j]
		var pitch=step0*rise
		var forward=Vector3(.0,sin(pitch),cos(pitch))
		var bow_point=Vector3(-.052,1.356,.119)+forward*lerpf(.453,extension(pitch),pull)
		# The leading hand rises with the aim. During the draw the string
		# hand comes back between cheek and chin and releases to the rear.
		var offset=Basis(Vector3.RIGHT,-pitch)*Basis(Vector3.BACK,-.08)*Vector3(-.059,.044,.0)
		var hand=bow_point+offset-forward*(.157+.474*pull)
		if j==1:hand=Vector3(-.342,1.59,-.251)
		if j==2:hand=Vector3(-.41,1.737,-.053)
		if j==3:hand=hand.lerp(Vector3(-.27,1.452,.374),.32)
		if j>=8:hand-=forward*([.063,.139,.11,.08,.0][j-8])
		var draw_pole=Vector3(-.94,.39,-1.13).lerp(Vector3(-.576,.03,-1.87),pull)
		arm(out,delta,"Left",bow_point,Vector3(.91,-.76,-.28),forward,WEIGHT[j])
		arm(out,delta,"Right",hand,draw_pole,forward,.891 if j==1 else (1. if j in [2,3] else WEIGHT[j]))
	return out

# Opposite feet and hands move in pairs. A loaded foot stays at nearly
# constant world height while its knee extends and the other knee lifts.
const LADDER_SPAN=3.23
func stride(angle):
	# A foot plants for half a cycle. While it bears the climber's weight
	# it travels down in local space exactly as the body rises.
	var z=fposmod(angle,TAU)/PI
	return 1.-z if z<=1. else smoothstep(1.,2.,z)

func clamber(at):
	var pose0={}
	var fixed_frame=Transform3D.IDENTITY
	var start=smoothstep(.0,.062,at)
	var depart=smoothstep(.884,.999,at)
	var active=start*(1.-depart)
	var ascent=clampf((at-.054)/.808,.0,1.)
	var pace=ascent*4.*TAU
	var rail=smoothstep(.579,.701,at)
	var step_on=smoothstep(.789,.874,at)
	for side in ["Left","Right"]:
		var sign0=1. if side=="Left" else -1.
		var turn=pace if sign0>0 else pace+PI
		var swing=maxf(.0,-sin(turn))
		var other=maxf(.0,sin(turn))
		var reach_y=minf(1.158+.56*stride(turn+PI),1.04+4.6*(1.-ascent))
		var reach_z=lerpf(.503,.421,ascent)-.104*other
		var hand=Vector3(sign0*lerpf(.328,.476,rail),reach_y,reach_z)
		arm(pose0,fixed_frame,side,hand,Vector3(sign0*.86,-.84,-.37),Vector3(.0,.51,.86).normalized(),active)
		var thigh=bone[side+"UpLeg"]
		var knee=bone[side+"Leg"]
		var foot=bone[side+"Foot"]
		var hip=fixed[thigh].origin
		var rise=.019+.568*stride(turn)
		var front=lerpf(.309,.253,ascent)-.139*swing
		if sign0>0:
			front+=step_on*.272
			rise*=1.-smoothstep(.866,.944,at)
		else:rise+=maxf(.0,sin(depart*PI))*.391
		var end=Vector3(sign0*.162,fixed[foot].origin.y+rise,front)
		var upper=lengths[knee]
		var lower=lengths[foot]
		var vec=hip.direction_to(end)
		var reach=clampf(hip.distance_to(end),absf(upper-lower)+.014,upper+lower-.002)
		var height=(upper*upper-lower*lower+reach*reach)/(2.*reach)
		var pole=Vector3(sign0*.16,.0,1.)
		var leg=hip+vec*height+(pole-vec*pole.dot(vec)).normalized()*sqrt(maxf(.0,upper*upper-height*height))
		var origin=fixed[parents[thigh]].basis.get_rotation_quaternion()
		var a=rotated(origin*bases[thigh],leg-hip)
		var b=rotated(a*bases[knee],end-leg)
		pose0[thigh]=(origin.inverse()*a).normalized()
		pose0[knee]=(a.inverse()*b).normalized()
		pose0[foot]=(b.inverse()*fixed[foot].basis.get_rotation_quaternion()).normalized()
		for idx in [thigh,knee,foot]:pose0[idx]=bases[idx].slerp(pose0[idx],active)
	return pose0

# A mender raises the carved stem, reaches to the casualty, then folds
# both hands back. The open flower at .325 s is the analytic cast origin.
const HEAL=[.0,.07,.159,.219,.292,.325,.378,.451,.533,.682,.819,.888]
const PETAL=Vector3(.854,.0,.0)
const STRETCH=Vector3(-.278,1.392,.548)
const STEM_FACING=.926
const GEM_POINT=Vector3(-.278,1.392,.548)+Vector3(.0,cos(STEM_FACING),sin(STEM_FACING))*.854

func mending(j):
	var out={}
	var amount=[.0,.256,.78,.994,1.,1.,1.,1.,1.,.675,.14,.0][j]
	var lift=[.0,.16,.51,.804,.993,1.,.985,.878,.661,.35,.095,.0][j]
	var stretch=[.0,.03,.18,.43,.915,1.,1.,.947,.753,.38,.15,.0][j]
	var spin=-.231*lift+.52*stretch
	var bend=.183*stretch-.108*lift
	var r=Basis(Vector3.RIGHT,bend)*Basis(Vector3.UP,spin)
	var s=bone.Spine
	var pos=fixed[s].origin
	var delta=Transform3D(r,pos-r*pos)
	var torso=fixed[parents[s]].basis
	out[s]=((torso.inverse()*r*torso).get_rotation_quaternion()*bases[s]).normalized()
	var neck=fixed[parents[bone.Head]].basis
	out[bone.Head]=((neck.inverse()*Basis(Vector3.UP,-spin*.876)*Basis(Vector3.RIGHT,-bend*.86)*neck).get_rotation_quaternion()*bases[bone.Head]).normalized()
	var shaft=lerpf(-.55,STEM_FACING,stretch)
	var toward=Vector3(.0,-sin(shaft),cos(shaft))
	var up=Vector3(.0,cos(shaft),sin(shaft))
	var hand=STRETCH+Vector3(-.153*(1.-stretch),.246*(lift-stretch),-.29*(1.-stretch))
	arm(out,delta,"Right",hand,Vector3(-.847,-.7,-.215),toward,1.)
	# Preserve a thumb-up grip as the wrist turns the staff over.
	var forearm=(delta*fixed[parents[bone.RightArm]]).basis.get_rotation_quaternion()*out[bone.RightArm]*out[bone.RightForeArm]
	var palm=Basis(up,toward,up.cross(toward))
	out[bone.RightHand]=(forearm.inverse()*palm.get_rotation_quaternion()).normalized()
	for key in [bone.RightArm,bone.RightForeArm,bone.RightHand]:
		out[key]=bases[key].slerp(out[key],amount)
	var palm0=Vector3(.243,1.394-.227*stretch,.253+.339*stretch)
	arm(out,delta,"Left",palm0,Vector3(.416,-.96,-.24),Vector3(.0,.27,.89).normalized(),amount)
	return out

func bake(idle,bow=false,step0=.0,lead=1.,ladder=false,renew=false):
	var anim=Animation.new()
	var times=WHEN if bow else TIMES
	anim.length=times.back()
	var keys=[]
	if renew:
		times=HEAL
		anim.length=times.back()
		for j in times.size():keys.append(mending(j))
	elif ladder:
		times=[]
		for j in 81:
			times.append(LADDER_SPAN*j/80.)
			keys.append(clamber(j/80.))
		anim.length=times.back()
	else:
		for j in times.size():keys.append(pose(j,bow,step0,lead))
		if !bow:contact_point(keys,1 if lead>.0 else 0)
	for t in idle.get_track_count():
		var type=idle.track_get_type(t)
		if type not in [Animation.TYPE_POSITION_3D,Animation.TYPE_ROTATION_3D,Animation.TYPE_SCALE_3D]:continue
		var path=idle.track_get_path(t)
		if !path.get_subname_count():continue
		var i=rig.find_bone(String(path.get_subname(0)))
		if i<0:continue
		var chan=anim.add_track(type)
		anim.track_set_path(chan,path)
		if type==Animation.TYPE_POSITION_3D:
			if i==bone.Hips and keys[0].has("transfer"):
				for j in keys.size():anim.position_track_insert_key(chan,times[j],initial[i]+keys[j].transfer)
			else:anim.position_track_insert_key(chan,.0,initial[i])
		elif type==Animation.TYPE_SCALE_3D:anim.scale_track_insert_key(chan,.0,rig.get_bone_pose_scale(i))
		elif !keys[0].has(i):anim.rotation_track_insert_key(chan,.0,bases[i])
		else:
			for j in keys.size():
				anim.rotation_track_insert_key(chan,times[j],keys[j][i].normalized())
	return anim
