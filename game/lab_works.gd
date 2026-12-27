extends RefCounted
# The buildings of test mode (F4 to F9: tower, hall, shrine and so on) go up like all
# others: sills on driven posts, then posts, braces and roof timbers, then the finished
# model. They need no builder. Until the last beam lies they are a building site:
# nothing shoots from it and it is not in the list of finished ones (main.lab_sites).
# Saved are place, kind, angle and how far the work is.
const TAKES=9.
const SETTLE=.6       # so long the timber is still seen when the building is there
const RISE=[-.15,-.26,.19,.28]
# Which timber frame of craft.gd stands in for it, and how large.
const KIT={"tower":["lookout",1.],"longhouse":["hall",1.],"shrine":["lodge",1.1],"beacon":["lookout",.62],"statue":["lodge",.95],"fence":["lodge",.5]}
var g
var w
var rows=[]
var leaving=[]

func _init(game):
	g=game
	w=g.world

func begin(p,id,angle,t=.0):
	var row={"p":p,"id":id,"angle":angle,"t":t}
	rows.append(row)
	w.block(p,g.A.ACTIONS[id].radius)
	w.revision+=1
	draw(row)
	return row

func dress(row):
	var o=Node3D.new()
	g.board.add_child(o)
	o.transform=Transform3D(w.frame(row.p).rotated(w.up(row.p),row.angle),w.spot(row.p))
	var kit=KIT[row.id]
	row.node=o
	row.parts=g.craft.frame(o,kit[0],kit[1],0)

func draw(row,gain=1.):
	if !row.has("node"):dress(row)
	for i in 4:
		var k=smoothstep(.0,.06,row.t) if i==0 else smoothstep(.25*i-.03,.25*i+.03,row.t)
		var fade=k*gain
		var m=row.parts[i]
		m.visible=fade>.001
		m.position.y=RISE[i]*(1.-k)
		m.rotation.y=(.035 if i%2 else -.034)*(1.-k)
		m.transparency=clampf(1.-fade,.0,1.)

func towers()->int:
	return rows.filter(func(r):return r.id=="tower").size()

func step(dt):
	for row in rows.duplicate():
		if w.altitude(row.p)<.13:
			# The sea took the ground from under it.
			drop(row)
			continue
		var before=floori(row.t*4.)
		row.t=minf(1.,row.t+dt/TAKES)
		if floori(row.t*4.)>before:g.mixbus.work_hit(row.p,700000+int(row.p.x*8.),"lift" if before==2 else "beam")
		draw(row)
		if row.t<1.:continue
		rows.erase(row)
		w.unblock(row.p)
		if g.place_lab(row.p,row.id,row.angle,true):
			g.mixbus.work_hit(row.p,700000,"finish")
			g.inform(g.A.ACTIONS[row.id].title+" complete",1.6)
			row.shell=shell(row)
			for m in row.shell:m.transparency=1.
		leaving.append([row,SETTLE])
	for one in leaving.duplicate():
		one[1]-=dt
		var k=clampf(one[1]/SETTLE,.0,1.)
		draw(one[0],smoothstep(.0,.7,k))
		for m in one[0].get("shell",[]):
			if is_instance_valid(m):m.transparency=smoothstep(.3,1.,k)
		if one[1]<=.0:
			one[0].node.queue_free()
			leaving.erase(one)

# Trials only: as if the time had passed.
func hurry():
	while !rows.is_empty():step(.25)

func shell(row)->Array:
	var o=null
	if row.id=="tower":
		var t=g.climate.towers.back()
		if t.p.is_equal_approx(row.p):o=t.tower
	else:
		var r=g.outposts.post(row.p)
		if r:o=r.node
	if !is_instance_valid(o):return []
	return o.find_children("*","MeshInstance3D",true,false)+([o] if o is MeshInstance3D else [])

func drop(row):
	rows.erase(row)
	w.unblock(row.p)
	leaving.append([row,SETTLE])

func pack()->Array:
	return rows.map(func(r):return {"p":r.p,"id":r.id,"angle":r.angle,"t":r.t})

static func valid(list)->bool:
	if !(list is Array) or list.size()>64:return false
	for r in list:
		if !(r is Dictionary) or !KIT.has(r.get("id")) or !(r.get("p") is Vector2) or !r.p.is_finite():return false
		for key in ["angle","t"]:
			if !(r.get(key) is float) or !is_finite(r[key]):return false
		if r.t<.0 or r.t>=1.:return false
	return true

func restore(list):
	for r in rows:
		if r.has("node") and is_instance_valid(r.node):r.node.queue_free()
	rows.clear()
	for r in list:begin(r.p,r.id,r.angle,r.t)
