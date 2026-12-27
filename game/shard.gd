extends RefCounted

# A detached closed volume. Angular impulse at its lowest vertex uses a
# box inertia tensor around the mass centre. The contact plane follows the
# heightfield, including edits that arrive after a piece has settled.
# Nonempty only for the sealed, textured regions of a standing model.
var course=""
var crown=false
var core=.0
var kg=.0
var shape:String
var skin:String
var detail=false
# While the old shell is still visible, its pieces ride the same hinge.
# The release time is stable per beam and is independent of camera or FPS.
var release=-1.
var reveal=.0
var origin_pose=Transform3D.IDENTITY
var warmth=.0
var detached=false
var vertices:PackedVector3Array
var size:Vector3
var inverse:Vector3
var centre:Vector3
var old:Vector3
var rotation:Basis
var prior:Basis
var spin:Vector3
var v:Vector3
var ground:Vector3
var up:Vector3
var normal:Vector3
var origin=Vector2(1e5,1e5)
var h:float
var age=.0
var life=3.4
var medium=.0
var elasticity=.25
var shade:Color
var anchor=.0
var still=.0
var rest=false
var contacts=0
var wet=false
var revision=-1
var points:int
var overshoot=.0
var hit=.0
var hit_point=Vector3.ZERO
var contact_at=Vector2.ZERO
var settle_time=.22
var settled_basis=Basis.IDENTITY
var settled_origin=Vector3.ZERO
var splashed=false
var first=false
var waterlogged=false
# View-only fields never enter dynamics, contacts or terrain queries.
var cutaway=null
var last_view=-1.
var conceal=.0
var drawn=.0
var span=.0
var line=.0
var burial=Vector3.ZERO
var prior_burial=Vector3.ZERO
func setup(form,dims:Vector3,hull:PackedVector3Array,at:Transform3D,vel:Vector3,roll:Vector3,c:Color,rate:float,tone:float):
	shape=form
	skin=form
	vertices=hull
	size=dims
	span=size.length()*.437
	inverse=Vector3(12./(size.y*size.y+size.z*size.z),12./(size.x*size.x+size.z*size.z),12./(size.x*size.x+size.y*size.y))
	old=at.origin
	centre=at.origin
	rotation=at.basis.orthonormalized()
	prior=rotation
	up=centre.normalized()
	v=vel
	spin=roll
	shade=c
	anchor=rate
	medium=tone
	waterlogged=shape in ["plate","panel"]
	elasticity=.16 if waterlogged else .235
func release_section(dt:float)->bool:
	var m=cutaway
	age+=dt
	old=centre
	prior=rotation
	if course=="buried":
		# These two shoreline models contain a full submerged foundation.
		# It remains embedded, never propelled above the visible carving.
		prior_burial=burial
		burial=m.up*(.74*smoothstep(.19,1.64,age))
		return true
	var when=minf(age,release)
	var t=clampf(when/m.falling_for,.0,1.)
	var lean=t*t*(1.9-.9*t)
	var axis=m.axis.rotated(m.up,m.twist*lean)
	var turn=Basis(axis,m.lean*lean).rotated(m.up,m.twist*lean*.31)
	# A joint gives way first. Weight accelerates the remaining frame
	# downward as it rotates. Limit the compression before floor contact.
	var unsupported=maxf(.0,when-.21*m.falling_for)
	var freefall=6.345*unsupported*unsupported*m.crush
	var span0=maxf(.012,m.scale0*(.421 if m.tall else .283))
	var drop=span0*(1.-exp(-freefall/span0))
	var drift=m.dir*lean*m.drift*m.scale0
	centre=m.pivot+turn*(origin_pose.origin-m.pivot)+drift-m.up*drop
	rotation=turn*origin_pose.basis
	if age>=release:
		var carry=clampf(.78-.19*m.force,.54,.79)
		var omega=m.lean*t*(3.8-2.7*t)/m.falling_for
		# Use the continuous hinge velocity even if the break occurred
		# just after a tick. A finite difference on a partial tick would
		# otherwise lose the mass of the upper gallery.
		var angular=axis*omega+m.up*(m.twist*.31*t*(3.8-2.7*t)/m.falling_for)
		var momentum=angular.cross(centre-m.pivot)
		momentum+=m.dir*(t*(3.8-2.7*t)*m.drift*m.scale0/m.falling_for)
		momentum-=m.up*(12.69*unsupported*m.crush*exp(-freefall/span0))
		v+=momentum.limit_length(5.38)*carry
		spin+=angular*.86
		release=-1.
	return true

func tether(dt:float)->bool:
	if release<.0:return false
	var m=cutaway
	if !m.get("attached",false):
		release=-1.
		return false
	if !course.is_empty():return release_section(dt)
	age+=dt
	var t=clampf(minf(age,release)/m.life,.0,1.)
	var drive=t*t*(1.9-.9*t)
	var axis=m.axis.rotated(m.up,m.twist*drive)
	var turn=Basis(axis,m.angle*drive).rotated(m.up,m.twist*drive*.31)
	var offset=(m.dir*drive*m.drift-m.up*((.35+.65*drive)*drive)*m.sink)*m.scale0
	old=centre
	prior=rotation
	centre=m.origin+offset+turn*(origin_pose.origin-m.origin)
	rotation=turn*origin_pose.basis
	if age>=release:
		# Transfer part of the shell's momentum when a joint gives way.
		# The original impact velocity is already stored in v.
		var speed=(centre-old)/maxf(.001,dt)
		v+=speed.limit_length(4.15)*(.23+.16*anchor)
		spin+=axis*(.33+1.79*t)
		release=-1.
	return true

func update_surface(w):
	var p:Vector2=w.coords(centre)
	if revision==w.revision and origin.distance_squared_to(p)<(.016 if course.is_empty() else .0036) and w.edits.is_empty():return
	origin=p
	revision=w.revision
	h=w.altitude(p)
	var frame:Basis=w.frame(p)
	up=frame.y
	ground=up*(w.R+maxf(.0,h))
	if h<-.045:
		normal=up
		return
	var span_x=.35*maxf(.28,cos(p.y/w.R))*(w.R+maxf(h,.0))/w.R
	var dx=clampf((maxf(.0,w.altitude(p+Vector2(.175,0)))-maxf(.0,w.altitude(p-Vector2(.175,0))))/span_x,-2.,2.)
	var dy=clampf((maxf(.0,w.altitude(p+Vector2(0,.175)))-maxf(.0,w.altitude(p-Vector2(0,.175))))/.35,-2.,2.)
	normal=(up-frame.x*dx-frame.z*dy).normalized()
func torque(impulse:Vector3)->Vector3:
	return rotation*((rotation.transposed()*impulse)*inverse)
func drag(dt:float):
	if waterlogged:
		v=v.lerp(-up*.91,minf(1.,dt*6.))
	else:
		var flood=smoothstep(life-1.42,life-.27,age)
		# Buoyant pressure is stronger at the deeper end. Its first
		# moment across the volume gives righting torque about both
		# horizontal axes, even for an oblique mast or sail fragment.
		var local=rotation.transposed()*up
		var righting=local.cross(local*size*size)*inverse
		spin+=rotation*righting*((1.-flood)*4.23*dt)
		var draft=minf(.033,minf(size.x,minf(size.y,size.z))*.103)
		var depth=(centre-ground).dot(up)+draft-line+flood*(.54+.71*size.length())
		var rise=clampf(-70.*depth-v.dot(up)*7.4,-12.,16.)
		v+=up*(rise*dt)
		v*=1.-minf(.55,4.7*dt)
	spin*=1.-minf(.63,6.43*dt)
func contact(w):
	# Use support of the real cut, not the centre-point or a sphere.
	var axis=(rotation.transposed()*normal)*size
	var depth=INF
	var idx=0
	for i in vertices.size():
		var offset=vertices[i].dot(axis)
		if offset<depth:depth=offset;idx=i
	var into=-depth-(centre-ground).dot(normal)
	var arm=rotation*(vertices[idx]*size)
	if !course.is_empty() and contacts<3 and into>-.085:
		# The struck corner may lie across a crest from the pivot.
		var exact=-relief(w,centre+arm)*maxf(.42,normal.dot(up))
		into+=clampf(exact-into,-.17,.17)
	if into<=.0:return
	overshoot=maxf(overshoot,into)
	# Stone foundations start partly embedded in the bank. Resolve
	# their existing overlap progressively instead of springing up.
	var correct=into if course.is_empty() else minf(into,.052 if contacts<3 else .073)
	centre+=normal*correct
	var speed=v+spin.cross(arm)
	var vn=speed.dot(normal)
	contacts+=1
	if vn<-.0002:
		var turn=torque(arm.cross(normal))
		var j=-(1.+(elasticity if vn<-1. else .0))*vn/(1.+turn.cross(arm).dot(normal))
		v+=j*normal
		spin+=turn*j
		if -vn>hit and !points:
			hit=-vn
			hit_point=centre+arm
			if !course.is_empty():hit_point-=up*relief(w,hit_point)
		speed=v+spin.cross(arm)
		var slip=speed-normal*speed.dot(normal)
		var t=slip.length()
		if t>.0002:
			var dir=slip/t
			turn=torque(arm.cross(dir))
			var friction=minf(t/(1.+turn.cross(arm).dot(dir)),j*.72)
			v-=dir*friction
			spin-=turn*friction
	v*=.919
	spin=spin.limit_length(19.)*.914

# A single contact plane is cheap during a tumble, but long beams often
# span three or four terrain texels. As rotation stops, sample the actual
# ends and seat the cut on the soil under its lowest vertex. Do this just
# once per rest, easing through the last few degrees of roll.
func relief(w,p:Vector3)->float:
	var coords=w.coords(p)
	var surface=maxf(w.altitude(coords),.0) if course.is_empty() else bed_height(w,coords)
	return p.length()-w.R-surface

func bed_height(w,p:Vector2)->float:
	# The visible surface is two triangles per cell. A long piece can
	# bridge more than one, especially after an earthquake or land spell.
	var grid=p*2.
	var x=floori(grid.x)
	var y=floori(grid.y)
	var fx=grid.x-x
	var fy=grid.y-y
	var b=maxf(.0,w.raw(x+1,y))
	var c=maxf(.0,w.raw(x,y+1))
	var result=.0
	if fx+fy<=1.:
		result=maxf(.0,w.raw(x,y))*(1.-fx-fy)+b*fx+c*fy
	else:
		result=maxf(.0,w.raw(x+1,y+1))*(fx+fy-1.)+b*(1.-fy)+c*(1.-fx)
	var east=cos(p.y/w.R)
	return result-.125*(east*east*fx*(1.-fx)+fy*(1.-fy))/w.R

func bed_pose(w,vertical:Vector3)->Basis:
	# Settle toward a lower gravitational potential. A single corner
	# contact rolls into the next point of support. On a ridge, opposed
	# supports arrest that roll. The terrain is sampled once per vertex
	# here, never in the steady-state draw pass.
	var gradients=PackedVector3Array()
	var gaps=PackedFloat32Array()
	var worst=0
	var depth=INF
	var axis=normal/maxf(.45,normal.dot(vertical))
	for i in vertices.size():
		var arm=rotation*(vertices[i]*size)
		var gap=relief(w,centre+arm)
		gradients.append(arm.cross(axis))
		gaps.append(gap)
		if gap<depth:
			depth=gap
			worst=i
	var amount=Vector3.ZERO
	for step in [.117,.063,.029]:
		if gradients[worst].length_squared()<.00021:break
		var candidate=amount+gradients[worst].normalized()*step
		var test=INF
		var low=0
		for i in gaps.size():
			var clearance=gaps[i]+gradients[i].dot(candidate)
			if clearance<test:
				test=clearance
				low=i
		if test>depth+.00063:
			amount=candidate
			depth=test
			worst=low
	if amount.length_squared()<.00001:return rotation
	return rotation.rotated(amount.normalized(),amount.length()).orthonormalized()

func settle_on_ground(w):
	var vertical=centre.normalized()
	var pose=rotation
	if !course.is_empty():pose=bed_pose(w,vertical)
	elif shape in ["log","rib"] and size.y>.39:
		var low=centre-rotation.y*(.48*size.y)
		var high=centre+rotation.y*(.47*size.y)
		var axis=rotation.y.cross(vertical)
		if axis.length_squared()>.53:
			var slope=(relief(w,low)-relief(w,high))/(size.y*.95)
			pose=rotation.rotated(axis.normalized(),clampf(slope,-.23,.23))
	var bottom=INF
	for vertex in vertices:
		bottom=minf(bottom,relief(w,centre+pose*(vertex*size)))
	var limit0=.34 if course.is_empty() else .576
	settled_origin=centre-vertical*clampf(bottom+.002,-limit0,limit0)
	settled_basis=pose
	settle_time=.0

func settle_step(dt:float):
	if settle_time>=.19:
		if settle_time>=.215:return
		settle_time=.22
		old=centre
		prior=rotation
		return
	old=centre
	prior=rotation
	var t0=smoothstep(.0,.19,settle_time)
	settle_time+=dt
	var t1=smoothstep(.0,.19,settle_time)
	var weight=clampf((t1-t0)/maxf(1.-t0,.00001),.0,1.)
	centre=centre.lerp(settled_origin,weight)
	rotation=rotation.slerp(settled_basis,weight).orthonormalized()

# A world revision may be a navigation change or a spell on another
# island. Only wake a sleeping part inside the terrain edit and its
# conservative footprint. Equirectangular cells narrow near either pole.
func touches_patch(w,key:Vector2i,margin:Vector2)->bool:
	if absf(2.*origin.y-key.y)>margin.y:return false
	var dx=absf(2.*origin.x-key.x)
	# Account for the longitude seam and the texture's own wrap.
	return minf(dx,minf(absf(dx-2.*w.span),absf(dx-w.W)))<margin.x

func shifting_ground(w,finished)->bool:
	var reach=1.42+size.length()*2.31
	var poleward=(absf(origin.y)+.5*reach)/w.R
	var width=reach/maxf(.004,cos(minf(PI*.5,poleward)))
	# Fracture, reshape and sculpt write up to thirteen cells on
	# either side of the centre. Retain the finishing tick too.
	var margin=Vector2(13.+width,13.+reach)
	for edit in w.edits:
		if touches_patch(w,edit[2],margin):return true
	if finished!=null:
		for key in finished:
			if touches_patch(w,key,margin):return true
	# Also honour a direct height replacement without an animated edit.
	return revision!=w.revision and absf(w.altitude(origin)-h)>.0001

func advance(w,dt:float,water,time:float,finished=null):
	age+=dt
	first=false
	prior_burial=burial
	# Hold the last amount of burial when this support plane is lost.
	# Otherwise the visible planks pop up before falling into the tide.
	if rest and age>life-.86:
		var tail=smoothstep(life-.86,life,age)
		var projected=((rotation.transposed()*normal)*size).abs()
		var depth=((centre-ground).dot(normal)+.62*(projected.x+projected.y+projected.z))*tail
		if depth>burial.length():burial=burial.move_toward(normal*depth,dt*2.35)
	if rest:
		if (w.revision==revision and w.edits.is_empty()) or !shifting_ground(w,finished):
			revision=w.revision
			settle_step(dt)
			return
	rest=false
	old=centre
	prior=rotation
	var previous_contacts=contacts
	var sub=2 if v.length_squared()>(24. if detail else 11.) else 1
	var tick=dt/sub
	for j in sub:
		if wet:drag(tick)
		else:
			v-=up*12.69*tick
			v*=1.-tick*(1.03 if detail and medium>.45 else .39 if detail else .18 if medium<.58 else .91)
			spin*=1.-tick*.33
		centre+=v*tick
		var angular=spin.length()
		if angular>.0001:rotation=rotation.rotated(spin/angular,angular*tick).orthonormalized()
		update_surface(w)
		var clearance=(centre-ground).dot(normal)
		if h<-.031:
			line=water.surface(ground,h,time)
			if clearance<line and !wet:
				first=!splashed
				splashed=true
				v*=.27
				spin*=.41
				wet=true
				if burial.length_squared()>.004:waterlogged=true
				if first:life=clampf(life,age+1.23,age+(1.27 if waterlogged else 2.45))
		else:
			wet=false
			if clearance<=size.length()*(.57 if course.is_empty() else .834):contact(w)
	# A collision last second is not support now. Incoming terrain edits
	# must leave a settled fragment free to accelerate all the way to sea.
	var supported=!wet and contacts>previous_contacts
	if supported and contacts>3 and v.length_squared()<.039 and spin.length_squared()<.82:still+=dt
	else:still=.0
	if supported and (still>.14 or (contacts>8 and age>2.7 and v.length_squared()<.25) or (detail and contacts>6 and age>.71 and v.length_squared()<.073 and spin.length_squared()<3.8)):
		rest=true
		v=Vector3.ZERO
		spin=Vector3.ZERO
		prior=rotation
		old=centre
		settle_time=.22
		if burial.length_squared()<.00001 and (w.edits.is_empty() or !shifting_ground(w,null)):settle_on_ground(w)
func transform_at(t:float)->Transform3D:
	var low=prior_burial.lerp(burial,t)
	if rest and settle_time>=.215:return Transform3D(rotation.scaled_local(size),centre-low)
	return Transform3D(prior.slerp(rotation,t).scaled_local(size),old.lerp(centre,t)-low)
