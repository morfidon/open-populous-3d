extends RefCounted
# Nobody stands half in a picture. On a cut, extras who would be sliced by an
# edge or a bar take a step: right in, with air round them, or right out.
#
#     c.cam(shot_a,shot_b,6.,"soft")
#     Frame.whole(c,folk)                     # right behind the cut, same frame
#     Frame.whole(c,folk,[next,after])        # the shots c.cam(null,..) goes on to
#
# It asks the lens itself (pull, climb and dip of cinema.gd), so it also holds on
# a map nobody has seen before. Whoever finds no place sits this shot out and is
# back on the next cut. Who walks, sails or is not in `list` stays untouched.
const AIR=.055   # free picture round a body that is inside, in half pictures
const OFF=.05    # and how far outside is outside
# Free picture under the shoes. A scene whose lens still sinks asks for more.
static var under=.094
const GAP=.46    # metres between two people
const TIMES=[.0,.2,.4,.6,.8,1.]

# Where the lens of a finished shot really is: {"eye","turn","tall","wide"}.
# The lens glides to its distance and its bow: lag={"pull","dip","t"} goes along
# from picture to picture and is where the glide has got to.
static func pose_of(c,shot:Dictionary,lag:Dictionary={},dt:float=.0)->Dictionary:
	var up:Vector3=c.w.up(shot.p)
	var b:Basis=c.w.frame(shot.p).rotated(up,shot.yaw)
	var a=deg_to_rad(shot.pitch)
	var target:Vector3=up*(c.w.R+shot.base+shot.h)
	var more:float=c.pull_for(shot)
	if lag.has("pull"):more=late(lag,"pull",more,.95 if more>lag.pull[0] else 2.4,2.6,dt)
	else:lag.pull=[more,.0]
	var eye:Vector3=target+(b.y*sin(a)+b.z*cos(a))*(shot.d+more)+up*minf(.5,more*.07)
	eye+=up*c.climb_for(eye,target)
	var gap:float=c.w.R+maxf(.0,c.w.altitude(c.w.coords(eye)))+.24-eye.length()
	eye=eye.normalized()*(eye.length()+.5*(gap+sqrt(gap*gap+.012)))
	var turn:Basis=Transform3D(Basis.IDENTITY,eye).looking_at(target,up).basis
	var tall=tan(deg_to_rad(shot.fov)*.5)
	var ratio=16./9.
	if shot.side!=.0:turn=turn*Basis(Vector3.UP,atan(shot.side*ratio*tall))
	if shot.rise!=.0:turn=turn*Basis(Vector3.RIGHT,-atan(shot.rise*tall))
	var bow:float=c.dip_for(eye,turn,tall,ratio)
	if lag.has("dip"):bow=late(lag,"dip",bow,1.6,.22,dt)
	else:lag.dip=[bow,.0]
	turn=turn*Basis(Vector3.RIGHT,-atan(bow*tall))
	return {"eye":eye,"turn":turn.transposed(),"tall":tall*c.BARS,"wide":tall*ratio}

static func late(lag:Dictionary,key:String,goal:float,secs:float,most:float,dt:float)->float:
	for i in ceili(dt/.1):
		var v=preload("res://cinema.gd").glide(lag[key][0],lag[key][1],goal,secs,most,dt/ceili(dt/.1))
		lag[key]=[v.x,v.y]
	return lag[key][0]

# A body at q as a box in the picture, -1..1 both ways. Behind the glass: empty.
static func box(c,pose:Dictionary,q:Vector2,size:float,high:float)->Rect2:
	var k=size/.299
	var up:Vector3=c.w.up(q)
	var foot:Vector3=pose.turn*(up*(c.w.R+maxf(.0,c.w.altitude(q)))-pose.eye)
	var head:Vector3=foot+pose.turn*up*high*k
	if foot.z>-.2 or head.z>-.2:return Rect2()
	var half=.13*k/(-foot.z*pose.wide)
	var x0=foot.x/(-foot.z*pose.wide)
	var x1=head.x/(-head.z*pose.wide)
	var y0=foot.y/(-foot.z*pose.tall)-.03*k/(-foot.z*pose.tall)
	var y1=head.y/(-head.z*pose.tall)
	return Rect2(minf(x0,x1)-half,minf(y0,y1),absf(x1-x0)+2.*half,absf(y1-y0))

# 1 whole in the picture, 0 not in it, -1 sliced.
static func seen(r:Rect2)->int:
	if r.size==Vector2.ZERO or r.position.x>1.+OFF or r.end.x<-1.-OFF or r.position.y>1.+OFF or r.end.y<-1.-OFF:return 0
	return 1 if r.position.x>-1.+AIR and r.end.x<1.-AIR and r.position.y>-1.+under and r.end.y<1.-.5*AIR else -1

static func height(who)->float:
	for id in who.layers:
		if id in ["sit","kneel_low"] and who.layers[id].goal>.0:return .46
		if id in ["cheer","wave","raise"] and who.layers[id].goal>.0:return .74
	return .64

# How badly somebody at q is sliced over all of these pictures. The first and the
# last picture of a move are held, the ones between only passed through.
static func cost(c,poses:Array,q:Vector2,size:float,high:float)->float:
	var sum=.0
	var before=-2
	for row in poses:
		var now=seen(box(c,row[0],q,size,high))
		if now<0:sum+=row[1]
		elif before>=0 and now!=before:sum+=.35
		# Feet behind a rise in the ground are cut off as well.
		if now==1 and row[1]>2. and hides(c,row[0].eye,q):sum+=1.2
		before=now
	return sum

static func hides(c,eye:Vector3,q:Vector2)->bool:
	var foot:Vector3=c.w.spot(q,.03)
	for i in range(5,20):
		var v=eye.lerp(foot,i/20.)
		if v.length()-c.w.R<c.w.altitude(c.w.coords(v))-.004:return true
	return false

# The nearest place to q where a grown man still fits.
static func room(c,who,q:Vector2,taken:Array=[])->Vector2:
	for ring in 9:
		for i in (1 if ring==0 else 12):
			var o=q+Vector2.from_angle(i*TAU/12.+ring*.5)*ring*.15
			if stands(c,who,o) and taken.all(func(x):return x.distance_to(o)>GAP):return o
	return q

# later: [who,place] of people who have walked there before the second shot.
static func poses_of(c,shots:Array,later:Array=[])->Array:
	var out=[]
	var lag={}
	var home=later.map(func(q):return q[0].p)
	for i in shots.size()-1:
		if i==1:
			for q in later:
				q[0].p=q[1]
				q[0].place()
		var a=c.resolve(shots[i])
		var b=c.resolve(shots[i+1])
		var secs:float=c.move.secs if i==0 else shots[i+1].get("secs",6.)
		for k in TIMES:
			if i>0 and k==.0:continue
			out.append([pose_of(c,c.blend(a,b,c.eased("soft",k)),lag,.0 if k==.0 else secs*.2),3. if k in [.0,1.] else 1.])
	# And when everything has come to rest.
	out.append([pose_of(c,c.resolve(shots[-1])),3.])
	for i in later.size():
		later[i][0].p=home[i]
		later[i][0].place()
	return out

static func whole(c,list:Array,then:Array=[],reach:float=1.7,keep:Array=[],later:Array=[]):
	if c.dead or c.fast or c.move.is_empty():return
	var shots=[c.move.a,c.move.b]
	for q in then:shots.append(c.inherit(shots[-1],q))
	var free=list.filter(func(a):return is_instance_valid(a.node) and !a.hidden and !a.moving and a.boat==null)
	# Whoever moves changes how far the lens steps back: look again after each round.
	for turn in 3:
		var poses=poses_of(c,shots,later)
		var moved=0
		for a in free:
			if a.hidden:continue
			var high=height(a)
			var now=cost(c,poses,a.p,a.size,high)+blocked(a.p,keep)
			if now<=.36:continue
			var best=now+.6
			var spot=null
			for ring in range(1,ceili(reach/.17)+1):
				if ring*.17*.5>=best:break
				for i in 14:
					var q:Vector2=a.p+Vector2.from_angle(i*TAU/14.+ring*.7)*ring*.17
					var v=ring*.17*.5+cost(c,poses,q,a.size,high)+blocked(q,keep)
					if v>=best or !stands(c,a,q):continue
					best=v
					spot=q
			if spot!=null:
				a.p=spot
				a.place()
				moved+=1
				now=cost(c,poses,a.p,a.size,high)+blocked(a.p,keep)
			if now>=1. and (turn==2 or spot==null):
				a.set_visible(false)
				c.stepped_out.append(a)
				moved+=1
		if moved==0:break
	if OS.get_cmdline_user_args().has("edges"):print("EDGES FRAME ",c.id," %.2f out of the picture: "%c.t,list.filter(func(q):return q.hidden).size()," of ",list.size())

# keep: [from,to] of ways that somebody takes during this shot.
static func blocked(q:Vector2,keep:Array)->float:
	for way0 in keep:
		if q.distance_to(Geometry2D.get_closest_point_to_segment(q,way0[0],way0[1]))<.44:return 5.
	return .0

static func stands(c,a,q:Vector2)->bool:
	if c.w.altitude(q)<.09 or !c.w.passable(q) or c.Ground.steep(c.w,q):return false
	for o in c.actors:
		if o!=a and !o.hidden and o.p.distance_squared_to(q)<GAP*GAP:return false
	for f in c.fires:
		if f.p.distance_squared_to(q)<.36:return false
	for o in c.w.occupied:
		if o[0].distance_to(q)<o[1]+.12:return false
	return true

# --- ways round -------------------------------------------------------------

# From here to there without walking through anybody who stands, sits or burns.
static func way(c,who,to:Vector2,off:Array=[])->Array:
	var out=[who.p,to]
	for turn in 7:
		var hit=-1
		var near=INF
		var plug=null
		for i in out.size()-1:
			for o in blocks(c,who,out[-1],off):
				var on=Geometry2D.get_closest_point_to_segment(o[0],out[i],out[i+1])
				if on.distance_to(o[0])>=o[1]-.02 or on.distance_to(out[i])<.02 and i==0 and out[0].distance_to(o[0])<o[1]:continue
				if out[i].distance_to(on)<near or hit<0:
					near=out[i].distance_to(on)
					hit=i
					plug=[o,on]
			if hit>=0:break
		if hit<0:break
		var o=plug[0]
		var dir:Vector2=(out[hit+1]-out[hit]).normalized()
		var aside=plug[1]-o[0]
		if aside.length()<.02:aside=dir.orthogonal()
		aside=dir.orthogonal()*signf(dir.orthogonal().dot(aside)+.0001)
		var best=null
		for s in [1.,-1.]:
			var q=o[0]+aside*s*(o[1]+.07)
			if c.w.altitude(q)<.06 or !c.w.passable(q) or blocks(c,who,out[-1],off).any(func(x):return x[0].distance_to(q)<x[1]-.03):continue
			best=q
			break
		if best==null:break
		out.insert(hit+1,best)
	out.pop_front()
	return out

static func blocks(c,who,to:Vector2,off:Array)->Array:
	var out=[]
	for o in c.actors:
		if o==who or o in off or o.hidden or o.moving or o.boat!=null or o.p.distance_to(to)<.24:continue
		out.append([o.p,.36*maxf(.75,o.size/.299) if height(o)>.5 else .44])
	for f in c.fires:
		if f.p.distance_to(to)>.62:out.append([f.p,.62])
	return out

# Walks that way. False when somebody else has given them another errand.
static func go(c,who,to:Vector2,run:bool=false,speed:float=.0,off:Array=[])->bool:
	var legs=way(c,who,to,off)
	for i in legs.size():
		if c.dead:return false
		var mine=who.token+1
		await c.walk(who,legs[i],run,speed,i<legs.size()-1)
		if who.token!=mine:return false
	return true
