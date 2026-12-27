extends RefCounted
# Small helpers for the scenes of missions 4 and 5 and of Slack Water, on top of
# the world shots of broll.gd: a line of boats, a rock like a tooth in the sea, a
# lens that says where it stands, people who only count as dots in a wide picture.
const S=preload("res://stagecraft.gd")
const B=preload("res://broll.gd")

# What B.water and B.headland want to know.
static func wish(c,near:Vector2,extra:Dictionary={})->Dictionary:
	var o={"near":near,"dir":B.sun_side(c),"seed":0,"sign":1.,"secs":7.,"fov":34.}
	o.merge(extra,true)
	return o

# Boats in open order, the first one at p. Gone on the next cut. crew: roles of each.
static func fleet(c,h,p:Vector2,way:Vector2,n:int,secs:float,o:Dictionary={})->Array:
	var out=[]
	var side=B.left(way)
	for i in n:
		var at=B.go(c,B.go(c,p,way,-o.get("gap",3.2)*i),side,[.0,1.5,-1.3,.6,2.6][i%5]*o.get("wide",1.))
		var b=c.boat(at,way,{"sail":o.get("sail",1.),"lantern":o.get("lantern",true),"red":o.get("red",false)})
		h.own(b)
		var crew=o.get("crew",["villager"])
		for j in crew.size():
			var who=c.actor(crew[j],1 if o.get("red",false) else 0,at)
			c.board(who,b,j)
			h.own(who)
		c.sail(b,B.go(c,at,way,o.get("speed",.62)*(secs+2.)),secs+2.,"linear")
		out.append(b)
	return out

# The lens at map point p, h over the land or water there, looking at q.
static func eye(c,p:Vector2,h:float,q:Vector2,qh:float=.4,extra:Dictionary={})->Dictionary:
	return B.lens(c,B.eye_at(c,p,h),B.eye_at(c,q,qh),extra)

# A rock like a tooth in the sea, with foam round it.
static func tooth(c,p:Vector2,wide:float=1.3,high:float=2.4)->MeshInstance3D:
	S.M.ready(c,["crag"])
	return S.skerry(c,p,.6,wide,high,Color(.20,.20,.23))

# A straight line over land that ends in `to`: no sea, no house, no wall on it, and
# the light from ahead. Returns the direction of the flight.
static func over_land(c,to:Vector2,long:float)->Vector2:
	var best=INF
	var out=Vector2.RIGHT
	var h:float=c.w.altitude(to)
	for k in 36:
		var d=Vector2.from_angle(k*TAU/36.)
		var cost=-.9*d.dot(B.sun_side(c))
		var i=1.5
		while i<=long:
			var q=B.go(c,to,d,-i)
			var e:float=c.w.altitude(q)
			cost+=(1.1 if e<.18 else .0)+maxf(.0,absf(e-h)-.6)*.35+(.5 if B.built(c,q,.9) else .0)
			i+=1.2
		if cost<best:
			best=cost
			out=d
	return out

# The most level place near by, dry and without a house on it.
static func lawn(c,near:Vector2,reach:float=4.,r:float=1.3)->Vector2:
	var best=INF
	var out=near
	for q in B.around(c,near,reach,.55):
		var e:float=c.w.altitude(q)
		if e<.2:continue
		var cost=B.steepness(c,q,r)*2.+B.steepness(c,q,r*.5)*2.+B.gap(c,q,near)*.05+(3. if B.built(c,q,r) else .0)
		if cost<best:
			best=cost
			out=q
	return out

# No house and no tower of the village near p, for the whole scene.
static func bare(c,p:Vector2,r:float):S.vacate(c,Vector2(9999.,.0),p,r)

# The later huts of a village are kept with the outposts, so vacate() passes them by.
static func no_huts(c,p:Vector2,r:float):
	for q in c.g.outposts.records:
		if !q.alive or !q.kind in ["house","hall","hearth"] or q.p.distance_to(p)>r or !is_instance_valid(q.node) or !q.node.visible:continue
		c.hidden_units.append([q.node,true])
		q.node.visible=false

# No watchtower over the picture. The houses stay.
static func no_towers(c,p:Vector2,r:float):
	for t in c.g.climate.towers:
		if t.p.distance_to(p)<r:S.vacate(c,Vector2(9999.,.0),t.p,.4)

# No old stone (Weather, Tide, Needle ...) near p. Only its body goes, and it is back
# with everybody else when the scene is over.
static func no_stones(c,p:Vector2,r:float):
	var all=c.g.worship
	if !all or !all.view:return
	for s in all.vigils.stones:
		var v=all.view.rows.get(s.id)
		if v==null or s.p.distance_to(p)>r or !is_instance_valid(v.mesh) or !v.mesh.visible:continue
		c.hidden_units.append([v.mesh,true])
		v.mesh.visible=false

static func light_up(c,row,late:float,secs:float=.8):
	await c.wait(late)
	if !c.dead:c.kindle(row,secs)
