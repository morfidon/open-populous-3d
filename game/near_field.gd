extends RefCounted

const HIDE_SPAN=.4
const SHOW_SPAN=.5

# A foreground occluder is a single assembly. Use solid scene space to
# query the lens and its subjects, independent of off-screen projections.
var body:Node3D
var components=[]
var members={}
var boarding={}
var ease=.0
var hold=.0
var amount=.0
var intro=.0
var shown=-1.
var alarm=false
var air=false
var scale0=1.
var height=1.
var keystone=Vector3.ZERO
var crown=Vector3.ZERO
var mid=Vector3.ZERO
var sight
var first_sample=true
var sun
var ink={}
var tools={}

func _init(o:Node3D,balloon:bool,wide:float,tall:float,emerge=false):
	body=o
	air=balloon
	scale0=wide
	height=tall
	components=body.find_children("*","GeometryInstance3D",true,false)
	if body is GeometryInstance3D:components.append(body)
	intro=1. if emerge else .0
	if intro>0.:paint(1.)

func rider(u):
	if members.has(u.id):return
	var meshes=u.node.find_children("*","GeometryInstance3D",true,false)
	# Tools that fold out of use already have their own costume fade.
	# The archer's bow stays on their back and belongs to the rider.
	if u.get("grip") is MeshInstance3D and u.grip.get("carried")==null:
		tools[u.id]=u.grip
		meshes.erase(u.grip)
	members[u.id]=meshes
	# A passenger is still on the shore at the start of this clip.
	# An already hidden hull must not erase the first walking step.
	if u.ride<1. and u.ride*u.ride_span<HIDE_SPAN:
		boarding[u.id]={"unit":u,"applied":.0}
	if shown>=.0:paint_rider(u.id,shown)
	u.body.set_instance_shader_parameter("fall_visibility",1.)

func paint_rider(id,value,refresh=true):
	var ramp=boarding.get(id)
	if ramp:
		var elapsed=ramp.unit.ride*ramp.unit.ride_span
		if elapsed>=HIDE_SPAN:boarding.erase(id)
		else:
			value=minf(value,smoothstep(.0,HIDE_SPAN,elapsed))
			if !refresh and value==ramp.applied:return
			ramp.applied=value
	coat(members[id],value)
	if tools.has(id) and is_instance_valid(tools[id]):shade(tools[id],value>=.99999)

func leaves(u,owner):
	# A wreck may interrupt the approach between two display updates.
	# Transfer the last drawn value, not this tick's future boarding pose.
	var inherited=shown
	if boarding.has(u.id):
		inherited=boarding[u.id].applied
		boarding.erase(u.id)
	var meshes=members.get(u.id)
	members.erase(u.id)
	if tools.has(u.id):
		shade(tools[u.id],false)
		tools.erase(u.id)
	if meshes==null or inherited<=.0:return
	# On evacuation the actor separates physically before becoming visible.
	if owner==null:
		coat(meshes,.0)
		return
	# The crew material has just switched. Physics can take over on
	# this tick, before the independent shore transition has stepped.
	transfer(meshes,inherited)
	u.body.set_meta("exit_shade",inherited)
	u.body.set_meta("exit_depth",sight!=null)
	u.body.set_instance_shader_parameter("fall_visibility",1.-inherited)
	var tw=owner.create_tween()
	tw.tween_method(coat_progress.bind(meshes,u,sight),inherited,.0,.27).set_trans(Tween.TRANS_SINE)

func coat_progress(value,meshes,u,departure):
	if u.ragdoll or u.ship or !is_instance_valid(u.body):return
	u.body.set_instance_shader_parameter("fall_visibility",1.-value)
	for m in meshes:
		if !is_instance_valid(m):continue
		if departure:departure.cut(m,value)
		else:m.transparency=value

# Passengers and the gangway are outside the craft node. Native alpha
# alone leaves their shadow drawn after the last visible pixel.
func shade(m,hidden):
	if hidden:
		if ink.has(m):return
		ink[m]=[m.layers,m.cast_shadow]
		m.layers=0
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	elif ink.has(m):
		var state=ink[m]
		m.layers=state[0]
		m.cast_shadow=state[1]
		ink.erase(m)

func transfer(meshes,value=-1.):
	if value<.0:value=maxf(.0,shown)
	for m in meshes:
		if !is_instance_valid(m):continue
		shade(m,false)
		if sight:sight.release_coat(m)
		elif sun:sun.release_coat(m)
		m.transparency=value

func detach():
	# A wreck is handed to the debris solver at the last displayed
	# opacity, including a completely obstructing craft.
	transfer(components)
	body.set_meta("wreck_depth",sight!=null and .0<shown and shown<1.)
	body.visible=shown<.99999
	# A deployed gangway is attached to the bank, outside the hull.
	# Hide that last shadow with the wreck, even before its retirement.
	if !body.visible:
		for m in components:
			if is_instance_valid(m) and m!=body and !body.is_ancestor_of(m):m.visible=false

func coat(meshes,value):
	for m in meshes:
		if !is_instance_valid(m):continue
		shade(m,value>=.99999)
		if sight:sight.cut(m,value)
		elif sun:sun.shade_only(m,value)
		else:m.transparency=value

func paint(value):
	if value==shown:
		if !boarding.is_empty():
			for id in boarding.keys():paint_rider(id,value,false)
		return
	shown=value
	body.visible=value<.99999
	coat(components,value)
	for id in members:paint_rider(id,value)

func overlaps(eye:Vector3,target:Vector3,a:Vector3,r:float)->bool:
	var travel=target-eye
	var reach=travel.length_squared()
	if reach<.001:return false
	var t=(a-eye).dot(travel)/reach
	if t<.0 or t>.994:return false
	return (eye+t*travel).distance_squared_to(a)<r*r

func covers(eye:Vector3,target:Vector3,margin:float)->bool:
	var extra=margin+(.106 if alarm else .0)
	if air:
		return overlaps(eye,target,crown,.41*scale0+extra) or overlaps(eye,target,mid,.29*scale0+extra) or overlaps(eye,target,keystone,.20*scale0+extra)
	return overlaps(eye,target,mid,.47*scale0+extra)

func obstructs(g,owned):
	var cam=g.cam
	var eye=cam.position
	var up=body.basis.y.normalized()
	keystone=body.position+up*(height*.19)
	crown=body.position+up*(height*1.377)
	mid=body.position+up*(height*(.84 if air else .274))
	var pad=.27 if alarm else .0
	# Even if the basket is below the picture its envelope can fill the lens.
	if eye.distance_squared_to(mid)>1936.:return false
	if air and (eye.distance_to(crown)<1.17+.54*scale0+pad or eye.distance_to(keystone)<1.15+.191*scale0+pad):return true
	if eye.distance_to(mid)<1.31+scale0*(.32 if air else .61)+pad:return true
	# Menu routes have no controllable subject. A vessel crossing the
	# centre of the composition stays solid outside the lens itself.
	if owned or g.front or g.state!="play":return false
	var span=g.sight.previous_distance if g.sight and g.sight.previous_distance>.0 else g.distance
	var reach=2.83+2.39*(1.-smoothstep(9.4,12.25,span))
	if eye.distance_to(mid)>reach+.37*scale0+pad:return false
	var depth=(eye-mid).dot(cam.basis.z)
	var front=(height*1.27 if air else scale0)
	if depth<(-front) or depth>span+front+3.:return false
	if absf((mid-eye).dot(cam.basis.x))>depth*1.32+front+.45:return false
	# Very close inspection shots can fill the lens with a single sail.
	# Require both near distance and a large projected silhouette.
	if span<9.5 and depth<span*.631 and scale0>depth*.351 and covers(eye,eye-cam.basis.z*span,.09):return true
	if g.armed!="" and g.pointed!=null and covers(eye,g.world.spot(g.pointed,.06),.19):return true
	for u in g.chosen:
		if u.ship or u.hp<=0. or u.node.position.distance_squared_to(mid)>324.:continue
		var point=u.node.position+g.world.up(u.p)*(.42 if u.hero else .29)
		if covers(eye,point,.124):return true
	return false

# A weak near-focus pass preserves the pattern of the individual
# covered pixels. Use the actual lens strength at the centre of the
# assembly before choosing depth coverage for the whole transition.
func projected(cam):
	var attr=cam.attributes
	if !(attr is CameraAttributesPractical) or !attr.dof_blur_near_enabled:return false
	var depth=(cam.position-mid).dot(cam.basis.z)
	var span=attr.dof_blur_near_distance-depth
	# Match the built-in practical lens's smooth depth ramp. A linear
	# estimate applied dithering to hulls that were still in sharp focus.
	var amount=attr.dof_blur_amount*smoothstep(.0,maxf(.1,attr.dof_blur_near_transition),span)
	return span>.61 and amount>.058

# A full pass through the lens takes 400 ms. Slow down as contact
# recedes during the short hold, instead of driving a departing object
# to full invisibility after the camera has already moved past it.
# Both static and moving assemblies use the same normalized time curve.
static func progress(value,remaining,dt):
	var seconds=clampf(dt,.0,.075)
	if remaining<=.0:return maxf(.0,value-seconds/SHOW_SPAN)
	return minf(1.,value+seconds/HIDE_SPAN*smoothstep(.0,.137,remaining))

func step(g,dt,owned=false):
	alarm=obstructs(g,owned)
	if !sun:sun=g.sight
	# Depth coverage keeps a foreground sail blurred while the crew
	# passes. If nearby troops have pulled focus, use ordinary alpha.
	# Match the entire sweep including reversal, so there is no split
	# between the shell, crew and rigging or a switch on a half fade.
	if first_sample or ((shown<=.0 or (shown>=1. and boarding.is_empty())) and (alarm or ease>.0)):
		sight=g.sight if projected(g.cam) else null
		if first_sample:
			first_sample=false
			shown=-1.
	var seconds=clampf(dt,.0,.075)
	hold=.158 if alarm else maxf(.0,hold-seconds)
	ease=progress(ease,hold,seconds)
	# If the launch is inside the lens, keep it under cover while the
	# permanent mask takes over. Releasing both must never flash the pilot.
	if hold<=.0 or ease>=1.:intro=maxf(.0,intro-seconds/SHOW_SPAN)
	amount=smoothstep(.0,1.,ease)
	paint(maxf(amount,smoothstep(.0,1.,intro)))
