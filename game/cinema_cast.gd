extends RefCounted
# One actor of a story scene. It borrows the game's own people, rigs and
# clothes, but none of the simulation: no unit row, no orders, no health.
# Every pose is a set of limb directions blended over a breathing clip, so a
# kneel, an embrace or a wave starts from wherever the body already is.
#
# lt rt = toes.
#
# The legs of the kneeling poses are a wish as well: kneel_legs() turns them until
# knees and boots of this very body lie on the ground.
# "bench" and "row" are only the legs of somebody without a board. c.board() and
# c.sit() say which board it is, then sit_down() lays the legs over its edge.
const Perch=preload("res://perch.gd")
# Directions in POSES are (outward, up, forward) for each limb.
#   la lf ra rf   upper arm and forearm, left and right
#   lu ll ru rl   thigh and shin, left and right
#   spine head    forward bend in radians      turn   head turn
const POSES={
	"stand":{},
	"hold":{"la":Vector3(.2,-.98,.1),"lf":Vector3(-.3,-.45,.87),"ra":Vector3(.2,-.98,.1),"rf":Vector3(-.3,-.45,.87),"head":.06},
	"offer":{"la":Vector3(.12,-.62,.8),"lf":Vector3(-.26,.0,1.),"ra":Vector3(.12,-.62,.8),"rf":Vector3(-.26,.0,1.),"head":.12,"spine":.05},
	"raise":{"la":Vector3(.22,.62,.72),"lf":Vector3(-.3,1.,.34),"ra":Vector3(.22,.62,.72),"rf":Vector3(-.3,1.,.34),"head":-.42,"spine":-.09},
	"wave":{"ra":Vector3(.82,.52,.2),"rf":Vector3(.12,1.,.12),"head":-.05,"spine":-.02},
	"cheer":{"la":Vector3(.5,.86,.22),"lf":Vector3(.12,1.,.1),"ra":Vector3(.5,.86,.22),"rf":Vector3(.12,1.,.1),"head":-.2,"spine":-.07},
	"clap":{"la":Vector3(.18,-.5,.66),"lf":Vector3(-.5,.5,.8),"ra":Vector3(.18,-.5,.66),"rf":Vector3(-.5,.5,.8)},
	"embrace":{"la":Vector3(.5,-.62,.75),"lf":Vector3(-.95,.1,.6),"ra":Vector3(.5,-.3,.9),"rf":Vector3(-.95,.16,.55),"head":.3,"spine":.13,"turn":.45},
	"comfort":{"ra":Vector3(.75,-.1,.55),"rf":Vector3(.2,-.05,1.),"head":.2,"turn":-.4},
	"kneel":{"lu":Vector3(.13,-.12,1.),"ll":Vector3(.02,-1.,-.06),"ru":Vector3(.06,-1.,.08),"rl":Vector3(.0,-.1,-1.),"lt":Vector3(.0,-.3,1.),"rt":Vector3(.0,-.3,-1.),"la":Vector3(.2,-.72,.55),"lf":Vector3(-.1,-.25,1.),"ra":Vector3(.2,-.95,.22),"rf":Vector3(-.12,-.75,.6),"spine":.17,"head":.24},
	"kneel_offer":{"lu":Vector3(.13,-.12,1.),"ll":Vector3(.02,-1.,-.06),"ru":Vector3(.06,-1.,.08),"rl":Vector3(.0,-.1,-1.),"lt":Vector3(.0,-.3,1.),"rt":Vector3(.0,-.3,-1.),"la":Vector3(.14,-.72,.7),"lf":Vector3(-.28,-.05,1.),"ra":Vector3(.14,-.72,.7),"rf":Vector3(-.28,-.05,1.),"spine":.1,"head":.1},
	"kneel_low":{"lu":Vector3(.12,-.62,.8),"ll":Vector3(.0,-.04,-1.),"ru":Vector3(.12,-.62,.8),"rl":Vector3(.0,-.04,-1.),"lt":Vector3(.0,-.04,-1.),"rt":Vector3(.0,-.04,-1.),"la":Vector3(.2,-.86,.45),"lf":Vector3(-.3,-.3,1.),"ra":Vector3(.2,-.86,.45),"rf":Vector3(-.3,-.3,1.),"spine":.24,"head":.3},
	"sit":{"lu":Vector3(.24,.52,1.),"ll":Vector3(-.05,-.62,.8),"ru":Vector3(.24,.62,.94),"rl":Vector3(-.05,-.78,.62),"lt":Vector3(.05,.1,1.),"rt":Vector3(.05,-.1,1.),"la":Vector3(.2,-.6,.7),"lf":Vector3(-.35,-.05,1.),"ra":Vector3(.2,-.6,.7),"rf":Vector3(-.35,-.05,1.),"spine":.21,"head":-.05},
	"bench":{"lu":Vector3(.13,-.1,1.),"ll":Vector3(.03,-1.,.12),"ru":Vector3(.13,-.1,1.),"rl":Vector3(.03,-1.,.12),"la":Vector3(.2,-.8,.4),"lf":Vector3(-.2,-.2,1.),"ra":Vector3(.2,-.8,.4),"rf":Vector3(-.2,-.2,1.),"spine":.1},
	"row":{"lu":Vector3(.13,-.1,1.),"ll":Vector3(.03,-1.,.3),"ru":Vector3(.13,-.1,1.),"rl":Vector3(.03,-1.,.3),"la":Vector3(.2,-.45,.8),"lf":Vector3(-.1,.05,1.),"ra":Vector3(.2,-.45,.8),"rf":Vector3(-.1,.05,1.),"spine":.16},
	"bow":{"la":Vector3(.16,-1.,.2),"lf":Vector3(-.2,-.8,.5),"ra":Vector3(.16,-1.,.2),"rf":Vector3(-.2,-.8,.5),"spine":.42,"head":.3},
	"grieve":{"la":Vector3(.2,-.42,.85),"lf":Vector3(-.42,1.,-.1),"ra":Vector3(.2,-.42,.85),"rf":Vector3(-.42,1.,-.1),"spine":.27,"head":.5},
	"heart":{"ra":Vector3(.3,-.7,.5),"rf":Vector3(-1.,.35,.42),"head":.1},
	"point":{"ra":Vector3(.2,.16,1.),"rf":Vector3(.02,.2,1.),"head":-.06},
	"shade":{"ra":Vector3(.62,.28,.72),"rf":Vector3(-.95,.56,.22),"head":-.08},
	"look_up":{"head":-.5,"spine":-.1},
	"look_down":{"head":.42,"spine":.08},
	"hands":{"la":Vector3(.62,-.9,.06),"lf":Vector3(.5,-.86,.12),"ra":Vector3(.62,-.9,.06),"rf":Vector3(.5,-.86,.12)},
	"cradle":{"la":Vector3(.26,-.8,.35),"lf":Vector3(-.85,.18,.7),"ra":Vector3(.26,-.7,.42),"rf":Vector3(-.8,.5,.6),"head":.33,"spine":.04},
	"lean":{"la":Vector3(.2,-.95,.25),"ra":Vector3(.18,-.62,.7),"rf":Vector3(.02,-.2,1.),"spine":.2,"head":-.08},
}
# The shipped standing clip keeps both fists at the chest. In a scene arms hang,
# unless a pose, a weapon or a lantern gives them something to do. "easy" is
# this rest asked for by name, also for somebody who still has a lantern.
const EASY={"la":Vector3(.17,-.97,.08),"lf":Vector3(.0,-.95,.26),"ra":Vector3(.17,-.97,.08),"rf":Vector3(.0,-.95,.26)}
const REST=.86
# Who may appear. kit adds something carried, cloth recolours the wrap.
# A scene can add its own row with c.cast_role(name, {...}).
# From sole to crown a man of .299 is .505 high, Joss .558, the navigator .645, a
# child .316. On the battlefield she is .806, a leader one finds at once. Beside
# Joss that made him a child with a beard. "fit" changes only the body, hers down
# and his up a little: the lens goes by the size, so every picture keeps its frame.
const ROLES={
	"person":{"rig":"guard","size":.299},
	"villager":{"rig":"guard","size":.299,"cloth":"mixed"},
	"brother":{"rig":"guard","size":.314,"fit":1.05,"cloth":Color(.34,.17,.035)},
	"younger":{"rig":"guard","size":.306,"cloth":Color(.035,.21,.19)},
	"elder":{"rig":"guard","size":.286,"cloth":Color(.27,.25,.2),"stoop":.2,"pace":.72},
	"mother":{"rig":"woman","size":.284,"cloth":Color(.3,.055,.04)},
	"woman":{"rig":"woman","size":.285,"cloth":"mixed"},
	"child":{"rig":"child","size":.194,"cloth":"mixed","head":1.24,"pace":1.12},
	"old_woman":{"rig":"woman","size":.27,"cloth":Color(.3,.27,.33),"stoop":.26,"pace":.68},
	"navigator":{"rig":"keeper","size":.46,"fit":.72},
	"guardian":{"rig":"guard","size":.299,"kit":true},
	"slinger":{"rig":"guard","size":.299,"kit":true},
	"mender":{"rig":"guard","size":.299,"kit":true},
	"hand":{"rig":"guard","size":.299,"kit":true},
}
const CLOTHS=[Color(.30,.15,.03),Color(.04,.17,.16),Color(.26,.06,.035),Color(.24,.22,.17),Color(.05,.09,.26),Color(.19,.20,.05),Color(.23,.09,.16)]
const PLANT={"mixamorig_LeftToeBase":0,"mixamorig_RightToeBase":0,"mixamorig_LeftFoot":1,"mixamorig_RightFoot":1,"mixamorig_LeftLeg":2,"mixamorig_RightLeg":2,"mixamorig_Hips":3}

const GroundSeat=preload("res://ground_seat.gd")
var c
var node
var model
var rig:Skeleton3D
var anim:AnimationPlayer
var role=""
var team=0
var p=Vector2.ZERO
var yaw=.0
var lift=.0
var size=.3
# How much of that size the body really has.
var fit=1.
var serial=0
var moving=false
# How fast a leg of a longer way was left, and when: the next one goes on from there.
var going=.0
var going_at=-1.
var token=0
var layers={}
var armed=false
var loose=false
# What the hands carry: a pair of shoes, a bowl, a spear.
var burden=null
var rest=REST
var holding=""
var lamp_power=1.
var boat=null
var seat=Vector3.ZERO
# The board under somebody who sits, see perch.gd. {} = no board, only the pose.
var perch={}
var waist=.0
var laid={}
var laid_to=Transform3D()
var stoop=.0
var pace=1.
var gaze=null
var hidden=false
# A star is never sent out of the picture for standing in the sight line.
var star=false
var seen=.0
var watch=1.
var goal_yaw=NAN
var meshes=[]
var cast=[]
# Hands that really touch something: "l" and "r" -> {"at": a point in the world,
# or a call that gives one, "w","goal","rate"}. See reach().
var grasp={}
# rig space
var limbs={}
var bones={}
var chest=-1
var neck=-1
var up=Vector3.UP
var front=Vector3.BACK
var across=Vector3.RIGHT
var into=Transform3D.IDENTITY
var rests={}
var base_y=.0
var clip="idle"
# What differs from the man, whose size every other number here is about.
const People=preload("res://people.gd")
var own=People.HIM

func _init(scene,kind,side,at,row,number):
	c=scene
	role=kind
	team=side
	p=at
	serial=number
	size=row.size
	fit=row.get("fit",1.)
	stoop=row.get("stoop",.0)
	pace=row.get("pace",1.)
	var g=c.g
	node=Node3D.new()
	node.name="Cast_"+kind+str(number)
	c.stage.add_child(node)
	if People.has(row.rig):row.erase("head")
	elif row.rig in People.FORMS:row.rig="guard"
	own=People.info(g,row.rig)
	model=g.asset(People.file(row.rig))
	node.add_child(model)
	model.scale=Vector3.ONE*size*fit*People.HIM.crown/own.crown
	rig=model.find_children("*","Skeleton3D",true,false)[0]
	anim=model.get_node("AnimationPlayer")
	anim.remove_animation_library("")
	anim.add_animation_library("",c.library(row.rig))
	var skin=model.find_children("*","MeshInstance3D",true,false)[0]
	skin.material_override=c.cloth(skin,row.rig,side,row.get("cloth"),number)
	armed=row.get("kit",false)
	if armed:
		var fake={"model":model,"anim":anim,"body":skin,"hero":false,"team":side,"role":kind,"attack_style":kind}
		g.craft.equip(fake,!g.expedition)
	meshes=model.find_children("*","GeometryInstance3D",true,false)
	anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	anim.speed_scale=1.
	anim.play("idle",.0)
	anim.advance(.37*(number%23))
	bind()
	if row.has("head"):
		var skull=rig.find_bone("mixamorig_Head")
		if skull>=0:rig.set_bone_pose_scale(skull,Vector3.ONE*row.head)
	place()

func bind():
	for side in ["Left","Right"]:
		var k=side.left(1).to_lower()
		for pair in [["a","Arm","ForeArm"],["f","ForeArm","Hand"],["u","UpLeg","Leg"],["l","Leg","Foot"],["t","Foot","ToeBase"]]:
			var a=rig.find_bone("mixamorig_"+side+pair[1])
			var b=rig.find_bone("mixamorig_"+side+pair[2])
			if a>=0 and b>=0:limbs[k+pair[0]]=[a,b,-1. if side=="Left" else 1.]
	chest=rig.find_bone("mixamorig_Spine1")
	neck=rig.find_bone("mixamorig_Head")
	var inverse:Basis=rig.global_basis.orthonormalized().transposed()*node.global_basis.orthonormalized()
	up=inverse.y
	front=inverse.z
	var left=rig.get_bone_global_pose(rig.find_bone("mixamorig_LeftArm")).origin
	var right=rig.get_bone_global_pose(rig.find_bone("mixamorig_RightArm")).origin
	across=inverse.x*(1. if (right-left).dot(inverse.x)>.0 else -1.)
	into=node.global_transform.affine_inverse()*rig.global_transform
	base_y=model.position.y
	rig.force_update_all_bone_transforms()
	for id in PLANT:
		var j=rig.find_bone(id)
		if j<0:continue
		var floor0=(into*rig.get_bone_global_pose(j).origin).y
		if PLANT[id]==2:floor0=size*fit*.115
		if PLANT[id]==3:floor0=size*fit*.2
		rests[j]=floor0

func set_pose(kind,secs=.7,weight=1.):
	for id in layers:
		if id!=kind:
			layers[id].goal=.0
			layers[id].rate=1./maxf(.05,secs)
	loose=kind=="easy"
	if kind in ["stand","easy"] or !POSES.has(kind) and !c.poses.has(kind):return
	if !layers.has(kind):layers[kind]={"w":.0,"goal":weight,"rate":1.,"born":c.t}
	layers[kind].goal=weight
	layers[kind].full=maxf(.01,weight)
	layers[kind].rate=1./maxf(.05,secs)
	if c.fast:snap_pose()

func add_pose(kind,secs=.7,weight=1.):
	var keep={}
	for id in layers:keep[id]=layers[id].goal
	set_pose(kind,secs,weight)
	for id in keep:
		if id==kind:continue
		# A skip has already dropped what was fading out.
		if !layers.has(id):layers[id]={"w":.0,"goal":.0,"rate":1./maxf(.05,secs),"born":c.t}
		layers[id].goal=keep[id]
	if c.fast:snap_pose()

func snap_pose():
	for id in layers.keys():
		layers[id].w=layers[id].goal
		if layers[id].w<=.0:layers.erase(id)
	rest=hang_goal()

func place():
	# Legs leave a board over its front edge. Who looks farther round than that
	# turns in the waist, see step().
	var hips=yaw
	waist=.0
	var k=sat()
	if k>.0:
		var ahead=perch.ways[0]
		if absf(angle_difference(perch.ways[1],yaw))<absf(angle_difference(ahead,yaw)):ahead=perch.ways[1]
		hips=lerp_angle(yaw,ahead+clampf(angle_difference(ahead,yaw),-Perch.SPREAD,Perch.SPREAD),k)
		waist=angle_difference(hips,yaw)
	if boat:
		var t:Transform3D=boat.node.transform
		var b=t.basis.orthonormalized()
		node.transform=Transform3D(b.rotated(b.y,PI*.5+hips),t*seat)
		p=c.w.coords(node.position)
		return
	var b=c.w.frame(p)
	var at=b.y*(c.w.R+maxf(.0,c.w.altitude(p))+.012+lift)
	node.transform=Transform3D(slope(b.rotated(b.y,hips)),at)

# 0..1: how much of the body is on that board now.
func sat()->float:
	if perch.is_empty() or perch.boat!=boat:return .0
	var k=.0
	for id in ["bench","row"]:
		if layers.has(id):k=maxf(k,layers[id].w)
	return smoothstep(.0,1.,k)

# Who sits on a hillside leans with it, else the legs hang over the drop.
func slope(b:Basis)->Basis:
	var row=layers.get("sit")
	# On both knees the legs lie behind, not in front.
	var low=layers.get("kneel_low")
	var knees=low!=null and (row==null or low.w>row.w)
	if knees:row=low
	if row==null or row.w<=.0 or absf(lift)>.02:return b
	var k=smoothstep(.0,1.,row.w)
	var ahead=Vector2(sin(yaw),cos(yaw))
	var side=Vector2(cos(yaw),-sin(yaw))
	var fore=.1 if knees else .24
	var rise=(c.w.altitude(p+ahead*fore)-c.w.altitude(p+ahead*(fore-.3)))/.30
	var roll=(c.w.altitude(p+side*.12)-c.w.altitude(p-side*.12))/.24
	b=b.rotated(b.x.normalized(),-clampf(atan(rise),-.5,.5)*k)
	return b.rotated(b.z.normalized(),clampf(atan(roll),-.35,.35)*k)

func spot(h=.45):
	return node.position+node.basis.y.normalized()*h*(size*fit/.299)

func hand_point():
	var l=rig.find_bone("mixamorig_LeftHand")
	var r=rig.find_bone("mixamorig_RightHand")
	var a=(rig.get_bone_global_pose(l).origin+rig.get_bone_global_pose(r).origin)*.5
	return rig.global_transform*a

func head_point():
	return rig.global_transform*rig.get_bone_global_pose(neck).origin if neck>=0 else spot(.55)

# The shipped people only run. Half a run laid over the idle pose limped: idle
# rests on one leg, so one foot always stepped short. This walk is built foot by
# foot instead. Each foot stands for STAND of the cycle and goes back under the
# body exactly as fast as the body goes forward, heel first and off over the toes;
# the other does the same half a cycle later. The legs reach for the feet, the
# arms and the back are the run's own, calmer.
const STAND=.61
const BEATS=32
func gait(name0:String="stroll",share:float=1.):
	var lib=anim.get_animation_library("")
	if lib.has_animation(name0):return
	var run:Animation=lib.get_animation("Running")
	var idle:Animation=lib.get_animation("idle")
	var turns={}
	var hips_path=NodePath()
	for j in run.get_track_count():
		var path=run.track_get_path(j)
		if run.track_get_type(j)==Animation.TYPE_ROTATION_3D:
			var mean=run.rotation_track_interpolate(j,.0)
			var sum=Vector4.ZERO
			for i in 38:
				var q=run.rotation_track_interpolate(j,run.length*i/38.)
				if q.dot(mean)<.0:q=-q
				sum+=Vector4(q.x,q.y,q.z,q.w)
			sum=sum.normalized()
			turns[str(path)]={"j":j,"mean":Quaternion(sum.x,sum.y,sum.z,sum.w),"bone":rig.find_bone(String(path.get_concatenated_subnames()))}
		elif str(path).ends_with("Hips"):hips_path=path
	if hips_path.is_empty():return
	for j in idle.get_track_count():
		var key=str(idle.track_get_path(j))
		if idle.track_get_type(j)==Animation.TYPE_ROTATION_3D and turns.has(key):turns[key].still=idle.rotation_track_interpolate(j,.6)
	var hip=rig.find_bone("mixamorig_Hips")
	var legs=[]
	for side in ["Left","Right"]:
		var row={}
		for id in ["UpLeg","Leg","Foot","ToeBase"]:row[id]=rig.find_bone("mixamorig_"+side+id)
		legs.append(row)
	# When does the run set its left foot down in front? The arms go with that.
	var lead=.0
	var far=-INF
	anim.play("Running",.0)
	for i in 38:
		anim.seek(run.length*i/38.,true)
		var z=(into*rig.get_bone_global_pose(legs[0].ToeBase).origin).z
		if z>far:
			far=z
			lead=run.length*i/38.
	anim.play("idle",.0)
	anim.seek(.6,true)
	var hang:Vector3=into*rig.get_bone_global_pose(hip).origin
	var joint=func(id):return into*rig.get_bone_global_pose(id).origin
	var thigh:float=joint.call(legs[0].UpLeg).distance_to(joint.call(legs[0].Leg))
	var shin:float=joint.call(legs[0].Leg).distance_to(joint.call(legs[0].Foot))
	var sole:float=joint.call(legs[0].Foot).distance_to(joint.call(legs[0].ToeBase))
	var ankle:float=(rests[legs[0].Foot]+rests[legs[1].Foot])*.5
	var ball:float=(rests[legs[0].ToeBase]+rests[legs[1].ToeBase])*.5
	var level=asin(clampf((ankle-ball)/sole,-.99,.99))
	var reach0=(thigh+shin)*.985
	var travel=(thigh+shin+ankle)*.90*share
	var wide=absf(joint.call(legs[0].UpLeg).x-joint.call(legs[1].UpLeg).x)*.5*.86
	var walk=Animation.new()
	walk.length=run.length
	walk.loop_mode=Animation.LOOP_LINEAR
	var out={}
	for key in turns:
		var j=walk.add_track(Animation.TYPE_ROTATION_3D)
		walk.track_set_path(j,NodePath(key))
		out[turns[key].bone]=j
	var ride=walk.add_track(Animation.TYPE_POSITION_3D)
	walk.track_set_path(ride,hips_path)
	# Seen from the side: where the ankle is and how the foot is tipped (+ toes up).
	var step_at=func(u:float)->Array:
		var tip=.0
		if u<STAND:
			var z=travel*(.5-u/STAND)
			if u<.10:tip=.30*(1.-smoothstep(.0,.10,u))
			elif u>.36:tip=-.62*smoothstep(.36,STAND+.03,u)
			if tip>=.0:return [z,ankle+tip*sole*.12,tip]
			return [z+sole*cos(level)-sole*cos(level-tip),ball+sole*sin(level-tip),tip]
		return []
	var off:Array=step_at.call(STAND-.0001)
	var down:Array=step_at.call(.0)
	for i in BEATS+1:
		var u=float(i%BEATS)/BEATS
		var time=walk.length*i/BEATS
		for key in turns:
			var row=turns[key]
			var q:Quaternion=run.rotation_track_interpolate(row.j,fposmod(lead+u*run.length,run.length))
			var base:Quaternion=row.mean
			var k=.45
			if "Hand" in key or "Head" in key or "Neck" in key:k=.2
			elif "ForeArm" in key:
				base=base.slerp(row.get("still",base),.72)
				k=.35
			elif "Shoulder" in key or "Arm" in key:
				base=base.slerp(row.get("still",base),.5)
				k=.5
			elif "Spine" in key:base=base.slerp(row.get("still",base),.25)
			rig.set_bone_pose_rotation(row.bone,(base*Quaternion.IDENTITY.slerp((row.mean.inverse()*q).normalized(),k)).normalized())
		# Highest over the standing leg, lowest when both feet are down.
		var beat=cos(TAU*2.*(u-STAND*.5))
		var side0=1. if joint.call(legs[0].UpLeg).x>.0 else -1.
		var at=Vector3(side0*wide*.16*cos(TAU*(u-STAND*.5)),hang.y,.0)
		rig.set_bone_pose_position(hip,into.affine_inverse()*at)
		var drop=(joint.call(legs[0].UpLeg).y+joint.call(legs[1].UpLeg).y)*.5-at.y
		var tall=sqrt(maxf(.0,reach0*reach0-travel*travel*.25))+ankle
		at.y=tall-drop+(reach0+ankle-tall)*(.18+.17*beat)
		rig.set_bone_pose_position(hip,into.affine_inverse()*at)
		for k in 2:
			var leg=legs[k]
			var v=fposmod(u+.5*k,1.)
			var foot:Array=step_at.call(v)
			if foot.is_empty():
				var s=(v-STAND)/(1.-STAND)
				var slow=-travel/STAND*(1.-STAND)*.55
				var h=[2.*s*s*s-3.*s*s+1.,s*s*s-2.*s*s+s,-2.*s*s*s+3.*s*s,s*s*s-s*s]
				foot=[off[0]*h[0]+slow*h[1]+down[0]*h[2]+slow*h[3],lerpf(off[1],down[1],smoothstep(.0,.8,s))+sole*.52*sin(PI*pow(s,.82)),lerpf(off[2],down[2],smoothstep(.0,.62,s))]
			var hold:Vector3=joint.call(leg.UpLeg)
			var goal=Vector3((side0 if k==0 else -side0)*wide,foot[1],foot[0])
			var line:Vector3=goal-hold
			var long=minf(line.length(),(thigh+shin)*.998)
			line=line.normalized()
			var bend=acos(clampf((thigh*thigh+long*long-shin*shin)/(2.*thigh*long),-1.,1.))
			var fore=(Vector3.BACK-line*line.z).normalized()
			var knee=line*cos(bend)+fore*sin(bend)
			var home:Basis=into.basis.orthonormalized().transposed()
			aim(leg.UpLeg,leg.Leg,home*knee,1.)
			aim(leg.Leg,leg.Foot,home*(goal-hold-knee*thigh).normalized(),1.)
			var pitch=foot[2]-level
			aim(leg.Foot,leg.ToeBase,home*Vector3((side0 if k==0 else -side0)*.13,sin(pitch),cos(pitch)).normalized(),1.)
			if foot[2]<.0:
				# The toes stay on the ground while the heel comes up.
				var parent:Basis=rig.get_bone_global_pose(leg.Foot).basis.orthonormalized()
				var turn=Quaternion((parent.transposed()*(home*Vector3.RIGHT)).normalized(),foot[2])
				rig.set_bone_pose_rotation(leg.ToeBase,(turn*rig.get_bone_pose_rotation(leg.ToeBase)).normalized())
		for key in turns:walk.rotation_track_insert_key(out[turns[key].bone],time,rig.get_bone_pose_rotation(turns[key].bone).normalized())
		walk.position_track_insert_key(ride,time,rig.get_bone_pose_position(hip))
	walk.set_meta("reach",travel/STAND*.5*.299/size)
	lib.add_animation(name0,walk)
	anim.play("idle",.0)

func aim(bone,child,dir,weight):
	var parent=rig.get_bone_parent(bone)
	if parent<0 or weight<=.001:return
	var axis=(rig.get_bone_global_pose(parent).basis.orthonormalized().transposed()*dir.normalized()).normalized()
	var now:Quaternion=rig.get_bone_pose_rotation(bone).normalized()
	var line:Vector3=now*rig.get_bone_pose_position(child).normalized()
	if line.length_squared()<.9:return
	line=line.normalized()
	if line.dot(axis)<-.999:axis=(axis+front*.02).normalized()
	rig.set_bone_pose_rotation(bone,now.slerp((Quaternion(line,axis)*now).normalized(),weight))

func swing(id,t,limb,v:Vector3)->Vector3:
	var s=serial*1.7
	match id:
		"wave":
			if limb=="rf":v.x+=.62*sin(t*7.4+s)
			elif limb=="ra":v.y+=.06*sin(t*7.4+s)
		"cheer":
			var beat=.5+.5*sin(t*6.1+s)
			if limb.ends_with("a"):v.y-=.34*beat*beat
			else:v.x+=.12*sin(t*6.1+s)
		"clap":
			var beat=absf(sin(t*5.6+s))
			if limb.ends_with("f"):v.x+=.52*beat
		"raise","hold","offer":v.y+=.025*sin(t*1.7+s)
		"row":
			var pull=sin(t*2.1)
			if limb.ends_with("a"):v+=Vector3(.0,-.2*pull,-.5*pull-.2)
			elif limb.ends_with("f"):v.y+=.18*pull
		"embrace":v.y+=.03*sin(t*1.3)
	return v

func bend(id,t,v):
	if id=="row":return v+.24*sin(t*2.1+PI)
	if id=="grieve":return v+.028*sin(t*3.1+serial)
	if id=="embrace":return v+.018*sin(t*1.3)
	return v

# Nobody walks on the spot. Whatever stopped a walk (the end of the scene, a skip,
# a change of plan), legs that carry a body nowhere come to rest.
var spot0=Vector2.INF
var still=.0
func no_treadmill(dt):
	if dt<=.0:return
	if clip!="stroll" and clip!="Running":
		still=.0
		spot0=p
		return
	still=still+dt if p.distance_to(spot0)<.03*dt else .0
	spot0=p
	if still<.16:return
	still=.0
	moving=false
	anim.speed_scale=1.
	go("idle")

func step(dt):
	if hidden:return
	place_heading(dt)
	place()
	no_treadmill(dt)
	anim.advance(dt)
	var t=c.t
	var spine=stoop
	var nod=-stoop*.6
	var turn=.0
	var planted=stoop>.0
	var sits=sat()
	var twisted=clampf(waist,-.8,.8)
	if absf(twisted)>.001:
		turn=waist-twisted
		for id in ["mixamorig_Spine","mixamorig_Spine1","mixamorig_Spine2"]:
			var j=rig.find_bone(id)
			if j>=0:twist(j,twisted/3.)
	for id in layers.keys():
		var row=layers[id]
		row.w=move_toward(row.w,row.goal,dt*row.rate)
		if row.w<=.0 and row.goal<=.0:
			layers.erase(id)
			continue
		var k=smoothstep(.0,1.,row.w)
		var pose=c.poses.get(id,POSES.get(id,{}))
		spine+=bend(id,t,pose.get("spine",.0))*k
		nod+=pose.get("head",.0)*k
		turn+=pose.get("turn",.0)*k
	if absf(spine)>.001 and chest>=0:tilt(chest,spine)
	if gaze!=null:
		seen=move_toward(seen,watch,dt*1.4)
		if seen<=.0 and watch<=.0:gaze=null
	if gaze!=null and neck>=0:
		var target=c.point_of(gaze)
		if target!=null:
			var d=(node.basis.orthonormalized().transposed()*(target-head_point())).normalized()
			if twisted==.0:turn+=clampf(atan2(d.x,maxf(.05,d.z)),-.95,.95)*seen
			else:turn=lerpf(turn,clampf(angle_difference(twisted,atan2(d.x,d.z)),-.95,.95),seen)
			nod+=clampf(-asin(clampf(d.y,-1.,1.)),-.6,.5)*.8*seen
	if neck>=0 and (absf(nod)>.001 or absf(turn)>.001):
		tilt(neck,nod)
		if absf(turn)>.001:twist(neck,turn)
	hang(dt)
	var deep=kneel_down() if sits<=.0 else .0
	if deep>.0:planted=true
	for id in layers:
		var k=smoothstep(.0,1.,layers[id].w)
		var pose=c.poses.get(id,POSES.get(id,{}))
		# Thighs before shins, upper arms before hands.
		for limb in ["la","ra","lf","rf","lu","ru","ll","rl","lt","rt"]:
			if !pose.has(limb) or !limbs.has(limb):continue
			if deep>.0 and id in KNEELS and limb[1] in ["u","l","t"]:continue
			var v=swing(id,t,limb,pose[limb])
			var part=limbs[limb]
			var way:Vector3=across*part[2]*v.x+up*v.y+front*v.z
			if twisted!=.0 and limb[1] in ["a","f"]:way=way.rotated(up,twisted)
			aim(part[0],part[1],way,k)
			if limb.ends_with("u"):planted=true
	if sits>.0:sit_down(sits)
	elif planted:settle(deep)
	elif model.position.y!=base_y:model.position.y=base_y
	if sidestep or !tread.is_empty():side_steps(dt)
	if sits<=.0 and !perch.is_empty():
		model.position.x=.0
		model.position.z=.0
		if moving:perch={}
	if !grasp.is_empty():touch(dt)
	var low=knees_up()
	if low>.0 and !c.Ground.wild:
		GroundSeat.lay(self,low)
		if !grasp.is_empty():touch(.0)

# --- small steps ------------------------------------------------------------
# A walk only goes forward. Whoever works on something in front of them and moves
# along it (a stick in the ashes, a broom) steps sideways or back: each foot stays
# where it was put until the body has left it behind, then it is lifted across.
var sidestep=false
var tread={}
var tread_p=Vector3.ZERO
var tread_v=Vector3.ZERO
var tread_w=.0
func side_steps(dt):
	if !limbs.has("lt") or !limbs.has("rt"):return
	var k=size/.299
	var b:Basis=node.basis.orthonormalized()
	var fresh=tread.is_empty()
	if fresh:
		tread_p=node.position
		tread_v=Vector3.ZERO
		tread_w=.0
	tread_w=move_toward(tread_w,1. if sidestep else .0,dt*6.)
	if tread_w<=.0 and !sidestep:
		tread={}
		return
	if dt>.0:tread_v=tread_v.lerp((node.position-tread_p)/dt,1.-exp(-dt*12.))
	tread_p=node.position
	var pace0=tread_v.length()
	var worst=""
	var most=.0
	var lifted=false
	for side in ["l","r"]:
		var ankle:Vector3=into*rig.get_bone_global_pose(limbs[side+"t"][0]).origin
		var hip:Vector3=into*rig.get_bone_global_pose(limbs[side+"u"][0]).origin
		var home:Vector3=node.position+b.x*hip.x*1.12+b.z*(.0 if !fresh else ankle.z)
		if fresh:
			tread[side]={"at":node.position+b.x*ankle.x+b.z*ankle.z,"yaw":yaw,"k":1.,"up":.0}
		var row=tread[side]
		row.home=home
		if row.k<1.:
			row.k=minf(1.,row.k+dt/row.secs)
			var x=smoothstep(.0,1.,row.k)
			var goal=home+(tread_v*row.secs*.8).limit_length(.10*k)
			row.at=row.from.lerp(goal,x)
			row.yaw=lerp_angle(row.turn,yaw,x)
			row.up=sin(PI*row.k)*(.022+.03*minf(1.,pace0*2.))*k
			lifted=lifted or row.k<1.
		var miss=row.at.distance_to(home)/k+.07*absf(angle_difference(row.yaw,yaw))
		if miss>most:
			most=miss
			worst=side
	if !lifted and most>.034:
		var row=tread[worst]
		row.from=row.at
		row.turn=row.yaw
		row.k=.0
		row.secs=clampf(.25-.16*pace0,.13,.25)
	# Knees give a little, so that both feet reach.
	model.position.y-=.013*k*tread_w
	for side in ["l","r"]:
		var row=tread[side]
		var sole:float=rests.get(limbs[side+"t"][0],.03*k)
		var q:Vector3=row.at
		var land=c.w.altitude(c.w.coords(q))
		q=q.normalized()*(c.w.R+maxf(.0,land)+.012+lift+sole+row.up)
		var to:Transform3D=(node.transform.orthonormalized()*into).affine_inverse()
		var h:Vector3=rig.get_bone_global_pose(limbs[side+"u"][0]).origin
		var j:Vector3=rig.get_bone_global_pose(limbs[side+"l"][0]).origin
		var a:Vector3=rig.get_bone_global_pose(limbs[side+"l"][1]).origin
		var toe:Vector3=rig.get_bone_global_pose(limbs[side+"t"][1]).origin-a
		toe=toe.rotated(up,angle_difference(yaw,row.yaw)*tread_w)
		# into was measured with the model on its own floor.
		var goal:Vector3=to*q-up*((model.position.y-base_y)/into.basis.y.length())
		var thigh=h.distance_to(j)
		var shin=j.distance_to(a)
		var far=clampf(goal.distance_to(h),absf(thigh-shin)+.02*thigh,(thigh+shin)*.998)
		var n=(goal-h).normalized()
		var x=(thigh*thigh+far*far-shin*shin)/(2.*far)
		var fore=(front+across*limbs[side+"u"][2]*.12).slide(n).normalized()
		var knee=n*x+fore*sqrt(maxf(.0,thigh*thigh-x*x))
		aim(limbs[side+"u"][0],limbs[side+"u"][1],knee,tread_w)
		aim(limbs[side+"l"][0],limbs[side+"l"][1],n*far-knee,tread_w)
		aim(limbs[side+"t"][0],limbs[side+"t"][1],toe,tread_w)

# Still getting up: legs that kneel or sit carry nobody anywhere.
func rising()->bool:
	for id in layers:
		if layers[id].goal<=.0 and layers[id].w>.12 and c.poses.get(id,POSES.get(id,{})).has("lu"):return true
	return false

# How much of the body sits on the ground: the poses with the knees above the hips.
func knees_up()->float:
	var k=.0
	for id in layers:
		var v=c.poses.get(id,POSES.get(id,{})).get("lu")
		if v!=null and v.y>.2:k=maxf(k,smoothstep(.0,1.,layers[id].w))
	return k

# Palms go to these points and stay there while the body moves. null = that hand
# does what the pose says. let_go() gives both back to the pose.
func reach(left,right,secs=.6):
	for row in [["l",left],["r",right]]:
		if row[1]==null:continue
		var now=grasp.get(row[0],{"w":.0})
		grasp[row[0]]={"at":row[1],"w":1. if c.fast else now.w,"goal":1.,"rate":1./maxf(.02,secs)}

func let_go(secs=.6):
	for k in grasp:
		grasp[k].goal=.0
		grasp[k].rate=1./maxf(.02,secs)
	if c.fast:grasp.clear()

func touch(dt):
	var to:Transform3D=rig.global_transform.affine_inverse()
	for k in grasp.keys():
		var row=grasp[k]
		row.w=move_toward(row.w,row.goal,dt*row.rate)
		if row.w<=.0 and row.goal<=.0:
			grasp.erase(k)
			continue
		var target=row.at.call() if row.at is Callable else row.at
		if target==null or !limbs.has(k+"a") or !limbs.has(k+"f"):continue
		var arm=limbs[k+"a"]
		var fore=limbs[k+"f"]
		var a:Vector3=rig.get_bone_global_pose(arm[0]).origin
		var elbow:Vector3=rig.get_bone_global_pose(fore[0]).origin
		var wrist:Vector3=rig.get_bone_global_pose(fore[1]).origin
		var upper=a.distance_to(elbow)
		# The palm lies a third of a forearm behind the wrist.
		var lower=elbow.distance_to(wrist)*1.32
		var d:Vector3=to*target-a
		var far=clampf(d.length(),absf(upper-lower)+.02*upper,(upper+lower)*.998)
		var n=d.normalized()
		var out=(across*arm[2]*.7-up*.8-front*.25).slide(n).normalized()
		var x=clampf((upper*upper+far*far-lower*lower)/(2.*upper*far),-1.,1.)
		var bent=n*x+out*sqrt(1.-x*x)
		var s=smoothstep(.0,1.,row.w)
		aim(arm[0],arm[1],bent,s)
		aim(fore[0],fore[1],n*far-bent*upper,s)

func hang_goal()->float:
	if armed or clip=="Running":return .0
	if is_instance_valid(burden) and burden.get_meta("held",false):return .0
	return REST if loose or !c.carries(self) else .0

func hang(dt):
	rest=move_toward(rest,hang_goal(),dt*1.6)
	if rest<=.0:return
	# A walk swings them a little, each against its own leg.
	var pace0=.0
	if clip=="stroll" and limbs.has("lu") and limbs.has("ru"):
		var l=rig.get_bone_global_pose(limbs.lu[1]).origin-rig.get_bone_global_pose(limbs.lu[0]).origin
		var r=rig.get_bone_global_pose(limbs.ru[1]).origin-rig.get_bone_global_pose(limbs.ru[0]).origin
		pace0=clampf((l.normalized()-r.normalized()).dot(front)*.42,-.3,.3)
	for limb in ["la","ra","lf","rf"]:
		if !limbs.has(limb):continue
		var v:Vector3=EASY[limb]
		v.z-=pace0*(1. if limb[0]=="l" else -1.)
		if limb[1]=="a":v.x=own.easy
		var part=limbs[limb]
		var way:Vector3=across*part[2]*v.x+up*v.y+front*v.z
		if waist!=.0:way=way.rotated(up,clampf(waist,-.8,.8))
		aim(part[0],part[1],way,rest)

func tilt(bone,angle):
	var parent=rig.get_bone_parent(bone)
	var axis=(rig.get_bone_global_pose(parent).basis.orthonormalized().transposed()*front.cross(up)).normalized()
	rig.set_bone_pose_rotation(bone,(Quaternion(axis,-angle)*rig.get_bone_pose_rotation(bone)).normalized())

func twist(bone,angle):
	var parent=rig.get_bone_parent(bone)
	var axis=(rig.get_bone_global_pose(parent).basis.orthonormalized().transposed()*up).normalized()
	rig.set_bone_pose_rotation(bone,(Quaternion(axis,angle)*rig.get_bone_pose_rotation(bone)).normalized())

# Seat on the wood, knees past its edge, shins in front of it, soles down.
func sit_down(k:float):
	var body=meshes.filter(func(m):return m is MeshInstance3D and m.skin!=null)
	var flesh=Perch.body(rig,body[0]) if !body.is_empty() else {}
	var to:Transform3D
	if boat:to=Transform3D(Basis(Vector3.UP,PI*.5+yaw-waist),seat)
	else:
		# Somebody who shakes with laughter is lifted a little, his bench is not.
		var xf:Transform3D=node.global_transform
		to=perch.node.global_transform.affine_inverse()*Transform3D(xf.basis,xf.origin-xf.basis.y.normalized()*lift)
	var hip=[limbs.lu,limbs.ru].map(func(q):return into*rig.get_bone_global_pose(q[0]).origin)
	if flesh.is_empty():laid={}
	elif laid.is_empty() or !laid_to.is_equal_approx(to):
		laid=Perch.lay(perch,to,hip,flesh,into.basis.y.length())
		laid_to=to
	settle()
	if laid.is_empty():return
	var mid:Vector3=(hip[0]+hip[1])*.5
	var from=Vector3(.0,model.position.y-base_y,.0)
	var shift=from.lerp(Vector3(.0,laid.hip.y-mid.y,laid.hip.x-mid.z),k)
	model.position=Vector3(.0,base_y,.0)+shift
	var turned:Basis=into.basis.orthonormalized().transposed()
	for i in 2:
		var side="lr"[i]
		var out=(1. if hip[i].x>mid.x else -1.)
		var h:Vector3=hip[i]+Vector3(.0,laid.hip.y-mid.y,laid.hip.x-mid.z)
		var knee=Vector3(h.x+out*.1*flesh.thigh*into.basis.y.length(),laid.knee.y,laid.knee.x)
		var foot=Vector3(knee.x+out*.01,laid.feet[i].y,laid.feet[i].x)
		aim(limbs[side+"u"][0],limbs[side+"u"][1],turned*(knee-h),k)
		aim(limbs[side+"l"][0],limbs[side+"l"][1],turned*(foot-knee),k)
		if !limbs.has(side+"t"):continue
		# Flat on the boards, or hanging a little when nothing is under it.
		var toe=Vector3(out*.12*flesh.toe.x,flesh.toe.y,flesh.toe.x)
		if laid.free:toe=toe.rotated(Vector3.RIGHT,.4)
		aim(limbs[side+"t"][0],limbs[side+"t"][1],turned*toe,k)

# Whatever is lowest carries the weight: a sole, a knee or the seat.
func settle(deep:float=.0):
	var low=INF
	for j in rests:
		low=minf(low,(into*rig.get_bone_global_pose(j).origin).y-rests[j])
	if low==INF:return
	model.position.y=base_y-low
	if deep<=.0:return
	# On the knees it is the skin itself that touches.
	var skin=Perch.contacts(rig,flesh_of())
	var long:Dictionary=Perch.body(rig,flesh_of())
	var unit=into.basis.y.length()
	var lows={}
	# On the way down only the height is right. The rest waits for the last inch.
	var fit=smoothstep(.95,1.,maxf(1.-absf(deep-1.),deep-1.))
	var measure=func(side):
		var seen0={}
		lows[side]=[Perch.lowest(rig,into,skin[side].knee,seen0),Perch.lowest(rig,into,skin[side].foot,seen0)]
	var put=func(side):
		for part in ["u","l","t"]:
			var limb=side+part
			var v:Vector3=knee_legs[limb]
			aim(limbs[limb][0],limbs[limb][1],across*limbs[limb][2]*v.x+up*v.y+front*v.z,fit)
		measure.call(side)
	measure.call("r")
	measure.call("l")
	# Breath and gait turn the hips a little: the shins that lie down make up for
	# it first, then the left thigh, until everything that should touches.
	for side in ["r","l"] if knee_both else ["r"]:
		var miss=lows[side][1]-lows[side][0]-knee_rear
		if absf(miss)>.001 and fit>.0:
			var more=clampf(miss/(long.shin*unit),-.3,.3)
			knee_legs[side+"l"]=pitched(knee_legs[side+"l"],more)
			knee_legs[side+"t"]=pitched(knee_legs[side+"t"],more)
			put.call(side)
	var right:float=minf(lows.r[0],lows.r[1]-knee_rear)
	var left:float=minf(lows.l[0],lows.l[1])
	var miss=left-right-knee_step
	if absf(miss)>.001 and fit>.0:
		var v:Vector3=knee_legs.lu.normalized()
		knee_legs.lu=pitched(v,clampf(miss/(long.thigh*unit*maxf(.4,absf(v.z))),-.3,.3))
		put.call("l")
		left=minf(lows.l[0],lows.l[1])
	# On the way somebody stands on one leg and the other gives way: up from one
	# knee on the boot in front, from one knee to both on the knee that is down.
	# Never on the tip of the boot that is being drawn along, that is a hop.
	var stands=minf(right,left-knee_step)
	if !layers.has("sit"):
		if deep<1.:
			# Almost up and already walking, both legs carry again in turn.
			var other:float=minf(stands,lows.r[1]-knee_rear)
			stands=minf(lerpf(other,left-knee_step,smoothstep(.1,.6,deep)),lows.r[0])
			give("r",stands+knee_rear,skin,lows)
		elif deep<2.:
			stands=minf(right,lows.l[0]-knee_step)
			give("l",stands+knee_step,skin,lows)
	model.position.y=lerpf(model.position.y,base_y-stands+knee_floor,smoothstep(.0,.3,deep))

# A leg that carries nothing bends until its boot is no lower than this.
func give(side:String,ground:float,skin:Dictionary,lows:Dictionary):
	for again in 3:
		var miss:float=ground-lows[side][1]
		if miss<.0005:return
		var h:Vector3=rig.get_bone_global_pose(limbs[side+"u"][0]).origin
		var k:Vector3=rig.get_bone_global_pose(limbs[side+"l"][0]).origin
		var a:Vector3=rig.get_bone_global_pose(limbs[side+"l"][1]).origin
		var toe:Vector3=rig.get_bone_global_pose(limbs[side+"t"][1]).origin-a
		var thigh=h.distance_to(k)
		var shin=k.distance_to(a)
		var goal=a+up*miss/into.basis.y.length()
		var far=clampf(goal.distance_to(h),absf(thigh-shin)+.02*thigh,(thigh+shin)*.998)
		var n=(goal-h).normalized()
		var out=(k-h).slide(n)
		out=(out if out.length()>.02*thigh else front.slide(n)).normalized()
		var x=(thigh*thigh+far*far-shin*shin)/(2.*far)
		var knee=h+n*x+out*sqrt(maxf(.0,thigh*thigh-x*x))
		aim(limbs[side+"u"][0],limbs[side+"u"][1],knee-h,1.)
		aim(limbs[side+"l"][0],limbs[side+"l"][1],h+n*far-knee,1.)
		aim(limbs[side+"t"][0],limbs[side+"t"][1],toe,1.)
		lows[side][1]=Perch.lowest(rig,into,skin[side].foot,{})

func flesh_of()->MeshInstance3D:
	for m in meshes:
		if m is MeshInstance3D and m.skin!=null:return m
	return null

const KNEELS=["kneel","kneel_offer","kneel_low"]
# How far down somebody is: 0 stands, 1 on one knee, 2 on both. Nobody sinks onto
# both at once or gets up from both, so on the way there is always the one knee.
func kneel_down()->float:
	var deep=.0
	for id in KNEELS:
		if layers.has(id):deep+=smoothstep(.0,1.,layers[id].w/layers[id].get("full",1.))*(2. if id=="kneel_low" else 1.)
	deep=minf(deep,2.)
	if deep<=.0:return .0
	var one=kneel_legs("kneel")
	if one.is_empty():return .0
	var bones0=["lu","ru","ll","rl","lt","rt"]
	var turns=[bones0.map(func(limb):return rig.get_bone_pose_rotation(limbs[limb][0]))]
	var sets=[one]
	var share=[knee_floor,knee_step,knee_rear]
	if deep>1.:
		sets.append(kneel_legs("kneel_low"))
		if deep<1.5:
			knee_legs=one
			knee_both=false
		knee_floor=lerpf(share[0],knee_floor,deep-1.)
	knee_step=share[1]*(deep if deep<1. else 2.-deep)
	knee_rear=share[2]*(deep if deep<1. else 2.-deep)
	for legs in sets:
		for i in 6:rig.set_bone_pose_rotation(limbs[bones0[i]][0],turns[0][i])
		for limb in bones0:
			var v:Vector3=legs[limb]
			aim(limbs[limb][0],limbs[limb][1],across*limbs[limb][2]*v.x+up*v.y+front*v.z,1.)
		turns.append(bones0.map(func(limb):return rig.get_bone_pose_rotation(limbs[limb][0])))
	var from=1 if deep>1. else 0
	for i in 6:rig.set_bone_pose_rotation(limbs[bones0[i]][0],(turns[from][i] as Quaternion).slerp(turns[from+1][i],deep-from))
	return deep

static var knelt={}
# The ground under the right knee, and how much higher it is under the left leg.
var knee_floor=.0
var knee_step=.0
var knee_rear=.0
var knee_both=false
var knee_legs={}
# Directions of the legs for a kneeling pose, on the ground that is there now.
func kneel_legs(id)->Dictionary:
	var m=flesh_of()
	if m==null or !limbs.has("lt") or !limbs.has("rt"):return {}
	var skin=Perch.contacts(rig,m)
	if skin.is_empty():return {}
	var key=[m.mesh,id=="kneel_low"]
	if !knelt.has(key):knelt[key]=lay_knees(key[1],skin,Perch.body(rig,m))
	var out:Dictionary=knelt[key].duplicate()
	knee_legs=out
	knee_step=.0
	knee_rear=.0
	knee_both=key[1]
	# The frame of an actor on land floats a little, see place().
	knee_floor=.0 if boat or absf(lift)>.02 else -.015
	if key[1] or boat or absf(lift)>.02:return out
	# One knee and one boot, and the ground rarely the same height under both.
	var flesh=Perch.body(rig,m)
	var unit=into.basis.y.length()
	var ahead=Vector2(sin(yaw),cos(yaw))
	var side=Vector2(cos(yaw),-sin(yaw))*.3*size*fit
	var here=maxf(.0,c.w.altitude(p))
	var under=c.w.altitude(p-side)
	var fore=clampf((c.w.altitude(p+side+ahead*flesh.thigh*unit)-under)/(flesh.thigh*unit),-.5,.5)
	var rear=clampf((c.w.altitude(p-side-ahead*flesh.shin*unit)-under)/(flesh.shin*unit),-.5,.5)
	knee_floor+=clampf(under-here,-.1,.1)
	knee_step=fore*flesh.thigh*unit
	knee_rear=rear*flesh.shin*unit
	out.lu=pitched(out.lu,-asin(fore))
	out.rl=pitched(out.rl,-asin(rear))
	out.rt=pitched(out.rt,-asin(rear))
	return out

# down = how much farther a limb points at the ground, forward or back.
static func pitched(v:Vector3,down:float)->Vector3:
	return v.rotated(Vector3.RIGHT,down*signf(v.z))

# Once for every body: which angles put knee and boot on one level.
func lay_knees(both:bool,skin:Dictionary,flesh:Dictionary)->Dictionary:
	var keep={}
	for limb in ["lu","ru","ll","rl","lt","rt"]:keep[limb]=rig.get_bone_pose_rotation(limbs[limb][0])
	var pose=POSES["kneel_low" if both else "kneel"]
	var out={}
	# From the same start as in step(), or thigh and shin come out twisted another way.
	var put=func(side,thigh,shin,boot):
		var way={"u":thigh,"l":shin,"t":boot}
		for part in way:rig.set_bone_pose_rotation(limbs[side+part][0],keep[side+part])
		for part in way:
			var v:Vector3=way[part]
			out[side+part]=v
			aim(limbs[side+part][0],limbs[side+part][1],across*limbs[side+part][2]*v.x+up*v.y+front*v.z,1.)
	var low=func(side,what):return Perch.lowest(rig,into,skin[side][what],{})
	for side in ["l","r"] if both else ["r"]:
		# The shin lies back, the boot on its laces, as low as the knee.
		var span=[-.7,.7]
		for i in 14:
			var a=(span[0]+span[1])*.5
			put.call(side,pose[side+"u"],Vector3(.0,-sin(a),-cos(a)),Vector3(.0,-sin(a+.12),-cos(a+.12)))
			span[1 if low.call(side,"foot")<low.call(side,"knee") else 0]=a
	if !both:
		# The other boot stands flat where the knee is.
		var ground=low.call("r","knee")
		var span=[-1.,1.]
		for i in 14:
			var a=(span[0]+span[1])*.5
			put.call("l",Vector3(.13,-sin(a),cos(a)),pose.ll,Vector3(.12*flesh.toe.x,flesh.toe.y,flesh.toe.x))
			span[1 if low.call("l","foot")<ground else 0]=a
	for limb in keep:rig.set_bone_pose_rotation(limbs[limb][0],keep[limb])
	return out

func place_heading(dt):
	if is_nan(goal_yaw):return
	yaw=lerp_angle(yaw,goal_yaw,1.-exp(-dt*5.2))
	if absf(angle_difference(yaw,goal_yaw))<.004:
		yaw=goal_yaw
		goal_yaw=NAN

# Playback rate that keeps the planted foot still on the ground.
func tempo(speed,run):
	var walk=anim.get_animation(walk_clip()) if anim.has_animation(walk_clip()) else null
	if run or walk==null:return clampf(speed*.75/1.1*(.299/(model.scale.x*own.leg)),.2,1.9)
	return clampf(speed*walk.length/maxf(.05,2.*walk.get_meta("reach",.2)*size/.299),.25,2.2)

# Old legs take shorter steps, not slower ones.
func walk_clip()->String:
	return "stroll_short" if pace<.85 else "stroll"

func hurries(speed)->bool:
	gait(walk_clip(),.74 if walk_clip()!="stroll" else .86 if role=="navigator" else 1.)
	return tempo(speed,false)>1.75

# Into a run where the legs can't keep up walking, and back only well below that.
func step_kind(speed)->String:
	gait(walk_clip(),.74 if walk_clip()!="stroll" else .86 if role=="navigator" else 1.)
	return "Running" if tempo(speed,false)>(1.35 if clip=="Running" else 1.85) else "stroll"

func go(kind):
	if clip==kind:return
	clip=kind
	if kind=="stroll":
		kind=walk_clip()
		gait(kind,.74 if kind!="stroll" else .86 if role=="navigator" else 1.)
	if !anim.has_animation(kind):kind="Running" if kind!="idle" else "idle"
	anim.play(kind,.28)
	# Off on the foot that stood behind: idle rests with the right one in front.
	# Everybody has their own step: nobody marches in time with the next one.
	var own_beat=fposmod(serial*.618,1.)
	if kind.begins_with("stroll"):anim.seek(anim.get_animation(kind).length*((.55 if serial%2 else .05)+.12*own_beat),false)
	elif kind=="Running":anim.seek(anim.get_animation(kind).length*own_beat,false)

func set_visible(on):
	hidden=!on
	node.visible=on
