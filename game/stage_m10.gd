extends RefCounted
# Small tools of the scenes of mission 10 and the finale. No scene of its own.
const S=preload("res://stagecraft.gd")
const B=preload("res://stagecraft_b.gd")
const K=preload("res://broll.gd")

# A shot from h0 metres over one map point to h1 metres over another.
static func line(c,a:Vector2,h0:float,b:Vector2,h1:float,extra:Dictionary={})->Dictionary:
	return K.lens(c,K.eye_at(c,a,h0),K.eye_at(c,b,h1),extra)

# x metres along `side` and y metres along `out` from p.
static func off(c,p:Vector2,side:Vector2,x:float,out:Vector2=Vector2.RIGHT,y:float=.0)->Vector2:
	if absf(x)>.001:p=K.go(c,p,side*signf(x),absf(x))
	if absf(y)>.001:p=K.go(c,p,out*signf(y),absf(y))
	return p

static func show(list:Array,on:bool):
	for a in list:
		if is_instance_valid(a.node):a.set_visible(on)

# Boats that are out of the story. Hidden is not enough: the sea keeps a hole for
# every hull it knows of.
static func gone(c,list:Array):
	for b in list:
		b.token+=1
		b.node.visible=false
		if b.lamp:c.lamps.erase(b.lamp)
	c.boats=c.boats.filter(func(b):return !(b in list))

# Somebody stands (sits, kneels) somewhere else after a cut.
static func set_at(c,a,p:Vector2,to,pose:String="stand"):
	a.token+=1
	a.moving=false
	a.go("idle")
	a.p=p
	a.set_visible(true)
	c.face(a,to,true)
	c.look(a)
	c.pose(a,pose,.0)
	a.snap_pose()

# Gulls that leave a place together, `late` seconds from now.
static func startle(c,h,p:Vector2,dir:Vector2,n:int=9,late:float=.4,long:float=11.,high:float=4.5,size:float=.8):
	var base:float=c.w.R+maxf(.0,c.w.altitude(p))
	var t0:float=c.t
	return K.flock(c,h,func(t:float)->Vector3:
		var k=maxf(.0,t-late)/5.
		var x=long*(k*.75+k*k*.5)
		var q=K.go(c,p,dir.rotated(.45*k),x+.01)
		return c.w.up(q)*(base+.7+high*smoothstep(-.12,1.1,k)+.15*sin(t*1.2+t0)),n,size)

# A flock on a straight way: from, direction, metres, seconds.
static func gulls(c,h,from:Vector2,dir:Vector2,long:float,secs:float,high:float=2.6,n:int=3,size:float=.85):
	return K.flock(c,h,func(t:float)->Vector3:
		var k=t/secs
		var q=K.go(c,from,dir*(1. if k>=.0 else -1.),absf(long*k)+.001)
		return c.w.up(q)*(c.w.R+maxf(.0,c.w.altitude(q))*.5+high+.35*sin(k*4.+1.)),n,size)

# A gentle way of `long` metres near a place, no house and no water on it.
# {"a","b","dir"}
static func road(c,near:Vector2,long:float=5.,reach:float=14.,want=null)->Dictionary:
	var best=INF
	var out={"a":near,"b":near,"dir":Vector2.RIGHT}
	for p in K.around(c,near,reach,1.1):
		var e:float=c.w.altitude(p)
		if e<.25:continue
		for j in 12:
			var dir=Vector2.from_angle(j*TAU/12.)
			var side=K.left(dir)
			var cost=K.gap(c,p,near)*.05
			if want!=null:cost+=.9*(1.-dir.dot(want))
			var last=e
			for i in range(0,8):
				var q=K.go(c,p,dir,long*i/7.+.01)
				var h:float=c.w.altitude(q)
				if h<.18 or !c.w.passable(q):cost+=2.
				cost+=absf(h-last)*3.+.7*absf(c.w.altitude(K.go(c,q,side,.8))-c.w.altitude(K.go(c,q,side,-.8)))
				if K.built(c,q,1.):cost+=1.5
				last=h
				if cost>best:break
			if cost<best:
				best=cost
				out={"a":p,"b":K.go(c,p,dir,long),"dir":dir}
	print("SCENE road cost ",snappedf(best,.01)," ",out.a," ",out.b)
	return out

# From which side of a target, d metres away, a lens over open water sees it best.
static func from_sea(c,p:Vector2,d:float,want=null)->Vector2:
	var best=INF
	var out=Vector2.RIGHT
	for k in 32:
		var dir=Vector2.from_angle(k*TAU/32.)
		var q=K.go(c,p,dir,d)
		if absf(q.y)>c.w.latitude_cap-3.:continue
		var cost=.0
		if want!=null:cost+=1.1*(1.-dir.dot(want))
		for i in range(1,9):
			var x=K.go(c,p,dir,d*(.35+.65*i/8.))
			var h:float=c.w.altitude(x)
			cost+=(.0 if h<-.1 else .35+maxf(.0,h)*.7)
		if c.w.altitude(q)>-.2:cost+=3.
		if cost<best:
			best=cost
			out=dir
	print("SCENE from sea cost ",snappedf(best,.01)," dir ",out)
	return out

# Two lamps in one pair of hands, and how they change hands from far away.
class Two:
	var c
	var who
	var from=[]
	var t0=-9.
	var secs=.9
	var a
	var b
	func to(next):
		from=[a.at,b.at]
		who=next
		t0=c.t
	func step():
		if !is_instance_valid(who.node):return
		var n=who.node.basis.orthonormalized()
		var hand=who.hand_point()
		var k=smoothstep(.0,1.,(c.t-t0)/secs) if !c.fast else 1.
		for i in 2:
			var l=[a,b][i]
			var at:Vector3=hand+n.x*.13*(-1. if i==0 else 1.)+n.y*.02+n.z*.04
			l.at=at if from.is_empty() else from[i].lerp(at,k)

static func two(c,who,size:float=.4)->Two:
	var o=Two.new()
	o.c=c
	o.who=who
	o.a=c.lamp(who.p,.0,size)
	o.b=c.lamp(who.p,.0,size)
	o.a.power=1.
	o.b.power=1.
	S.drive(c,c.stage,func():o.step())
	return o

# A light that hangs at one place in the air and may be told where to go.
static func hang(c,p:Vector2,h:float,size:float,power:float=1.)->Dictionary:
	var row=c.lamp(p,h,size)
	row.power=power
	row.goal=power
	row.at=K.eye_at(c,p,h)
	return row

# Lamps along the water, lit one after another from the middle outwards.
static func row_of_lamps(c,pts:Array,size:float,late:float,gap:float)->Array:
	var out=[]
	for i in pts.size():
		var l=c.lamp(pts[i],.0,size,false)
		l.power=1.
		out.append(l)
		later(c,l,late+gap*i)
	return out

static func later(c,row,secs:float):
	await c.wait(secs)
	if !c.dead:c.kindle(row,.8)

# After `secs`, unless the scene is over.
static func after(c,secs:float,f:Callable):
	await c.wait(secs)
	if !c.dead:f.call()

# The side of a place, as near as can be to the wanted one, from which no roof, tower
# or hill stands between a lens d metres away and h metres up and the place itself.
static func clear_yaw(c,p:Vector2,d:float,h:float,want:float,strict:float=1.,own:float=2.4)->float:
	var best=INF
	var out=want
	var blocks=c.w.occupied.map(func(q):return [q[0],q[1]])
	for a in c.g.climate.lamps:
		if a.has("tower"):blocks.append([a.p,1.1])
	for k in 33:
		var yaw:float=want+(k-16)*.09
		var back=Vector2(sin(yaw),cos(yaw))
		var q=K.go(c,p,back,d)
		if !K.inside(c,q):continue
		var cost=absf(yaw-want)*strict+K.steepness(c,q,.8)*.6
		var eye=K.eye_at(c,q,h)
		var aim=K.eye_at(c,p,.6)
		for i in range(0,11):
			var z=eye.lerp(aim,i/11.)
			var at:Vector2=c.w.coords(z)
			cost+=2.5*maxf(.0,c.w.altitude(at)+.15-(z.length()-c.w.R))
			for b in blocks:
				if b[0].distance_to(p)<own:continue
				cost+=1.2*(1.-smoothstep(b[1]+.3,b[1]+1.5+.8*(1.-i/11.),b[0].distance_to(at)))
		if cost<best:
			best=cost
			out=yaw
	print("SCENE clear yaw off ",snappedf(out-want,.01)," cost ",snappedf(best,.01))
	return out
