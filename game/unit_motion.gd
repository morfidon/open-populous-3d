extends RefCounted

# A uniform run cycle is a good starting point for the hips. It is not a
# good place to carry a five-foot bow, a staff or a stone axe. Bake the one
# loaded arm against its actual wrist socket, leaving the free arm, gait,
# authored breathing, individual glances and equipment hierarchy intact.
# The resulting clips are shared by every unit of that role on either side.
const IDLE_VARIANTS=["idle_west","idle_east","idle_low","idle_high"]
const HEAVY=["hand","archer","mender"]
var libraries={}

func register(u,solver):
	var role:String=u.attack_style
	if role not in ["guardian","navigator","archer","mender","hand"]:return
	var player:AnimationPlayer=u.anim
	if !libraries.has(role):
		var rigs=u.model.find_children("*","Skeleton3D",true,false)
		if rigs.is_empty():return
		var stock=player.get_animation_library("")
		var lib=AnimationLibrary.new()
		for key in stock.get_animation_list():lib.add_animation(key,stock.get_animation(key))
		roll(lib,u.hero)
		if role in HEAVY:carry(lib,rigs[0],role)
		if !u.hero:
			plant(lib,solver,"jab")
			plant(lib,solver,"hook")
		stances(lib,role)
		if role=="archer":
			for k in [0,7,8,9]:
				var name="loose"+str(k)
				if !lib.has_animation(name):continue
				var clip:Animation=lib.get_animation(name)
				var down=preload("res://unit_draw.gd").bake(solver,clip,channels(clip))
				if down:lib.add_animation(name+"_drop",down)
		libraries[role]=lib
	# Do this only at spawn, before playing the first idle. Never write into
	# the imported library also used by the village, fleet and arena.
	player.stop(true)
	player.remove_animation_library("")
	player.add_animation_library("",libraries[role])

# Heel to toe, measured at 4 subdivisions of each of the 19 source
# intervals. Values are tenths of a millimeter in the actor's rest frame.
# Fit the movement of the sole vertices touching the ground, not the
# ankle, which is supposed to roll above them. Match opposing feet and the
# loop boundary together. Only the visual pelvis track moves (by <9 mm).
const GUARD_ROLL=[
	Vector3(-4,0,12),Vector3(-2,0,-4),Vector3(-2,0,-9),Vector3(-1,0,-9),
	Vector3(-1,0,-8),Vector3(0,0,-6),Vector3(0,0,-4),Vector3(0,0,-3),
	Vector3(0,0,-1),Vector3(0,0,0),Vector3(-1,0,2),Vector3(-1,0,4),
	Vector3(-2,0,6),Vector3(-2,0,10),Vector3(-3,0,15),Vector3(-5,0,22),
	Vector3(-7,0,32),Vector3(-10,0,44),Vector3(-14,0,59),Vector3(-18,0,74),
	Vector3(-20,0,82),Vector3(-17,0,68),Vector3(-7,1,20),Vector3(5,2,-31),
	Vector3(17,0,-75),Vector3(20,4,-78),Vector3(18,7,-63),Vector3(16,4,-55),
	Vector3(14,0,-60),Vector3(9,5,-55),Vector3(6,7,-48),Vector3(7,2,-45),
	Vector3(8,0,-47),Vector3(2,4,-41),Vector3(-1,8,-29),Vector3(-2,4,-8),
	Vector3(2,0,18),Vector3(8,0,20),Vector3(12,0,-6),Vector3(16,0,-28),
	Vector3(14,0,-32),Vector3(12,0,-28),Vector3(9,0,-22),Vector3(6,0,-16),
	Vector3(4,0,-11),Vector3(3,0,-7),Vector3(2,0,-5),Vector3(1,0,-2),
	Vector3(1,0,0),Vector3(1,0,2),Vector3(1,0,5),Vector3(1,0,8),
	Vector3(1,0,12),Vector3(2,0,18),Vector3(3,0,27),Vector3(4,0,37),
	Vector3(5,0,49),Vector3(7,0,60),Vector3(8,0,63),Vector3(9,0,46),
	Vector3(6,2,-23),Vector3(3,22,-40),Vector3(-1,28,-43),Vector3(-6,18,-51),
	Vector3(-8,3,-57),Vector3(-1,7,-50),Vector3(4,12,-43),Vector3(3,8,-38),
	Vector3(-1,2,-35),Vector3(3,6,-28),Vector3(6,8,-18),Vector3(5,3,-12),
	Vector3(1,0,-23),Vector3(0,3,-23),Vector3(-1,5,-13),Vector3(-3,1,5)
]
const KEEPER_ROLL=[
	Vector3(-4,0,-2),Vector3(-4,0,8),Vector3(-4,0,10),Vector3(-3,0,9),
	Vector3(-2,0,8),Vector3(-2,0,6),Vector3(-1,0,5),Vector3(-1,0,4),
	Vector3(-1,0,4),Vector3(-1,0,5),Vector3(-2,0,6),Vector3(-3,0,9),
	Vector3(-4,0,13),Vector3(-6,0,19),Vector3(-9,0,28),Vector3(-13,0,39),
	Vector3(-17,0,52),Vector3(-23,0,67),Vector3(-28,0,77),Vector3(-29,0,70),
	Vector3(-20,0,21),Vector3(-7,21,-11),Vector3(4,39,-26),Vector3(16,26,-40),
	Vector3(26,3,-56),Vector3(28,3,-59),Vector3(24,7,-45),Vector3(20,5,-38),
	Vector3(19,2,-53),Vector3(13,6,-54),Vector3(9,6,-53),Vector3(8,2,-57),
	Vector3(9,0,-65),Vector3(2,4,-66),Vector3(-3,7,-60),Vector3(-4,3,-37),
	Vector3(0,0,-2),Vector3(12,2,21),Vector3(20,0,4),Vector3(24,0,-10),
	Vector3(22,0,-14),Vector3(17,0,-13),Vector3(13,0,-10),Vector3(9,0,-8),
	Vector3(7,0,-5),Vector3(5,0,-3),Vector3(3,0,-1),Vector3(2,0,1),
	Vector3(2,0,3),Vector3(2,0,6),Vector3(2,0,9),Vector3(3,0,14),
	Vector3(4,0,22),Vector3(6,0,31),Vector3(8,0,44),Vector3(11,0,59),
	Vector3(14,0,75),Vector3(16,0,84),Vector3(16,0,73),Vector3(7,1,11),
	Vector3(-4,20,-57),Vector3(-5,42,-57),Vector3(-6,42,-51),Vector3(-12,25,-55),
	Vector3(-15,6,-59),Vector3(-4,10,-55),Vector3(4,14,-53),Vector3(3,11,-52),
	Vector3(-1,4,-54),Vector3(4,9,-51),Vector3(7,11,-47),Vector3(7,5,-48),
	Vector3(3,0,-73),Vector3(2,3,-74),Vector3(0,4,-57),Vector3(-2,0,-28)
]
var runs={}

func roll(lib:AnimationLibrary,hero:bool):
	if !runs.has(hero):
		var source:Animation=lib.get_animation("Running")
		var t=-1
		for i in source.get_track_count():
			if source.track_get_type(i)==Animation.TYPE_POSITION_3D and String(source.track_get_path(i)).ends_with("Hips"):
				t=i
				break
		if t<0 or !source.has_meta("sole_drop"):return
		var loaded:Animation=source.duplicate()
		loaded.set_meta("sole_drop",source.get_meta("sole_drop"))
		var track=KEEPER_ROLL if hero else GUARD_ROLL
		var units=.0001/(.46 if hero else .299)
		for j in range(loaded.track_get_key_count(t)-1,-1,-1):loaded.track_remove_key(t,j)
		for j in track.size()+1:
			var at=source.length*j/float(track.size())
			var current=source.position_track_interpolate(t,at if j<track.size() else .0)
			loaded.position_track_insert_key(t,at,current+units*track[j%track.size()])
		runs[hero]=loaded
	replace(lib,"Running",runs[hero])

# A punch lowers the full pelvis even while the arms are still winding up.
# Fading out the leg solution with the wrists left the support foot below
# ground. Interpolate the knee direction, then solve to the fixed rear boot
# and the moving lead boot against the clip's actual hip transform.
const Punch=preload("res://bow_clips.gd")
const SAMPLES_PER_KEY=4
var footwork={}

func plant(lib:AnimationLibrary,solver,action:String):
	if !lib.has_animation(action):return
	if footwork.has(action):
		replace(lib,action,footwork[action])
		return
	var clip:Animation=lib.get_animation(action).duplicate()
	var index=channels(clip)
	var displacement=-1
	for t in clip.get_track_count():
		if clip.track_get_type(t)==Animation.TYPE_POSITION_3D and String(clip.track_get_path(t)).ends_with("Hips"):
			displacement=t
	if displacement<0 or !index.has("Hips"):return
	var hips:int=solver.bone.Hips
	var parent:int=solver.parents[hips]
	var origin:Transform3D=solver.fixed[parent] if parent>=0 else Transform3D.IDENTITY
	var hook=action=="hook"
	for side in ["Left","Right"]:
		var moving=(side=="Left")==hook
		var bones=[side+"UpLeg",side+"Leg",side+"Foot"]
		if !index.has_all(bones):return
		var thigh:int=solver.bone[bones[0]]
		var knee:int=solver.bone[bones[1]]
		var ankle:int=solver.bone[bones[2]]
		var a:float=solver.lengths[knee]
		var b:float=solver.lengths[ankle]
		var anchor:Transform3D=solver.fixed[ankle]
		var resting:Vector3=solver.fixed[thigh].origin
		var bend:Vector3=solver.fixed[knee].origin-resting
		var initial=bend.slide(resting.direction_to(anchor.origin)).normalized()
		var outward=Vector3(.32 if side=="Left" else -.32,.0,1.)
		var samples=[[],[],[]]
		var times=PackedFloat32Array()
		for sample in (Punch.TIMES.size()-1)*SAMPLES_PER_KEY+1:
			var j=mini(floori(float(sample)/SAMPLES_PER_KEY),Punch.TIMES.size()-2)
			var mix=float(sample)/SAMPLES_PER_KEY-j
			var at=lerpf(Punch.TIMES[j],Punch.TIMES[j+1],mix)
			var pivot=origin*Transform3D(Basis(rotation(clip,index,"Hips",at)),clip.position_track_interpolate(displacement,at))
			var hip:Vector3=pivot*solver.initial[thigh]
			var end=anchor.origin
			if moving:
				var step=lerpf(Punch.PLANT[j],Punch.PLANT[j+1],mix)
				end+=Vector3(.106 if hook else -.106,.0,.223 if hook else .296)*step
				end.y+=lerpf(Punch.LIFT_FOOT[j],Punch.LIFT_FOOT[j+1],mix)
			var line=hip.direction_to(end)
			var span=clampf(hip.distance_to(end),absf(a-b)+.009,a+b-.001)
			var axial=(a*a-b*b+span*span)/(2.*span)
			var pole=initial.lerp(outward,lerpf(Punch.WEIGHT[j],Punch.WEIGHT[j+1],mix))
			var joint=hip+line*axial+pole.slide(line).normalized()*sqrt(maxf(.0,a*a-axial*axial))
			var base0=pivot.basis.get_rotation_quaternion()
			var top:Quaternion=solver.rotated(base0*solver.bases[thigh],joint-hip)
			var shin:Quaternion=solver.rotated(top*solver.bases[knee],hip+line*span-joint)
			times.append(at)
			samples[0].append((base0.inverse()*top).normalized())
			samples[1].append((top.inverse()*shin).normalized())
			samples[2].append((shin.inverse()*anchor.basis.get_rotation_quaternion()).normalized())
		for k in 3:
			var t=index[bones[k]]
			samples[k][0]=rotation(clip,index,bones[k],.0)
			samples[k][-1]=samples[k][0]
			set_keys(clip,t,times,samples[k])
	footwork[action]=clip
	replace(lib,action,clip)

static func channels(clip:Animation)->Dictionary:
	var result={}
	for t in clip.get_track_count():
		if clip.track_get_type(t)!=Animation.TYPE_ROTATION_3D:continue
		var path=clip.track_get_path(t)
		if path.get_subname_count():result[String(path.get_subname(0)).trim_prefix("mixamorig_")]=t
	return result

static func set_keys(clip:Animation,t:int,times:PackedFloat32Array,keys:Array):
	for k in range(clip.track_get_key_count(t)-1,-1,-1):clip.track_remove_key(t,k)
	for j in keys.size():clip.rotation_track_insert_key(t,times[j],keys[j])

static func replace(lib:AnimationLibrary,key:String,clip:Animation):
	lib.remove_animation(key)
	lib.add_animation(key,clip)

static func rotation(clip:Animation,index:Dictionary,bone:String,t:float)->Quaternion:
	return clip.rotation_track_interpolate(index[bone],t).normalized()

static func base(clip:Animation,index:Dictionary,path:Array,t:float)->Quaternion:
	var q=Quaternion.IDENTITY
	for bone in path:q=q*rotation(clip,index,bone,t)
	return q.normalized()

# Shoulder-space end-effector, mapped from the unladen hand's moving arc.
# The arm still swings, but the stave tip now clears the leading shin. For
# the priest the stem is held upright. The axe rides lower and farther out.
static func hold(role:String,p:Vector3)->Transform3D:
	var grip=Vector3.ZERO
	var x=Vector3.ZERO
	var y=Vector3.ZERO
	if role=="archer":
		# As the arm comes back and the near knee rises, let the elbow
		# open out. Keep the yew, string and grip as one rigid assembly.
		var clear=1.-smoothstep(-.172,.19,p.z)
		grip=Vector3(.313+.091*clear+.014*p.x,-.101+.188*p.y,.351+.117*p.z)
		y=Vector3(.465+.196*clear,-.086+.53*p.y,1.).normalized()
		x=Vector3(-.38,-.99,.0)
	else:
		var angle:float
		var tilt:float
		if role=="hand":
			grip=Vector3(-.226+.051*p.x,-.237+.34*p.y,.222+.36*p.z)
			angle=.736-.64*p.z-.23*p.y
			tilt=-.315+.10*p.z
		else:
			grip=Vector3(-.264+.04*p.x,-.145+.252*p.y,.26+.198*p.z)
			angle=.239+.329*p.z+.19*p.y
			tilt=-.136+.067*p.z
		x=Vector3(tilt,cos(angle),sin(angle))
		y=Vector3(-.065,-sin(angle),cos(angle)).normalized()
	x=(x-y*x.dot(y)).normalized()
	return Transform3D(Basis(x,y,x.cross(y)),grip)

static func solve(clip:Animation,role:String,chain:Array,arm:Array,upper:float,lower:float,rest:Quaternion,hinge:Quaternion)->Dictionary:
	var index=channels(clip)
	if !index.has_all(chain) or !index.has_all(arm):return {}
	var steps=19 if clip.loop_mode==Animation.LOOP_LINEAR else 48
	var times=PackedFloat32Array()
	var samples=[[],[],[]]
	var pole=Vector3(.56 if role=="archer" else -.607,-.877,-.96)
	var socket=Vector3(.0,.102,.013) if role=="hand" else Vector3(.0,.109,.0)
	for j in steps+1:
		var at=clip.length*j/float(steps)
		var parent=base(clip,index,chain,at)
		var a=(parent*rotation(clip,index,arm[0],at)).normalized()
		var b=(a*rotation(clip,index,arm[1],at)).normalized()
		var hand=(b*rotation(clip,index,arm[2],at)).normalized()
		var grip=a*Vector3.UP*upper+b*Vector3.UP*lower+hand*Vector3(.0,.109,.0)
		var target=hold(role,grip)
		var wrist=target.origin-target.basis*socket
		var line=wrist.normalized()
		var d=clampf(wrist.length(),absf(upper-lower)+.012,upper+lower-.003)
		var span=(upper*upper-lower*lower+d*d)/(2.*d)
		var lift=sqrt(maxf(.0,upper*upper-span*span))
		var elbow=line*span+(pole-line*pole.dot(line)).normalized()*lift
		var q0=(Quaternion((rest*Vector3.UP).normalized(),elbow.normalized())*rest).normalized()
		var q1=(q0*hinge).normalized()
		q1=(Quaternion((q1*Vector3.UP).normalized(),elbow.direction_to(line*d))*q1).normalized()
		times.append(at)
		samples[0].append((parent.inverse()*q0).normalized())
		samples[1].append((q0.inverse()*q1).normalized())
		samples[2].append((q1.inverse()*target.basis.get_rotation_quaternion()).normalized())
	if steps==19:
		for seq in samples:seq[steps]=seq[0]
	return {"times":times,"poses":samples}

static func carry(lib:AnimationLibrary,rig:Skeleton3D,role:String):
	var side="Left" if role=="archer" else "Right"
	var arm=[side+"Arm",side+"ForeArm",side+"Hand"]
	var chain=["Hips","Spine","Spine1","Spine2",side+"Shoulder"]
	var idle=lib.get_animation("idle")
	var index=channels(idle)
	if !index.has_all(chain) or !index.has_all(arm):return
	var elbow=rig.find_bone("mixamorig_"+arm[1])
	var wrist=rig.find_bone("mixamorig_"+arm[2])
	if elbow<0 or wrist<0:return
	var upper=rig.get_bone_rest(elbow).origin.length()
	var lower=rig.get_bone_rest(wrist).origin.length()
	if upper<.1 or lower<.1:return
	var mid=idle.length*.5
	var rest=(base(idle,index,chain,mid)*rotation(idle,index,arm[0],mid)).normalized()
	var hinge=rotation(idle,index,arm[1],mid)
	var standing=solve(idle,role,chain,arm,upper,lower,rest,hinge)
	var jogging=solve(lib.get_animation("Running"),role,chain,arm,upper,lower,rest,hinge)
	if standing.is_empty() or jogging.is_empty():return
	for label in ["Running","idle"]+IDLE_VARIANTS:
		var source=lib.get_animation(label)
		var clip:Animation=source.duplicate()
		if source.has_meta("sole_drop"):clip.set_meta("sole_drop",source.get_meta("sole_drop"))
		var ch=channels(clip)
		if !ch.has_all(arm):continue
		var table=jogging if label=="Running" else standing
		for i in 3:set_keys(clip,ch[arm[i]],table.times,table.poses[i])
		replace(lib,label,clip)

# A defender between attacks keeps watching the opponent. Sample the
# existing wind-up and the equipped idle at the shoulders, never the active
# stepping or releasing pose. A bow is carried when the string is slack.
const BRACE_TIMES=[.0,.165,.357,.569,.791,1.035]
const BREATH=[.0,.184,.539,.967,.745,.561]
const HEIGHT=[.0,.12,.43,.93,.91,.68]

static func ready(lib:AnimationLibrary,key:String,source:String,t:float,width:float,hold0:float):
	if !lib.has_animation(source):return
	var idle:Animation=lib.get_animation("idle")
	var lift:Animation=lib.get_animation(source)
	var picked=channels(lift)
	var out=Animation.new()
	out.length=BRACE_TIMES.back()
	out.loop_mode=Animation.LOOP_PINGPONG
	for j in idle.get_track_count():
		var type=idle.track_get_type(j)
		var path=idle.track_get_path(j)
		if !path.get_subname_count():continue
		var bone=String(path.get_subname(0)).trim_prefix("mixamorig_")
		var at=idle.length*.5
		if type==Animation.TYPE_POSITION_3D:
			var slot=out.add_track(type)
			out.track_set_path(slot,path)
			out.position_track_insert_key(slot,.0,idle.position_track_interpolate(j,at))
		elif type==Animation.TYPE_SCALE_3D:
			var slot=out.add_track(type)
			out.track_set_path(slot,path)
			out.scale_track_insert_key(slot,.0,idle.scale_track_interpolate(j,at))
		elif type==Animation.TYPE_ROTATION_3D:
			var slot=out.add_track(type)
			out.track_set_path(slot,path)
			var neutral=idle.rotation_track_interpolate(j,at).normalized()
			var limb=bone.ends_with("Arm") or bone.ends_with("Hand") or bone.ends_with("Shoulder")
			var core=bone.begins_with("Spine") or bone in ["Neck","Head"]
			if (!limb and !core) or !picked.has(bone):
				out.rotation_track_insert_key(slot,.0,neutral)
				continue
			var weight=hold0 if limb else hold0*.515
			if key=="bow_ready" and limb:weight=.094 if bone.begins_with("Left") else .34
			for i in BRACE_TIMES.size():
				var part=t+width*(HEIGHT[i]-.485)
				var pose=rotation(lift,picked,bone,part)
				var lift0=BREATH[i]-.5
				var spin=neutral.slerp(pose,weight*(1.+lift0*.082)).normalized()
				if bone=="Spine2":spin=(spin*Quaternion(Vector3.RIGHT,lift0*.037)).normalized()
				if bone=="Neck":spin=(spin*Quaternion(Vector3.RIGHT,-lift0*.031)).normalized()
				out.rotation_track_insert_key(slot,BRACE_TIMES[i],spin)
	lib.add_animation(key,out)

# Preserve every authored contact and both adjacent keys. Only blend the
# entry and recovery of the loaded arm, so it never sweeps back through the
# body between shots. Contact solving and animation lengths stay unchanged.
static func settle(lib:AnimationLibrary,action:String,entry:String,exit:String,side:String,begin:float,end:float,power:float):
	if !lib.has_animation(action) or !lib.has_animation(entry) or !lib.has_animation(exit):return
	var before:Animation=lib.get_animation(entry)
	var after:Animation=lib.get_animation(exit)
	var from=channels(before)
	var to=channels(after)
	var clip:Animation=lib.get_animation(action).duplicate()
	var tracks=channels(clip)
	for bone in tracks:
		if side!="" and !bone.begins_with(side):continue
		if !bone.ends_with("Arm") and !bone.ends_with("Hand"):continue
		if !from.has(bone) or !to.has(bone):continue
		var j=tracks[bone]
		var first=rotation(before,from,bone,before.length*.5)
		var last=rotation(after,to,bone,after.length*.5)
		for k in clip.track_get_key_count(j):
			var t=clip.track_get_key_time(j,k)
			if t>=begin and t<=end:continue
			var value=clip.track_get_key_value(j,k)
			var amount=1.-smoothstep(.0,begin,t) if t<begin else smoothstep(end,clip.length*.957,t)
			var target=first if t<begin else last
			clip.track_set_key_value(j,k,value.slerp(target,power*amount).normalized())
	replace(lib,action,clip)

# On the three high trajectories the lower limb of the bow would
# sweep across the outer rail as the shot relaxes. Keep the elbow up
# through the arc, on each side of the unchanged draw and release.
static func follow_through(clip:Animation,lift:float):
	var tracks=channels(clip)
	var chain=["Hips","Spine","Spine1","Spine2","LeftShoulder"]
	if !tracks.has("LeftArm"):return
	var arm:int=tracks.LeftArm
	var times=PackedFloat32Array()
	var turns=[]
	for j in 59:
		var t=.0167*j
		if t<=.028 or t>=.941 or (t>=.284 and t<=.636):continue
		times.append(t)
	for i in clip.track_get_key_count(arm):times.append(clip.track_get_key_time(arm,i))
	times.sort()
	for t in times:
		var shift=.56*smoothstep(.028,.123,t)*(1.-smoothstep(.188,.284,t))
		shift+=smoothstep(.636,.774,t)*(1.-smoothstep(.823,.941,t))
		var prior=rotation(clip,tracks,"LeftArm",t)
		if shift>0.:
			var parent=Quaternion.IDENTITY
			for b in chain:
				if tracks.has(b):parent=parent*rotation(clip,tracks,b,t)
			var axis=parent.normalized().inverse()*Vector3.RIGHT
			prior=Quaternion(axis,-lift*shift)*prior
		turns.append(prior.normalized())
	set_keys(clip,arm,times,turns)

static func stances(lib:AnimationLibrary,role:String):
	match role:
		"guardian":
			ready(lib,"guard_right","jab",.225,.06,.957)
			ready(lib,"guard_left","hook",.20,.043,.953)
			settle(lib,"jab","guard_right","guard_left","",.185,.563,.87)
			settle(lib,"hook","guard_left","guard_right","",.185,.563,.87)
		"archer":
			ready(lib,"bow_ready","loose2",.28,.032,.362)
			for i in 10:settle(lib,"loose"+str(i),"idle","idle","Left",.254,.684,1.)
			for i in [4,5,6]:
				var key="loose"+str(i)
				if lib.has_animation(key):follow_through(lib.get_animation(key),[.308,.355,.395][i-4])
		"hand":
			ready(lib,"tool_ready","hew",.119,.045,.58)
			settle(lib,"hew","idle","tool_ready","Right",.235,.60,.917)
		"mender":
			ready(lib,"staff_ready","renew",.146,.035,.68)
			settle(lib,"renew","idle","staff_ready","Right",.137,.545,.976)
		"navigator":
			ready(lib,"cast_ready","cast",.172,.028,.478)

static func guard_pose(u:Dictionary)->bool:
	var label:String=""
	match u.attack_style:
		"guardian":label="guard_left" if u.punch_step else "guard_right"
		"archer":label="bow_ready"
		"mender":label="staff_ready"
		"hand":label="tool_ready"
		"navigator":label="cast_ready"
		_:return false
	var player:AnimationPlayer=u.anim
	if player.current_animation==label:return true
	if !player.has_animation(label):return false
	var seed0:=fposmod(u.id*.61803399,.9999)
	player.play(label,.184,.93+.244*seed0)
	player.seek(.075+.767*seed0,false)
	return true

# Measured horizontal sweep under the supporting vertices of guardrun
# and keeperrun after stride.prepare. Scale by movement on the local
# tangent, including the compression of east-west travel at high latitude.
# Keep the animation clock separate from game speed and gameplay ticks.
static func run(u:Dictionary,previous:Vector2,dt:float,radius:float)->float:
	var position:Vector2=u.p
	var actor:Node3D=u.node
	var travel:=position-previous
	var motion:=travel
	motion.x*=cos((position.y+previous.y)*.5/radius)
	var bias:=motion.angle_to(travel) if travel.length_squared()>.0000001 else .0
	var speed:=motion.length()*maxf(1.,actor.position.length()/radius)/maxf(.001,dt)
	var stride:float=2.086 if u.hero else (1.545*.278/.299 if u.role=="echo" else 1.545)
	var rate:=clampf(speed/stride,.131,1.527)
	var anim:AnimationPlayer=u.anim
	if anim.current_animation!="Running":
		anim.play("Running",.139,rate)
		# Enter near a supporting ankle, with both lead feet represented.
		# Avoid rows of people starting a march in lockstep.
		var phase=.482 if (u.id%2)==0 else .927
		var variation=(fposmod(u.id*.41421356,.9999)-.5)*.117
		anim.seek(anim.get_animation("Running").length*(phase+variation),false)
		return bias
	var current:=anim.get_playing_speed()/maxf(absf(anim.speed_scale),.0001)
	if absf(current-rate)>.015:
		# Replaying the same animation changes only its custom speed. In
		# particular do not restart a blend or the footstep phase here.
		anim.play("Running",.0,rate)
	return bias
