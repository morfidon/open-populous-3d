extends RefCounted
# The line a new boat takes over the water, from the end of her way or of her skids
# to the berth. The whole hull has to have water under it and room beside it at every
# point, the end of a yard's way counts as a bank, and boats that lie there or are
# on their way are kept clear of. Short courses are one or two even bends, longer
# ones follow the sea chart with their corners cut round.
const Yard=preload("res://boatyard.gd")
const S=Yard.HULL
const LEAD=.7             # straight ahead before the first bend and after the last
const KEEP=-.09           # water under the keel while she is under way
const HALF=.55            # a bend is felt this far fore and aft
const HULL_HALF=1.24      # a hull is a line this long either way, HULL_WIDE thick
const FORE=Yard.AHEAD*S.x # and its middle lies so far before the point she sails by
const APART=1.0           # two such lines stay this far from each other
const DRIFT=.6            # so far she still runs when she is brought up at once
const TURN=.82            # radians a second she can be swung

var ship
var fleet
var g
var w
var deep
var lost=""
var feet=[]
# So many looks at the bed may be spent before a search gives up: an order must not
# hold the picture up.
var tried=0
var limit=1<<30

func _init(shipwright):
	ship=shipwright
	fleet=ship.fleet
	g=ship.g
	w=ship.w
	deep=fleet.deep

# The ways of all yards: a hull keeps off the end posts.
func survey_ways():
	feet=[]
	for s in g.village.sites:
		if s.kind!=Yard.KIND:continue
		var v=g.village.visuals.get(s.id)
		if !v or !is_instance_valid(v.node) or !v.node.has_meta("way"):continue
		var pose=v.node.transform
		var back=pose.affine_inverse()
		var far=v.node.get_meta("way").far
		feet.append([back,far,Yard.over_sea(w,pose,back,.0,far-.6)])

func off_ways(p,h:float)->bool:
	for row in feet:
		if row[2].distance_squared_to(p)>16.:continue
		var pose=Transform3D(w.frame(p).rotated(w.up(p),h),w.up(p)*w.R)
		for i in 7:
			var q=row[0]*(pose*Vector3((i-3)*.52+FORE,.0,.0))
			if absf(q.x)<1.10 and q.z<row[1]+.5:return false
	return true

func clear(p,h:float,rest=KEEP)->bool:
	tried+=1
	if tried>limit:return false
	return ship.aground(p,h,4)<=rest and off_ways(p,h)

# Two hulls as thick lines, in metres on the flat round the first.
static func gap(p,h:float,q,h2:float,R:float)->float:
	var flat=Vector2(cos(p.y/R),1.)
	var a=Vector2.from_angle(-h)*HULL_HALF
	var b=Vector2.from_angle(-h2)*HULL_HALF
	var o=(q-p)*flat+(b-a)*(FORE/HULL_HALF)
	var near=Geometry2D.get_closest_points_between_segments(-a,a,o-b,o+b)
	if Geometry2D.segment_intersects_segment(-a,a,o-b,o+b)!=null:return .0
	return near[0].distance_to(near[1])

# Every other boat, where it lies and where it is going to lie.
func others(id)->Array:
	var out=[]
	for o in fleet.items:
		if o.id==id or o.air or o.hp<=.0:continue
		var h=o.heading
		out.append([o.p,fleet.dock_angle(o) if ship.live.has(o.id) else h])
		if o.dst!=null:out.append([o.dst,h])
	return out

var apart=APART
func free_of(boats,p,h:float,room=apart)->bool:
	for o in boats:
		if o[0].distance_squared_to(p)<18. and gap(p,h,o[0],o[1],w.R)<room:return false
	return true

func bearing(p,way:Vector3)->float:
	var f=w.frame(p)
	return atan2(-way.dot(f.z),way.dot(f.x))

func plan(c,frame:Transform3D,out:float,boats=null):
	limit=tried+2200
	var line=search(c,frame,out,boats)
	limit=1<<30
	return line

func search(c,frame:Transform3D,out:float,boats):
	survey_ways()
	var start=Yard.over_sea(w,frame,frame.affine_inverse(),.0,out)
	var b=c.p
	var h0=bearing(start,frame.basis.z)
	var h1=fleet.dock_angle(c)
	if boats==null:boats=others(c.id)
	if !clear(start,h0,-.04):
		lost="start aground %.2f off ways %s"%[ship.aground(start,h0,4),off_ways(start,h0)]
		return null
	if !free_of(boats,start,h0):
		lost="a boat lies before it"
		return null
	var rest=maxf(KEEP,ship.grounded(b,c.dock)+.01)
	var flat=Vector2(cos((start.y+b.y)*.5/w.R),1.)
	var far=(start*flat).distance_to(b*flat)
	var line=null
	if far<9.:line=even(start,h0,b,h1,flat,rest,boats)
	if line==null:line=charted(start,h0,b,h1,flat,rest,boats)
	if line!=null:return line
	# In a narrow bay she loses her way right behind the end of the ramp, is swung
	# there by the oar, and leaves along the shore.
	var on=start+Vector2.from_angle(-h0)/flat*DRIFT
	limit=tried+1800
	if !clear(on,h0) or !free_of(boats,on,h0):return null
	var side=signf(angle_difference(h0,-((b-on)*flat).angle()))
	for turn in [1.,1.6,2.2]:
		for way in [side,-side]:
			var h=h0+turn*way
			if !swings(on,h,-turn*way,KEEP,boats):continue
			line=null
			if far<9.:line=even(on,h,b,h1,flat,rest,boats,24)
			if line==null and turn<2.:line=charted(on,h,b,h1,flat,rest,boats)
			if line!=null:
				line.pivot=-turn*way
				return line
	return null

# One or two even bends that end on the mooring heading, or near it: then she is
# swung the rest at her berth.
func even(start,h0,b,h1,flat,rest,boats,most=44):
	var a0=start*flat
	var b0=b*flat
	var straight=a0.distance_to(b0)
	var rows=[]
	for lead in [.2,LEAD,1.9,3.4]:
		var from=a0+Vector2.from_angle(-h0)*lead
		if !clear(from/flat,h0):break
		for swing in [.0,.5,-.5,1.05,-1.05,1.7,-1.7,2.5,-2.5]:
			for r in [2.2,1.6,1.15]:
				var end=-h1-swing
				for path in bends(from,-h0,b0-Vector2.from_angle(end)*LEAD,end,r):
					var long=path[-1]+lead
					if long>straight*2.1+5.8 or long>18.:continue
					rows.append([long+absf(swing)*1.35+(2.2-r)*1.4+(1.2 if lead<LEAD else .0),path,swing,r,from,lead])
	rows.sort_custom(func(x,y):return x[0]<y[0])
	# Which swings at the berth have room, asked once each.
	var room={}
	for i in mini(rows.size(),most):
		var swing=rows[i][2]
		if !room.has(swing):room[swing]=swings(b,h1,swing,rest,boats)
		if !room[swing]:continue
		var line=trace(rows[i][4],-h0,rows[i][1],rows[i][3])
		var free=true
		var order=range(line.size()-1,-1,-9)
		order.append_array(range(line.size()-4,-1,-9))
		order.append_array(range(line.size()-7,-1,-9))
		for k in order:
			var n=mini(k+1,line.size()-1)
			var d=line[n]-line[maxi(0,n-1)]
			var p=line[k]/flat
			var h=-d.angle()
			if !clear(p,h,rest if line[k].distance_to(b0)<LEAD+.3 else KEEP) or !free_of(boats,p,h):
				free=false
				break
		if !free:continue
		var full=PackedVector2Array()
		var n=maxi(1,roundi(rows[i][5]/.3))
		for k in n:full.append(a0.lerp(rows[i][4],float(k)/n))
		full.append_array(line)
		full.append(b0)
		var course=finish(full,flat,rows[i][2],start,b)
		if fits(course,rest):return course
	lost="no even bend of %d"%rows.size()
	return null

# Some way in for a whole hull, with room to swing to her mooring at the end of it.
func approach(b,h1:float,boats=[])->bool:
	survey_ways()
	for k in [0,1,-1,2,-2,3,-3,4,-4,5,-5,6,-6,7,-7,8]:
		var h=h1+k*PI*.125
		var back=Vector2.from_angle(-h)/Vector2(cos(b.y/w.R),1.)
		var fine=true
		for d in [2.6,1.8,1.,.4]:
			if !clear(b-back*d,h) or !free_of(boats,b-back*d,h):
				fine=false
				break
		if fine and swings(b,h1,k*PI*.125,KEEP,boats):return true
	return false

func swings(b,h1:float,swing:float,rest:float,boats)->bool:
	var n=maxi(2,ceili(absf(swing)/.32))
	for k in n+1:
		var h=h1+swing*k/n
		if !clear(b,h,rest) or !free_of(boats,b,h,.86):return false
	# She begins to turn a little before she is there.
	var back=Vector2.from_angle(-h1-swing)/Vector2(cos(b.y/w.R),1.)
	for row in [[.4,.82],[.15,.62]]:
		if !clear(b-back*row[0],h1+swing*row[1],rest):return false
	return true

# Resting boats and boats on their way are shoals on the chart while a line is drawn.
func bar(boats,b)->Array:
	var shut=[]
	for o in boats:
		var k0=Vector2i((o[0]*2.).round())
		for y in range(-5,6):
			for x in range(-5,6):
				var k=k0+Vector2i(x,y)
				var p=Vector2(k)*.5
				if !deep.DOMAIN.has_point(k) or deep.wet.is_point_solid(k):continue
				if p.distance_squared_to(b)<.7 or gap(p,o[1],o[0],o[1],w.R)>1.3 and p.distance_squared_to(o[0])>3.4:continue
				deep.wet.set_point_solid(k,true)
				shut.append(k)
	return shut

# Water all the way out past the boats that lie there.
func leads_out(b,boats)->bool:
	var shut=bar(boats,b)
	var free=false
	for r in [9.,6.5]:
		for i in 12:
			var p=b+Vector2.from_angle(i*TAU/12.)*r
			var k=Vector2i((p*2.).round())
			if !deep.DOMAIN.has_point(k) or deep.wet.is_point_solid(k):continue
			if !deep.wet.get_id_path(k,Vector2i((b*2.).round())).is_empty():
				free=true
				break
		if free:break
	for k in shut:deep.wet.set_point_solid(k,false)
	return free

# Along the sea chart, pulled tight, corners cut round.
func charted(start,h0,b,h1,flat,rest,boats):
	var ahead=Vector2.from_angle(-h0)/flat
	var shut=bar(boats,b)
	var best=null
	for lead in [.4,1.,1.8,2.8,3.8]:
		var from=start+ahead*lead
		if !clear(from,h0) or !free_of(boats,from,h0):break
		var s=deep.nearby(from,1.5)
		if s==null:continue
		var ids=deep.wet.get_id_path(Vector2i((s*2).round()),Vector2i((b*2).round()))
		if ids.is_empty():continue
		best=drawn(start,from,h0,ids,b,h1,flat,rest,boats)
		if best:break
	for k in shut:deep.wet.set_point_solid(k,false)
	if best==null:lost="no line on the chart, "+lost
	return best

func sighted(a,b,flat,boats)->bool:
	var d=(b-a)*flat
	var h=-d.angle()
	# The chart first: it knows the shallows at a glance.
	for i in range(1,ceili(d.length()/.5)):
		if !deep.open(a.lerp(b,i*.5/d.length())):return false
	var n=ceili(d.length()/.4)
	for i in range(1,n+1):
		var p=a.lerp(b,float(i)/n)
		if !clear(p,h) or !free_of(boats,p,h):return false
	return true

func drawn(start,from,h0,ids,b,h1,flat,rest,boats):
	var pts=[]
	for id in ids:pts.append(Vector2(id)*.5)
	pts[-1]=b
	# She comes in along her mooring heading if there is room, else straight to the
	# berth and is swung there.
	for mode in 3:
		var tail=[]
		var aim=b
		if mode<2:
			var head=h1 if mode==0 else h1+PI
			aim=b-Vector2.from_angle(-head)/flat*1.5
			if !clear(aim,head) or !free_of(boats,aim,head):continue
			tail=[b]
		var knots=[start,from]
		var at=0
		while at<pts.size() and knots.size()<26:
			var next=-1
			var k=pts.size()-1
			# The farthest point she can steer straight for.
			while k>at:
				if sighted(knots[-1],aim if k==pts.size()-1 else pts[k],flat,boats):
					next=k
					break
				k-=maxi(1,(k-at)/3)
			if next<0:next=at+1
			if next>=pts.size()-1:
				knots.append(aim)
				break
			knots.append(pts[next])
			at=next
		knots.append_array(tail)
		var turned=((knots[2]-from)*flat).angle_to((from-start)*flat) if knots.size()>2 else .0
		if absf(turned)>1.75:
			# Nearly back past the way: round, not on the spot.
			for side in [-signf(turned),signf(turned)]:
				var off=from+Vector2.from_angle(-h0+side*1.2)/flat*1.9
				if clear(off,h0-side*1.2) and free_of(boats,off,h0-side*1.2):
					knots.insert(2,off)
					break
		for cut in [1.9,1.2,.7]:
			var line=rounded(knots,cut,flat)
			var long=.0
			var free=true
			for k in range(1,line.size()):long+=line[k].distance_to(line[k-1])
			for k in range(3,line.size(),3):
				var d=line[k]-line[k-1]
				var p=line[k]/flat
				if !clear(p,-d.angle(),rest if p.distance_to(b)<1. else KEEP+.03) or !free_of(boats,p,-d.angle()):
					free=false
					lost="corner %d of %d at %s aground %.2f"%[k,line.size(),p,ship.aground(p,-d.angle(),4)]
					break
			if free and sharp(line):
				free=false
				lost="too sharp a corner"
			if !free:continue
			var arrive=-(line[-1]-line[-3]).angle()
			var swing=angle_difference(h1,arrive)
			for s in [swing,swing-TAU*signf(swing)]:
				if absf(s)<3.9 and swings(b,h1,s,rest,boats):
					var course=finish(line,flat,s,start,b)
					if fits(course,rest):return course
			lost="no room to swing"
	return null

# A corner no boat can be steered round: she would turn about on the spot.
static func sharp(line)->bool:
	for k in range(5,line.size()-5):
		if absf((line[k]-line[k-5]).angle_to(line[k+5]-line[k]))>1.25:return true
	return false

# Corners of a line in degrees become curves in metres, a point every 12 cm.
static func rounded(knots,cut:float,flat:Vector2)->PackedVector2Array:
	var p=[]
	for k in knots:
		var q=k*flat
		if p.is_empty() or q.distance_to(p[-1])>.05:p.append(q)
	var out=PackedVector2Array([p[0]])
	for i in range(1,p.size()):
		if i==p.size()-1:
			run(out,p[i])
			break
		var a=p[i-1]-p[i]
		var b=p[i+1]-p[i]
		var d=minf(cut,minf(a.length()*(.5 if i>1 else .95),b.length()*(.5 if i<p.size()-2 else .95)))
		var from=p[i]+a.normalized()*d
		var to=p[i]+b.normalized()*d
		run(out,from)
		var n=maxi(2,ceili(d*2./.12))
		for k in range(1,n+1):
			var t=float(k)/n
			out.append(from.lerp(p[i],t).lerp(p[i].lerp(to,t),t))
	return out

static func run(out,to:Vector2):
	var from=out[-1]
	var n=ceili(from.distance_to(to)/.12)
	for k in range(1,n+1):out.append(from.lerp(to,float(k)/n))

# line in metres; back to the chart, with the speed every part of it allows.
func finish(line,flat,swing,start,b)->Dictionary:
	var sums=PackedFloat32Array([.0])
	for k in range(1,line.size()):sums.append(sums[-1]+line[k].distance_to(line[k-1]))
	var long=sums[-1]
	var n=line.size()
	var pace=PackedFloat32Array()
	pace.resize(n)
	pace.fill(2.7)
	var j=0
	var i=0
	for k in n:
		while j<n-1 and sums[j]<sums[k]+HALF:j+=1
		while i<k and sums[i+1]<sums[k]-HALF:i+=1
		if k>0 and k<n-1 and j>k and i<k:
			var bend=absf((line[k]-line[i]).angle_to(line[j]-line[k]))/maxf((sums[j]-sums[i])*.5,.2)
			pace[k]=clampf(TURN/maxf(bend,.01),.38,2.7)
	for k in range(n-2,-1,-1):pace[k]=minf(pace[k],sqrt(pace[k+1]*pace[k+1]+1.7*(sums[k+1]-sums[k])))
	for k in n:line[k]/=flat
	line[0]=start
	line[n-1]=b
	return {"line":line,"sums":sums,"length":long,"swing":swing,"pace":pace,"pivot":.0}

# The heading she really has at a point: felt over half a metre fore and aft, so a
# bend begins and ends softly.
func heading(course,s:float)->float:
	var long=course.length
	var p=along(course,s)[0]
	var a=along(course,maxf(.0,s-HALF))
	var b=along(course,minf(long,s+HALF))
	var d=b[0]-a[0]
	if s<HALF:d+=a[1].normalized()*(HALF-s)
	if s>long-HALF:d+=b[1].normalized()*(s+HALF-long)
	return atan2(-d.y,d.x*cos(p.y/w.R))

# The finished line once more, with the headings she will have on it.
func fits(course,rest:float)->bool:
	var n=ceili(course.length/.3)
	for i in range(1,n+1):
		var s=course.length*i/n
		var p=along(course,s)[0]
		var h=heading(course,s)
		var left=course.length-s
		var low=(rest if left<.45 else minf(rest,.0)) if left<1.2 else -.035
		# The whole bottom this time, the turn of the bilge too.
		if !clear(p,h,low) or ship.aground(p,h)>maxf(low,-.02):
			lost="aground on the way at %.1f of %.1f"%[s,course.length]
			return false
	return true

static func along(course,s)->Array:
	var sums=course.sums
	var i=clampi(sums.bsearch(s)-1,0,sums.size()-2)
	var t=clampf((s-sums[i])/maxf(sums[i+1]-sums[i],.00001),.0,1.)
	return [course.line[i].lerp(course.line[i+1],t),course.line[i+1]-course.line[i],lerpf(course.pace[i],course.pace[i+1],t)]

# Dubins: bend, straight, bend. Rows of [first turn, straight, second turn, signs, length].
static func bends(a:Vector2,ta:float,b:Vector2,tb:float,r:float)->Array:
	var out=[]
	for s1 in [-1.,1.]:
		for s2 in [-1.,1.]:
			var c1=a+Vector2.from_angle(ta+s1*PI*.5)*r
			var c2=b+Vector2.from_angle(tb+s2*PI*.5)*r
			var d=c2-c1
			var way
			var straight
			if s1==s2:
				if d.length()<.01:continue
				way=d.angle()
				straight=d.length()
			else:
				if d.length()<2.*r:continue
				straight=sqrt(d.length_squared()-4.*r*r)
				way=d.angle()+s1*atan2(2.*r,straight)
			var t1=fposmod(s1*(way-ta),TAU)
			var t2=fposmod(s2*(tb-way),TAU)
			if t1>TAU-.002:t1=.0
			if t2>TAU-.002:t2=.0
			out.append([t1,straight,t2,s1,s2,(t1+t2)*r+straight])
	return out

static func trace(a:Vector2,ta:float,path,r:float)->PackedVector2Array:
	var line=PackedVector2Array([a])
	var p=a
	var t=ta
	for part in 3:
		var long=path[part]*(r if part!=1 else 1.)
		var n=maxi(1,ceili(long/.12))
		if long<.0001:continue
		for i in n:
			var d=long/n
			if part==1:p+=Vector2.from_angle(t)*d
			else:
				var turn=path[3 if part==0 else 4]*d/r
				p+=Vector2.from_angle(t+turn*.5)*d
				t+=turn
			line.append(p)
	return line
