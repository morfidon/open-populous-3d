extends RefCounted
# Things only the scenes of missions 6 and 7 need: a balloon that really flies with
# people in its basket, ways through the air, burning wrecks on a night sea, and a
# lens that can stand on the level of a cloud instead of over the curved ground.
const S=preload("res://stagecraft.gd")
const Bk=preload("res://stagecraft_b.gd")
const W=preload("res://broll.gd")

# It stands in the row of boats, because those move before people and lens.
class Balloon:
	var c
	var p=Vector2.ZERO
	var node
	var hull
	var sheet
	var lamp
	var token=0
	var span=1.
	var heading=.0
	var size=1.6
	var path:Callable
	var t0=.0
	var riders=[]
	func spot(h=.45):return node.position+node.basis.y.normalized()*h
	func fly(way:Callable):
		path=way
		t0=c.t
		step(.0)
	func step(_dt):
		var t:float=c.t-t0
		var at:Vector3=path.call(t)
		p=c.w.coords(at)
		var up=at.normalized()
		var free=smoothstep(.0,.5,at.length()-c.w.R-maxf(.0,c.w.altitude(p)))
		var b:Basis=c.w.frame(p).rotated(up,heading+.05*t*free)
		b=b.rotated(b.x.normalized(),sin(t*.73)*.035*free).rotated(b.z.normalized(),cos(t*.6)*.03*free)
		node.transform=Transform3D(b.scaled_local(Vector3.ONE*size),at)
		for i in riders.size():
			var a=riders[i]
			if !is_instance_valid(a.node):continue
			var q=at+b.x*(.13 if i else -.13)+up*.17
			a.boat=null
			a.p=c.w.coords(q)
			a.lift=q.length()-c.w.R-maxf(.0,c.w.altitude(a.p))-.012

static func balloon(c,way:Callable,riders:Array=[],size:float=1.6)->Balloon:
	var o=Balloon.new()
	o.c=c
	o.size=size
	o.node=c.prop("air",c.g.BASE,size)
	o.hull=o.node
	o.riders=riders
	for a in riders:a.star=true
	c.boats.append(o)
	o.fly(way)
	return o

# Through points [[map point, metres over the sea], ..] in secs, without a corner.
static func way(c,rows:Array,secs:float,ease:String="linear")->Callable:
	var pts=rows.map(func(r):return c.w.up(r[0])*(c.w.R+r[1]))
	var n=pts.size()-1
	return func(t:float)->Vector3:
		var x:float=c.eased(ease,clampf(t/secs,.0,1.))*n
		var i=mini(int(x),n-1)
		var pre=pts[i-1] if i>0 else pts[i]*2.-pts[i+1]
		var post=pts[i+2] if i+2<=n else pts[i+1]*2.-pts[i]
		return pts[i].cubic_interpolate(pts[i+1],pre,post,x-i)

# A point in the flat frame of p: d metres along dir, h over the sea at p.
static func flat(c,p:Vector2,dir:Vector2,d:float,h:float)->Vector3:
	var b:Basis=c.w.frame(p)
	return b.y*(c.w.R+h)+(b.x*dir.x+b.z*dir.y).normalized()*d

# A flock on a ring round a point in space.
static func ring(c,h,mid:Vector3,r:float,n:int,turn:float=.35,start:float=.0,size:float=.8):
	var up=mid.normalized()
	var x=up.cross(Vector3.UP).normalized()
	var z=x.cross(up)
	return W.flock(c,h,func(t:float)->Vector3:
		var a=start+t*turn
		return mid+(x*cos(a)+z*sin(a))*r+up*.35*sin(t*.6),n,size)

static func sheet_of(c,title:String,on:bool):
	for o in c.stage.get_children():
		if o.name.begins_with(title):o.visible=on

# Hulls that burn on the water. rows [[map point, angle, size of the fire]..]
static func wrecks(c,rows:Array)->Array:
	var out=[]
	for r in rows:
		var o=c.prop("wreck_hull",r[0],1.,r[1])
		o.scale=Vector3(1.94,1.71,2.5)*.95
		o.transform=Transform3D(o.basis,c.w.up(r[0])*(c.w.R+.10))
		var k:float=r[2]
		out.append(o)
		for f in Bk.blaze(c,o,[[Vector3(-.35,.02,0),k,1.],[Vector3(.12,.03,.02),k*.8,.9],[Vector3(.48,.02,0),k*.65,.8]]):out.append(f)
	return out

static func away(c,rows:Array):
	for o in rows:
		if o is Node3D:
			if is_instance_valid(o):o.visible=false
		elif o is Dictionary:
			c.fires.erase(o)
			if o.view and is_instance_valid(o.view.node):o.view.node.queue_free()

# People of the scene who are not in the next picture.
static func off(list:Array,hide:bool=true):
	for a in list:a.set_visible(!hide)

# No tower between the lens and the houses round p, for the whole scene.
static func towers(c,p:Vector2,r:float):
	for t in c.g.climate.towers.duplicate():
		if t.p.distance_to(p)<r:S.vacate(c,Vector2(999,999),t.p,.05)
