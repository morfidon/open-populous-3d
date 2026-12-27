extends RefCounted
# Small tools of the scenes of missions 2 and 3 and of end_any.gd. No scene of its own.
const S=preload("res://stagecraft.gd")
const B=preload("res://broll.gd")

# A shot from h0 metres over one map point to h1 metres over another.
static func from_to(c,a:Vector2,h0:float,b:Vector2,h1:float,extra:Dictionary={})->Dictionary:
	return B.lens(c,B.eye_at(c,a,h0),B.eye_at(c,b,h1),extra)

# x metres along `side` and y metres along `out` from p.
static func off(c,p:Vector2,side:Vector2,x:float,out:Vector2,y:float)->Vector2:
	return B.go(c,B.go(c,p,side*signf(x),absf(x)) if x!=.0 else p,out*signf(y),absf(y)) if y!=.0 else (B.go(c,p,side*signf(x),absf(x)) if x!=.0 else p)

# Of several directions the one with the lowest land before it.
static func open_dir(c,p:Vector2,dirs:Array,h:float=1.5,far:float=30.)->Vector2:
	var best=INF
	var out:Vector2=dirs[0]
	for i in dirs.size():
		var cost=B.skyline(c,p,h,dirs[i],5.,far,.4)+.4*i
		if cost<best:
			best=cost
			out=dirs[i]
	return out

# Rain hanging over the sea behind a shot, and lightning at the given seconds.
static func squall(c,h,p:Vector2,dir:Vector2,bolts:Array=[],n:int=3,power:float=1.,side:float=1.):
	var across=B.left(dir)*side
	var eye=B.eye_at(c,p,2.)
	var night:float=c.mood_b[0]
	for i in n:
		var q=B.go(c,p,dir.rotated([-.34,.22,.02,.50,-.62][i%5]*side),[16.,19.,24.,17.,18.][i%5])
		var m=B.ink("rain",{"thick":[.80,.70,.58,.66,.6][i%5],"seed":i*3.7,"tint":Vector3(.22,.29,.38).lerp(Vector3(.07,.11,.19),night),"slant":.24*side})
		var sheet=B.card(c,h,c.w.up(q)*(c.w.R+4.4),Vector2([8.,10.,13.,7.,8.][i%5],9.4),m,eye,c.w.up(q))
		var way:Vector3=sheet.basis.x.normalized()*(.3+.1*i)*side
		var from=sheet.position
		var t0:float=c.t
		h.tick(func(_dt):sheet.position=from+way*(c.t-t0))
	for i in bolts.size():
		B.thunder(c,h,B.go(c,p,dir.rotated([.18,-.24,.05,-.08][i%4]*side),[20.,17.,23.,21.][i%4]),eye,bolts[i],i*3+n,power)

# People who are not in this part of the story, and those who are.
static func show(list:Array,on:bool):
	for a in list:a.set_visible(on)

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

# Gulls that go up from the ground together, `late` seconds from now.
static func startle(c,h,p:Vector2,dir:Vector2,n:int=7,late:float=.6,long:float=9.,high:float=5.,size:float=.8):
	var base:float=c.w.R+maxf(.0,c.w.altitude(p))
	var t0:float=c.t
	return B.flock(c,h,func(t:float)->Vector3:
		var k=maxf(-.2,t-late)/6.
		var x=long*(k*.7+k*k*.5)
		var q=B.go(c,p,dir.rotated(.5*k),x) if k>.0 else B.go(c,p,-dir,-x)
		return c.w.up(q)*(base+.5+high*smoothstep(-.1,1.1,k)+.15*sin(t*1.1+t0)),n,size)

# A flock on a straight way over the sea or land: from, direction, metres, seconds.
static func gulls(c,h,from:Vector2,dir:Vector2,long:float,secs:float,high:float=2.6,n:int=3,size:float=.85):
	return B.flock(c,h,func(t:float)->Vector3:
		var k=t/secs
		var q=B.go(c,B.go(c,from,dir,long*k) if k>=.0 else B.go(c,from,-dir,-long*k),B.left(dir),1.1*sin(k*2.6))
		return c.w.up(q)*(c.w.R+maxf(.0,c.w.altitude(q))*.5+high+.35*sin(k*4.+1.)),n,size)

# The point at share k of the straight way over the round world. The map is no help
# here: near its upper and lower edge a straight line on it is a wide bow.
static func between(c,a:Vector2,b:Vector2,k:float)->Vector2:
	var u:Vector3=c.w.up(a)
	var v:Vector3=c.w.up(b)
	return c.w.coords(u.slerp(v,k)) if u.angle_to(v)>.0001 else a

# Like c.sail, straight over the round world and with the bow ahead from the start.
static func voyage(c,b,from:Vector2,to:Vector2,secs:float,ease:String="linear"):
	if c.dead:return
	b.token+=1
	var mine=b.token
	var t0:float=c.t
	b.p=from
	b.heading=-B.bear(c,from,to).angle()
	while !c.dead and !c.fast and b.token==mine and c.t<t0+secs:
		var k=c.eased(ease,(c.t-t0)/secs)
		b.p=between(c,from,to,k)
		if k<.985:b.heading=lerp_angle(b.heading,-B.bear(c,b.p,to).angle(),1.-exp(-c.lapse*2.))
		await c.beat
	if b.token==mine and !c.dead:b.p=to

# All round: the direction with the lowest land, the light not behind the lens.
static func clear_side(c,p:Vector2,h:float=1.6,want=null)->Vector2:
	var dirs=[]
	for i in 16:dirs.append(Vector2.from_angle(i*TAU/16.))
	var best=INF
	var out:Vector2=dirs[0]
	for d in dirs:
		var cost=B.skyline(c,p,h,d,5.,26.,.4)
		if want!=null:cost+=2.*(1.-d.dot(want))
		if cost<best:
			best=cost
			out=d
	return out

# Dry sand just above the wet line, x metres along the beach of `bay`.
static func sand(c,bay:Dictionary,x:float,level:float=.09)->Vector2:
	# Where an inlet cuts in, nearer to the middle: nobody stands in the water.
	for k in [1.,.86,.72,.58,.44,.3]:
		var q=off(c,bay.edge,bay.side,x*k,bay.sea,-3.)
		if c.w.altitude(q)<level+.02:continue
		var last=q
		for i in 60:
			var z=B.go(c,q,bay.sea,i*.1)
			if c.w.altitude(z)<level:break
			last=z
		if c.w.altitude(B.go(c,last,-bay.sea,.35))>level*.6 and c.w.altitude(B.go(c,last,bay.side,.2))>.02 and c.w.altitude(B.go(c,last,-bay.side,.2))>.02:return last
	return bay.edge

# Of several places for the lens the first with no roof near it or right before it.
static func free_of_roofs(c,places:Array,to:Vector2,r:float=1.6)->Vector2:
	var best=INF
	var out:Vector2=places[0]
	for i in places.size():
		var cost=.2*i
		for k in [.0,.12,.24,.36,.5]:
			if B.built(c,between(c,places[i],to,k),r*(1.-k)):cost+=2.
			for post in c.g.climate.towers:
				if B.gap(c,between(c,places[i],to,k),post.p)<2.4*(1.-k*.5):cost+=2.
		if cost<best:
			best=cost
			out=places[i]
	return out

# Somebody walks round a middle, turn by turn, looking at who sits there.
static func around(c,a,mid:Vector2,r:float,turn:float,secs:float):
	var a0=(a.p-mid).angle()
	var n=7
	for i in n:
		if !c.running():break
		await c.walk(a,mid+Vector2.from_angle(a0+turn*(i+1)/n)*r,false,r*absf(turn)/secs,i<n-1)
	c.face(a,mid)

# The side from which a lens d metres away and h high sees p: no roof, no lookout
# and no hill between the two. near what is wanted, if that is free.
static func clear_yaw(c,p:Vector2,d:float,h:float,want:float,swing:float=.0,light:=false)->float:
	var best=INF
	var out=want
	# light: a lantern rises there, and no crown may stand behind it in the picture.
	var crowns=[]
	if light:
		for t in c.w.props:
			if !t.small and !t.get("cleared",false) and B.gap(c,p,t.p)<30.:crowns.append(c.w.up(t.p)*(c.w.R+maxf(.0,c.w.altitude(t.p))+1.15))
	for i in 32:
		var yaw=want+((i+1)/2)*TAU/32.*(1. if i%2 else -1.)
		var cost=.11*((i+1)/2)
		for turn in [.0] if swing==.0 else [-swing,.0,swing]:
			var back=Vector2(sin(yaw+turn),cos(yaw+turn))
			var q=B.go(c,p,back,d)
			var eye=B.eye_at(c,q,h)
			var aim=B.eye_at(c,p,.5)
			for k in [.0,.15,.3,.45,.6,.75]:
				var z=B.go(c,p,back,d*(1.-k))
				if B.built(c,z,1.4*(1.-k*.6)):cost+=1.5
				for post in c.g.climate.towers:
					if B.gap(c,z,post.p)<2.4-k:cost+=1.5
				var line=eye.lerp(aim,k)
				cost+=2.*maxf(.0,c.w.altitude(z)+.2-(line.length()-c.w.R))
			for up in ([.4,1.,1.8,2.8] if light else []):
				var at:Vector3=B.eye_at(c,p,up)
				var f:Basis=c.w.frame(p)
				var from:Vector3=at+((f.x*back.x+f.z*back.y)*.94+f.y*.33)*(d-1.+up)
				var ray=(at-from).normalized()
				for z in crowns:
					var l=from.distance_to(z)
					if l>.5 and l<42.:cost+=1.2*(1.-smoothstep(1.2,2.4,ray.angle_to(z-from)*l/1.15))
		if cost<best:
			best=cost
			out=yaw
	return out

# Away under the ground until the scene ends, for what is shown again every frame.
static func bury(c,o:Node3D):
	if !is_instance_valid(o):return
	var was:=o.transform
	o.transform=Transform3D(o.basis.scaled(Vector3.ONE*.001),o.position*.8)
	S.node(c,Transform3D.IDENTITY).tree_exiting.connect(func():
		if is_instance_valid(o):o.transform=was)
