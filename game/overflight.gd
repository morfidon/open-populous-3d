extends RefCounted

# Title only. The orbit, aim and height are functions of the menu clock,
# including after a seek. No accumulated follow speed or pitch corrections.
const STEP=.1
const HORIZON=38
const CURVE=.95
const KERNEL=14
const OFFSET=.152
const SLOTS=128

class Strip:
	var stamps=PackedInt64Array()
	var values=PackedFloat64Array()
	func _init(size:int):
		stamps.resize(size)
		stamps.fill(-2147483648)
		values.resize(size)
	func remember(i:int,n:int,x:float)->float:
		stamps[i]=n
		values[i]=x
		return x

var w
var route
var revision
var ceiling
var weights=PackedFloat64Array()
var cushion=.0
var sampled=Strip.new(SLOTS)
var shoulder=Strip.new(SLOTS)
var filtered=Strip.new(SLOTS)
var probes=0

func _init(game):
	w=game.world
	revision=w.revision
	route=[game.BASE,game.BASE+Vector2(1,-1),game.BRIDGES[0],game.GATES[0],Vector2(2,-13),game.RED,Vector2(30,-3),game.GATES[1],Vector2(3,14),game.BRIDGES[1]]
	# The title's generated terrain is static. Protect the entire near plane,
	# even between flight samples, without a last-frame collision nudge.
	var terrain:PackedFloat32Array=w.heights.get_data().to_float32_array()
	var highest:float=.0
	for z in terrain:highest=maxf(highest,z)
	ceiling=maxf(8.,highest+1.8)
	var total=.0
	var variance=.0
	for i in range(-KERNEL,KERNEL+1):
		var h=exp(-.5*i*i/25.)
		weights.push_back(h)
		total+=h
		variance+=i*i*h
	for i in weights.size():weights[i]/=total
	# Compensate for rounding down a parabolic summit in both filters.
	cushion=CURVE*STEP*STEP*(variance/total+1./3.)

func point_at(t:float)->Vector2:
	var f=fposmod(t/10.,float(route.size()))
	var j=floori(f)
	return route[j].cubic_interpolate(route[(j+1)%route.size()],route[posmod(j-1,route.size())],route[(j+2)%route.size()],f-j)

func frame_at(p:Vector2,t:float)->Basis:
	return w.frame(p).rotated(w.up(p),-.38+t*.068)

func distance_at(t:float)->float:
	return 15.3+4.*sin(t*.19)+3.6*(1.-cos(t*.088))

func tilt_at(t:float)->float:
	return .994+.11*sin(t*.17)

# Trace both the village and the actual off-centre aim line. A new sample
# enters the bounded strip ten times per second, independent of render rate.
func floor_at(n:int)->float:
	var slot=posmod(n,SLOTS)
	if sampled.stamps[slot]==n:return sampled.values[slot]
	probes+=1
	var t=n*STEP
	var p=point_at(t)
	var b=frame_at(p,t)
	var d=distance_at(t)
	var a=tilt_at(t)
	var reach=d*sin(a)
	var rise=d*cos(a)
	var safe=w.R+ceiling
	var h=maxf(.85-cushion,sqrt(maxf(.0,safe*safe-reach*reach))-w.R-rise)
	var centre=b.y*(w.R+1.)
	var count=ceili(reach/.55)
	for i in count:
		var s=float(i)/count
		var lift=s*rise
		if h+lift>ceiling:break
		var point=centre+(b.z*reach+b.y*rise)*s
		var aim=point-b.x*(d*OFFSET*(1.-s))
		var ridge=maxf(w.altitude(w.coords(point)),w.altitude(w.coords(aim)))
		h=maxf(h,ridge+.32-lift)
	return sampled.remember(slot,n,h)

# A future crest lifts the whole rig gradually, then lets it descend on the
# far side. Rounding where crests meet removes velocity changes in valleys.
func envelope(n:int)->float:
	var slot=posmod(n,SLOTS)
	if shoulder.stamps[slot]==n:return shoulder.values[slot]
	var h=.0
	for i in range(-HORIZON,HORIZON+1):
		h=maxf(h,floor_at(n+i)-CURVE*STEP*STEP*i*i)
	return shoulder.remember(slot,n,h)

func knot(n:int)->float:
	var slot=posmod(n,SLOTS)
	if filtered.stamps[slot]==n:return filtered.values[slot]
	var h=cushion
	for i in weights.size():h+=envelope(n+i-KERNEL)*weights[i]
	return filtered.remember(slot,n,h)

func height_at(t:float)->float:
	var n=floori(t/STEP)
	var u=t/STEP-n
	var v=1.-u
	# Positive cubic B-spline, continuous velocity and acceleration at knots.
	return (knot(n-1)*v*v*v+knot(n)*(4.-6.*u*u+3.*u*u*u)+knot(n+1)*(4.-6.*v*v+3.*v*v*v)+knot(n+2)*u*u*u)/6.

func place(view,t:float,dt:float):
	var p=point_at(t)
	var b=frame_at(p,t)
	var d=distance_at(t)
	var a=tilt_at(t)
	var h=height_at(t)
	var pivot=b.y*(w.R+h)
	var eye=pivot+(b.y*cos(a)+b.z*sin(a))*d
	var first=!view.last.is_finite()
	if first or view.last.distance_squared_to(p)>11.56 or view.previous_axis.dot(b.z)<.47:
		view.verify=.0
		view.clock=.0
		view.guard_scan=.0
	view.cam.position=eye
	view.cam.look_at(pivot-b.x*(d*OFFSET),-b.z)
	view.eye_clearance=eye.length()-w.R-maxf(.0,w.altitude(w.coords(eye)))
	view.focus_point=pivot
	view.pan_height=h
	view.previous_distance=d
	view.previous_axis=b.z
	view.previous_rev=w.revision
	view.last=p
	# Preserve foreground masking and depth of field, with the same stable
	# height feeding the focal plane so the lens does not hunt on ridges.
	view.lens(dt,d,b.y*(w.R+maxf(.0,h-.6)),first or dt<=.0,true)
	view.reveal(dt,d,first,true)
