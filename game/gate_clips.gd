extends RefCounted

# Two movements for the people at the gate of a prison (prison.gd), baked once
# against the real skeleton with the same two-bone solution as the punches
# (bow_clips.gd, here s). A figure is 1 / .299 as large as in the game.
#   heave   both hands on the bar, sink, pull it up and out, let it fall back
#   recoil  the lock has given: hands off and two short steps backwards
const BEAT=46       # ticks from one pull to the next
const PEAK=19       # the bar is highest
const DOWN=22       # and back on its peg
const BACK=.30      # metres a recoil leads backwards
const LONG=22       # ticks it takes
const REACH=.46     # feet to the middle of the bar
const HIGH=1.47     # the bar over the ground
# Metres the ground under somebody lies lower than under the gate, a clip each.
const LOW=[-.10,-.05,.0,.05,.10]

static func labels()->Array:
	return ["recoil"]+range(LOW.size()).map(func(i):return "heave"+str(i))

# The clip for somebody who stands that much lower than the gate.
static func fit(low:float)->String:
	return "heave"+str(clampi(roundi((low-LOW[0])/.05),0,LOW.size()-1))

# How far the bar is pulled out, 0 to 1, and how it shakes once it has dropped.
static func pull(p:float)->float:
	return smoothstep(6.,float(PEAK)-1.,p)*(1.-smoothstep(PEAK+.5,float(DOWN),p))

static func rattle(p:float)->float:
	return .0 if p<DOWN else exp(-.17*(p-DOWN))*sin((p-DOWN)*1.1)

# Share of BACK covered t ticks after the lock gave.
static func slid(t:float)->float:
	var k=clampf(t/17.,.0,1.)
	return 1.-(1.-k)*(1.-k)

static func bake(s,idle:Animation,kind:String)->Animation:
	var low:float=.0 if kind=="recoil" else LOW[int(kind.right(1))]/.299
	var pulls=kind!="recoil"
	var step=2.
	var n=int((BEAT if pulls else LONG)/step)
	var keys=[]
	for j in n+1:keys.append(heave(s,j*step,low) if pulls else recoil(s,j*step))
	var anim=Animation.new()
	anim.length=n*step*.025
	if pulls:anim.loop_mode=Animation.LOOP_LINEAR
	for t in idle.get_track_count():
		var type=idle.track_get_type(t)
		if type not in [Animation.TYPE_POSITION_3D,Animation.TYPE_ROTATION_3D,Animation.TYPE_SCALE_3D]:continue
		var path=idle.track_get_path(t)
		if !path.get_subname_count():continue
		var i=s.rig.find_bone(String(path.get_subname(0)))
		if i<0:continue
		var chan=anim.add_track(type)
		anim.track_set_path(chan,path)
		if type==Animation.TYPE_POSITION_3D:
			if i==s.bone.Hips:
				for j in keys.size():anim.position_track_insert_key(chan,j*step*.025,s.initial[i]+keys[j].transfer)
			else:anim.position_track_insert_key(chan,.0,s.initial[i])
		elif type==Animation.TYPE_SCALE_3D:anim.scale_track_insert_key(chan,.0,s.rig.get_bone_pose_scale(i))
		elif !keys[0].has(i):anim.rotation_track_insert_key(chan,.0,s.bases[i])
		else:
			for j in keys.size():anim.rotation_track_insert_key(chan,j*step*.025,keys[j][i].normalized())
	return anim

# tilt: the back leans forward. shift: the hips. feet: steps of the left and the
# right foot. Returns the frame the arms hang from.
static func _body(s,out:Dictionary,tilt:float,shift:Vector3,feet:Array)->Transform3D:
	var hips:int=s.bone.Hips
	var spine:int=s.bone.Spine
	var hip:Transform3D=s.fixed[hips]
	var over:int=s.parents[hips]
	var frame:Basis=s.fixed[over].basis if over>=0 else Basis.IDENTITY
	var rot=Basis(Vector3.RIGHT,tilt*.35)
	var pivot=Transform3D(rot,hip.origin+shift-rot*hip.origin)
	out.transfer=frame.inverse()*shift
	out[hips]=((frame.inverse()*rot*frame).get_rotation_quaternion()*s.bases[hips]).normalized()
	s.step_leg(out,"Left",pivot,feet[0],1.)
	s.step_leg(out,"Right",pivot,feet[1],1.)
	var r=Basis(Vector3.RIGHT,tilt)
	var pos:Vector3=s.fixed[spine].origin
	var torso:Basis=s.fixed[s.parents[spine]].basis
	out[spine]=((torso.inverse()*(rot.inverse()*r)*torso).get_rotation_quaternion()*s.bases[spine]).normalized()
	var neck:Basis=s.fixed[s.parents[s.bone.Head]].basis
	out[s.bone.Head]=((neck.inverse()*Basis(Vector3.RIGHT,-tilt*.75)*neck).get_rotation_quaternion()*s.bases[s.bone.Head]).normalized()
	return Transform3D(r,pivot*pos-r*pos)

static func _hands(s,out:Dictionary,frame:Transform3D,high:float,far:float,wide:float,w:float):
	for side in ["Left","Right"]:
		var x=1. if side=="Left" else -1.
		s.arm(out,frame,side,Vector3(x*wide,high,far),Vector3(x*.75,-.85,-.35),Vector3(-x*.10,-.16,.98).normalized(),w)

static func heave(s,p:float,low:float)->Dictionary:
	var out={}
	p=fposmod(p,float(BEAT))
	var h=pull(p)
	var sink=smoothstep(.0,7.,p)*(1.-smoothstep(9.,17.,p))
	var slump=smoothstep(PEAK+.5,float(DOWN)+2.,p)*(1.-smoothstep(28.,43.,p))
	var frame=_body(s,out,.15+.13*sink-.27*h+.10*slump,Vector3(.0,-.09-.10*sink+.05*h-.05*slump+clampf(low*.25,-.05,.08),-.02-.04*sink-.05*h),[Vector3(.03,.0,.15),Vector3(-.05,.0,-.27)])
	_hands(s,out,frame,HIGH+low+.09+.10*h+.03*rattle(p),REACH-.05-.08*h,.18,1.)
	return out

static func recoil(s,t:float)->Dictionary:
	var out={}
	var gone=slid(t)
	var far=BACK/.299
	# Where the feet are on the ground: the right one goes first.
	var a=smoothstep(.5,8.,t)
	var b=smoothstep(7.,16.,t)
	var right=lerpf(-.27,-far,a)+far*gone
	var left=lerpf(.15,-far,b)+far*gone
	var calm=smoothstep(8.,21.,t)
	var frame=_body(s,out,lerpf(-.20-.16*sin(clampf(t/12.,.0,1.)*PI),.0,calm),Vector3(.0,-(.05+.09*sin(clampf(t/16.,.0,1.)*PI))*(1.-calm),-.12*(1.-calm)),
		[Vector3(.03*(1.-calm),.15*sin(b*PI),left),Vector3(-.05*(1.-calm),.15*sin(a*PI),right)])
	var off=smoothstep(.0,7.,t)
	_hands(s,out,frame,HIGH+.23-.16*off,REACH-.14-.02*off,.18+.20*off,1.-smoothstep(5.,18.,t))
	return out
