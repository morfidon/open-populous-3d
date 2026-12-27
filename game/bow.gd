extends MeshInstance3D

# Rig space. Local +Z points down the arrow and +Y points up the bow.
# Only the grip is constrained. String and back of the arrow use the same
# nock, and the model has no scaled parents between the wrist and bow.
var rig:Skeleton3D
var player:AnimationPlayer
var arrow:MeshInstance3D
var left:int
var right:int
var back:int
var handhold=Vector3(.0,.109,.0)
var lay_down=false
var settled=false
var settle_age=.163
var frame_id=-1
var bind_from=Basis.IDENTITY
var at_rest:=Basis(Vector3.UP,.23)*Basis(Vector3.BACK,-.39)
var previous=-1.
var tip_pitch=.0
var stow=.0:
	set(value):
		stow=value
		if stow<=.0 or stow>=1. or !is_processing():set_process(!fallen and stow!=(1. if carried else .0))
var carried=false:
	set(value):
		carried=value
		set_process(!fallen and stow!=(1. if carried else .0))
# A fatal release from the ladder keeps the bow at the actual point
# of handover. On a non-fatal fall the recovery may still unsling it.
var fallen=false:
	set(value):
		fallen=value
		set_process(!fallen and stow!=(1. if carried else .0))
var released=false
var aim=.0
var drawn=.0
var grip=Vector3.ZERO
var relative=Vector3.ZERO

func rig_up(skeleton,anim,gear):
	rig=skeleton
	player=anim
	left=rig.find_bone("mixamorig_LeftHand")
	right=rig.find_bone("mixamorig_RightHand")
	back=rig.find_bone("mixamorig_Spine2")
	mesh=gear.meshes["yew"]
	arrow=gear.spawn(self,"shaft")
	arrow.visible=false
	rig.skeleton_updated.connect(sync)
	set_process(!fallen and stow!=(1. if carried else .0))
	sync()

# Skeleton updates can run more than once, especially right after load.
# Spend time on the sling motion only in a live process callback. Tests
# and costume previews can advance an explicit interval independently.
func advance_stow(dt):
	if fallen:return false
	var before=stow
	stow=move_toward(stow,1. if carried else .0,minf(dt,.05)*2.85)
	return before!=stow

func _process(dt):
	if advance_stow(dt):sync()

func release_arrow():
	released=true
	drawn=.0
	arrow.visible=false
	set_instance_shader_parameter("tension",.0)
	previous=.0

func sync():
	if !is_inside_tree() or !is_instance_valid(rig):return
	var draw:bool=player.current_animation.begins_with("loose") and !lay_down
	var stamp:=Engine.get_process_frames()
	var palm:=rig.get_bone_global_pose(left)
	grip=palm*handhold
	# In a normal march only the carrying wrist moves the bow. Stay on
	# that wrist every frame, but sample the other hand only for a draw,
	# a transition, or a fresh binding whose string has not yet been set.
	if !draw and aim==.0 and drawn==.0 and previous==.0 and !lay_down and !settled and settle_age>=.163 and stow==.0 and !arrow.visible:
		frame_id=stamp
		transform=Transform3D(at_rest,grip)
		return
	var t:float=player.current_animation_position if draw else .0
	var factor:=smoothstep(.03,.34,t)*(1.-smoothstep(.64,.941,t))
	var elapsed:=.0 if stamp==frame_id or !can_process() else minf(.05,get_process_delta_time())
	frame_id=stamp
	# A broken draw or interrupted boarding eases from its current pose.
	if draw:aim=factor
	else:aim=move_toward(aim,.0,elapsed*6.4)
	var n:Vector3=rig.get_bone_global_pose(right)*handhold
	var a=Basis(Vector3.UP,.23*(1.-aim))*Basis(Vector3.RIGHT,-aim*tip_pitch)*Basis(Vector3.BACK,-.39+.31*aim)
	if lay_down or settled or settle_age<.163:
		var wrist=palm.basis.orthonormalized()
		if settled!=lay_down:
			settled=lay_down
			settle_age=.0
			bind_from=basis.orthonormalized()
			if settled:bind_from=wrist.transposed()*bind_from
		var amount=smoothstep(.0,.148,settle_age)
		if settled:a=wrist*bind_from.slerp(Basis(Vector3.RIGHT,-1.571),amount)
		else:a=bind_from.slerp(a,amount)
		settle_age=minf(.163,settle_age+elapsed)
	var pos=Transform3D(a,grip)
	if stow>.0:
		var rest=rig.get_bone_global_pose(back)
		var carry=Transform3D(rest.basis.orthonormalized()*Basis(Vector3.UP,-1.23)*Basis(Vector3.BACK,-.79),rest*Vector3(.12,-.17,-.394))
		pos=pos.interpolate_with(carry,smoothstep(.0,1.,stow))
	transform=pos
	relative=a.inverse()*(n-grip)
	var pull=clampf(-relative.z-.157,.0,.68)*smoothstep(.246,.459,t)
	if t>.551:pull*=1.-smoothstep(.551,.575,t)
	if released:pull=.0
	if !draw:pull=move_toward(drawn,.0,elapsed*3.1)
	drawn=pull
	if absf(pull-previous)>.0005:
		set_instance_shader_parameter("tension",pull)
		previous=pull
	arrow.visible=draw and !released and t>.116 and t<.576 and stow<.18
	if !arrow.visible:return
	# Lift from over the shoulder, then ride the string through release.
	var base=Vector3(-.059,.044,-.157-pull)
	var fetch=smoothstep(.121,.313,t)
	var slip=1.-fetch
	var turn=Basis(Vector3.UP,-.571*sin(fetch*PI))*Basis(Vector3.BACK,.41*slip)
	var from_hand=turn*Basis(Vector3.RIGHT,1.47*slip)
	arrow.position=relative.lerp(base,smoothstep(.248,.324,t))
	arrow.basis=from_hand
