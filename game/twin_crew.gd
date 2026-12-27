extends "res://construction.gd"

# The red carpenters of the Twin Gates. They are the same people as the blue
# ones: two leave the hearth with timber, walk to the plot, set the sills and
# hammer the frame together. Only the colour, the hearth and the purse differ.
# Two woodmen live here as well. They fetch logs from the trees round the red
# hearth all day. They are scenery: nobody fights, counts or saves them.
const CUTS=9
var o
var woodmen=[]
var trees=[]
var trees_at=-1

func _init(game,owner_ref):
	super(game)
	o=owner_ref
	side=1

func hearth()->Vector2:
	return g.RED

func rows()->Array:
	return o.s.houses

func door_open()->bool:
	return o.home_stands()

# The rules of main.reason() for a lodge, seen from the other hearth.
func fits(p)->bool:
	if !w.edits.is_empty() or p.distance_to(g.RED)>11. or w.altitude(p)<.52 or !w.build_ground(p,"lodge"):return false
	for b in w.occupied:
		if p.distance_to(b[0])<b[1]+1.5:return false
	for b in w.props:
		if b.p.distance_squared_to(p)<1.69:return false
	for u in g.units:
		if !u.ship and p.distance_squared_to(u.p)<1.3:return false
	for l in rows():
		if !l.has("crew"):continue
		for h in l.crew.hands:
			if h.state!="gone" and (h.p.distance_squared_to(p)<1.51 or h.foot.distance_squared_to(p)<1.51):return false
	return true

func raise(p,duration)->bool:
	var plans=plan(p)
	if plans.is_empty():return false
	var node=g.building("house",p,1.045,side,angle(p))
	var l={"p":p,"node":node,"time":float(duration)}
	rows().append(l)
	w.revision+=1
	begin(l,plans,false)
	g.mixbus.spot("click",p,.3,.4)
	return true

# A loaded match: the houses stand again before the ground is restored.
func rebuild(list):
	for l in list:
		l.node=g.building("house",l.p,1.045,side,angle(l.p))
		rows().append(l)

func complete(_l):
	o.s.built+=1

func give_up(l):
	o.s.light=minf(150.,o.s.light+floori(g.A.ACTIONS.lodge.light*l.time/BUILD_TIME))
	g.outposts.break_up(g.outposts.post(l.p,side),Vector2.ZERO,false,"withdrawn")

func step(dt):
	super(dt)
	fetch(dt)

# --- logs -------------------------------------------------------------------

# Trees in sight of the hearth, the near ones first. Looked up again only when
# the land has changed.
func forest()->Array:
	if trees_at==w.revision:return trees
	trees_at=w.revision
	trees=[]
	for obj in w.props:
		if obj.kind!=w.trees and obj.kind!=w.oak or obj.get("cleared",false):continue
		var d=obj.p.distance_to(g.RED)
		if d>4. and d<13.:trees.append(obj)
	trees.sort_custom(func(a,b):return a.p.distance_squared_to(g.RED)<b.p.distance_squared_to(g.RED))
	return trees

func fetch(dt):
	if !o.home_stands() or g.elapsed<4.:
		for m in woodmen:m.actor.node.queue_free()
		woodmen.clear()
		return
	if woodmen.size()<2 and g.tick_count%80==0 and !forest().is_empty():
		var actor=make_hand()
		if gear.meshes.has("axe"):actor.grip.mesh=gear.meshes.axe
		var h={"id":49000+woodmen.size(),"home":g.RED,"foot":g.RED,"p":g.RED,"yaw":.0,"route":PackedVector2Array(),"index":0,"rev":w.revision,"state":"gone","age":0,"delay":40+120*woodmen.size(),
			"swing":0,"hits":0,"walk":.0,"appear":0,"load_ticks":0,"clip":"idle","cursor":1.98,"before":"idle","earlier":1.98,"blend":6,"tree":g.RED,"trip":woodmen.size()*5}
		actor.node.visible=false
		woodmen.append({"actor":actor,"h":h})
	for m in woodmen:woodman(m.h,m.actor,dt)

func woodman(h,actor,dt):
	h.age+=1
	match h.state:
		"gone":
			if h.age>=h.delay and w.edits.is_empty():leave(h)
		"out","back":walk(h,dt)
		"work":chop(h,dt)
		"fade":
			if h.age>=16:
				enter(h,"gone")
				h.delay=160+40*(h.trip%4)
	if h.state=="gone":h.appear=0
	elif h.state=="fade":h.appear=maxi(0,h.appear-3)
	else:h.appear=mini(48,h.appear+4)
	h.load_ticks=mini(11,h.load_ticks+1) if h.state in ["back","fade"] and h.hits>=CUTS else 0
	var near=g.distance<46. and h.p.distance_squared_to(g.centre)<1100. and h.state!="gone"
	if !near:
		actor.node.visible=false
		actor.opacity=-1.
		return
	phase(h)
	show_hand(h,actor)

func leave(h):
	h.age=0
	var list=forest()
	if list.is_empty():return
	h.trip+=1
	var tree=list[(h.trip*3+h.id)%mini(list.size(),12)]
	var from=doors(tree.p)
	if from.is_empty():return
	for i in 5:
		var foot=tree.p+tree.p.direction_to(from[0]).rotated([.0,.7,-.7,1.4,-1.4][i])*.62
		if !dry(foot):continue
		var route=walk_path(from[0],foot)
		if route.is_empty():continue
		h.home=from[0]
		h.p=from[0]
		h.foot=foot
		h.tree=tree.p
		h.route=route
		h.index=0
		h.hits=0
		h.rev=w.revision
		h.yaw=PI*.5-(route[0]-h.p).angle()
		enter(h,"out")
		return

func chop(h,_dt):
	var d=h.tree-h.p
	h.yaw=rotate_toward(h.yaw,PI*.5-d.angle(),.24)
	if h.age<8:return
	h.swing+=1
	if h.swing>CYCLE+6:
		h.swing=1
		if h.hits>=CUTS:
			guide(h,true)
			return
	if h.swing!=CONTACT:return
	h.hits+=1
	g.mixbus.work_hit(h.p,h.id,"cut")
