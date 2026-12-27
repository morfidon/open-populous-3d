extends RefCounted

# A stroke follows a single conducting path from the actual point of
# contact. The secondary channels taper from that same path. The whole
# stroke is one draw, including the short return flash and the afterglow.
const CHANNEL=preload("res://tempest_channel.gdshader")
const SEGMENTS=96
const CAP=6
var card
var w
var holder
var ink=ShaderMaterial.new()
var live=[]
var reserve=[]

func _init(parent,world,sheet):
	holder=parent
	w=world
	card=sheet
	ink.shader=CHANNEL
	ink.render_priority=3
	for i in 2:reserve.append(_build())

func _build():
	var path=MultiMesh.new()
	path.transform_format=MultiMesh.TRANSFORM_3D
	path.use_custom_data=true
	path.mesh=card
	path.instance_count=SEGMENTS
	path.visible_instance_count=0
	var bolt=MultiMeshInstance3D.new()
	bolt.multimesh=path
	bolt.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bolt.material_override=ink
	bolt.visible=false
	holder.add_child(bolt)
	return bolt

func _section(mesh,index,a,b,width,phase,branch,storm):
	var axis=b-a
	var distance=axis.length()
	if distance<.0001:return index
	var axes=Basis(Quaternion(Vector3.BACK,axis/distance))
	axes=axes.scaled_local(Vector3(width,width,distance))
	mesh.set_instance_transform(index,Transform3D(axes,(a+b)*.5))
	mesh.set_instance_custom_data(index,Color(phase,branch,storm,1.))
	return index+1

func _fork(mesh,index,base,span,dir,strength,phase,code,storm,jitter):
	var start=base
	var side=Vector3(-dir.z,0.,dir.x)
	var fork=base
	var count=5
	var gauge=.059 if storm<.5 else .041
	for k in range(1,count+1):
		var f=k/float(count)
		var d=jitter[(code*7+k+4)%55]
		var tip=base+span*(dir*(f+.103*d.x)+side*(.158*d.y)-Vector3.UP*(.40*f+.23*f*f+.118*d.x))
		index=_section(mesh,index,start,tip,gauge*strength*(1.-.52*f),phase+.086*f,.33+.38*f,storm)
		if k==2:fork=tip
		start=tip
	# Smaller returning veins grow out of the forks, never out of thin air.
	if code%2==0:
		start=fork
		var twig=dir.rotated(Vector3.UP,1.16+code*.18)
		for k in range(1,4):
			var f=k/3.
			var d=jitter[(code*5+k+30)%55]
			var tip=fork+span*(twig*(.53*f+.062*d.x)-Vector3.UP*(.58*f+.064*d.y))
			index=_section(mesh,index,start,tip,gauge*(.48-.21*f),phase+.063*f,.73+.22*f,storm)
			start=tip
	return index

func _trace(mesh,endpoint,storm,jitter):
	var span=endpoint.length()
	var orientation=Basis(Quaternion(Vector3.UP,endpoint/span))
	var n=30 if storm<.5 else 16
	var index=0
	var path=PackedVector3Array()
	var width=.104 if storm<.5 else .073
	var sweep=jitter[49]*2.53
	for j in range(n+1):
		var t=j/float(n)
		var k=jitter[j]
		var bend=Vector2(sin(t*7.9+sweep.x),sin(t*9.4+sweep.y))*.045
		var veil=sin(t*PI)
		# A broad bend, a finer kink and a fixed terminal at both ends.
		var side=(bend*veil+k*.023*smoothstep(.0,.11,veil))*minf(span,11.7)
		var at=orientation*Vector3(side.x,t*span,side.y)
		if j==0:at=Vector3.ZERO
		if j==n:at=endpoint
		if j>0:index=_section(mesh,index,path[-1],at,width*(.97-.31*t+.083*k.x),t,.0,storm)
		path.append(at)
	var forks=8 if storm<.5 else 5
	for j in forks:
		var k=jitter[32+j]
		var f=.187+(.711*j)/(forks-1.)+.043*k.x
		var m=clampi(roundi(f*n),2,n-1)
		var heading=2.39996323*j+1.24*k.y
		var dir=Vector3(cos(heading),.0,sin(heading))
		var length0=minf(.25*span+(.43 if storm<.5 else .18),path[m].length()*1.12)
		length0*=.661+.23*k.x+.087*k.y
		if length0>.05:
			index=_fork(mesh,index,path[m],length0,dir,.94+.15*k.y,f,j,storm,jitter)
	mesh.visible_instance_count=index

func strike(p,h,center=null):
	var base=w.spot(p,h)
	var frame=w.frame(p)
	# Keep the old 55 pairs of random draws, so a change to lightning
	# detail cannot shift a later random decision in the match.
	var jitter=PackedVector2Array()
	for i in 55:jitter.append(Vector2(randf_range(-1.,1.),randf_range(-1.,1.)))
	var storm=1. if center!=null else .0
	var endpoint=Vector3(1.38*jitter[50].x,11.7,1.24*jitter[50].y)
	if center!=null:
		endpoint=frame.transposed()*(w.spot(center,2.88)-base)
		if endpoint.length()<.32:
			# A rider travelling within the cloud is struck sideways.
			endpoint+=Vector3(.68,.16,.34)
	if live.size()==CAP:_retire(0)
	var bolt=reserve.pop_back() if !reserve.is_empty() else _build()
	bolt.transform=Transform3D(frame,base)
	var margin=3.63 if storm<.5 else 2.74
	bolt.custom_aabb=AABB(Vector3.ZERO,Vector3.ZERO).expand(endpoint).grow(margin)
	_trace(bolt.multimesh,endpoint,storm,jitter)
	bolt.set_instance_shader_parameter("flight",Vector2(.0,1.))
	bolt.visible=true
	live.append({"obj":bolt,"age":.0,"life":.46 if storm<.5 else .336})

func _retire(i):
	var e=live[i]
	e.obj.visible=false
	e.obj.multimesh.visible_instance_count=0
	reserve.append(e.obj)
	live.remove_at(i)

func clear():
	while !live.is_empty():_retire(live.size()-1)

func advance(dt,strength):
	for i in range(live.size()-1,-1,-1):
		var e=live[i]
		e.age+=dt
		if e.age>=e.life or strength<=.0:
			_retire(i)
			continue
		e.obj.set_instance_shader_parameter("flight",Vector2(e.age/e.life,strength))
