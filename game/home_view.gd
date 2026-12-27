extends Node3D

# Stakes around prisoners, and the warmth of a lodge with people at its
# door. Rebuilt from cells.gd and cradle.gd rows.
const Soil=preload("res://foot_soil.gd")
const Ring=preload("res://prison_ring.gd")
const Gate=preload("res://prison_gate.gd")
const Prison=preload("res://prison.gd")
var g
var w
var o
var pens={}
var warm={}
var sent={}
var floats=[]

func _init(game,owner_ref):
	g=game
	o=owner_ref
	w=g.world
	name="Homes"

func reset():
	for id in pens:
		if is_instance_valid(pens[id].root):pens[id].root.queue_free()
	pens={}
	for id in warm:
		if is_instance_valid(warm[id].root):warm[id].root.queue_free()
	warm={}
	for f in floats:
		if is_instance_valid(f.node):f.node.queue_free()
	floats=[]
	sent={}

# One prison: the ring of stakes, the gate in it, bare ground and a red light.
func _pen(row):
	var ring:float=o.cells.GATE
	var v={"root":Node3D.new()}
	add_child(v.root)
	v.root.transform=Transform3D(w.frame(row.p),w.spot(row.p))
	v.at=v.root.position
	var low=func(x,z):return -_level(v.root,Vector3(x,.0,z)*ring)
	if Ring.ready():
		g.climate.draw_asset("stakes",row.p,1.).free()
		v.stakes=Ring.crowd(g,v.root,"pen",ring,row.f,low,_wood(),func(i):return _chance(row.id*31+i))
		Ring.rails(g,v.root,"pen",ring,row.f,low,Gate.paint(g,row.holder))
	var at=Vector3(row.f.x*ring,.0,row.f.y*ring)
	at.y=_level(v.root,at)
	v.gate=Gate.build(g,v.root,at,row.f,row.holder,"pen",ring)
	v.soil=Soil.lay(g,v.root,row.p,ring+.18,.75,ring,.9)
	v.soil_at=v.soil.position
	v.lamp=g.fx.radiance(v.root,Color("ff7d4a"),4.8,1.7,.9,1.3)
	pens[row.id]=v
	return v

# Height of the ground under a point of the prison, seen from its middle.
func _level(root,off)->float:
	var up=root.basis.y.normalized()
	var to=root.position+root.basis*Vector3(off.x,.0,off.z)
	return (up*(to.normalized().dot(up))).length()*(w.R+w.altitude(w.coords(to)))-root.position.length()

static func _chance(n:int)->float:
	return fposmod(sin(n*127.1+3.7)*43758.5453,1.)

var wood
func _wood():
	if wood==null or g.climate.materials.get("pen_stakes")!=wood:
		wood=g.climate.materials.stakesfalse.duplicate()
		Soil.root(g.climate,wood,.24)
		wood.set_shader_parameter("rim",.30)
		g.climate.materials.pen_stakes=wood
	return wood

func render(dt):
	var now=g.tick_count*.025+(minf(.025,g.step_bank) if g.state=="play" else .0)
	for row in o.cells.rows:
		var v=pens.get(row.id)
		if row.get("gone",false):
			if v!=null:
				v.root.queue_free()
				pens.erase(row.id)
			continue
		if v==null:v=_pen(row)
		var share=clampf(row.work/float(o.cells.TICKS),.0,1.)
		if row.open<0:
			v.force=move_toward(v.get("force",.0),1. if row.get("hands",0)>0 else .0,dt*6.)
			Gate.pose(v.gate,-1.,share,Prison.beat_now(o.cells.beats.get(row.id,{}),now*40.-g.tick_count),v.force)
			v.lamp.light_energy=g.fx.test_gain*(.7+.12*sin(now*5.1))
			continue
		var t=now*40.-row.open
		Gate.pose(v.gate,t,share,Prison.Clips.PEAK,1.)
		# A light goes up for everybody who walks out.
		if !v.has("freed"):
			v.freed=true
			if t<200.:
				var door=Prison.at(o.cells.pen(row),.0,o.cells.GATE)
				for i in 7:
					var glow=g.fx.flame(self,Color("ffc66e"),.5,.62,.0)
					floats.append({"node":glow,"p":door+Vector2.from_angle(i*2.4)*(.25+.17*i),"born":row.open*.025+1.5+i*.21,"i":i})
		v.lamp.light_energy=g.fx.test_gain*.8*exp(-.02*t)
		# The empty ring goes down into the soft ground, slowly at first.
		var k=clampf((t-row.out-Prison.STAND)/float(Prison.SINK),.0,1.)
		if k<=.0:continue
		var down=2.0*k*k*(2.-k)
		v.root.position=v.at-v.root.basis.y.normalized()*down
		v.soil.position=v.soil_at+Vector3.UP*down
		v.soil.set_instance_shader_parameter("ground",Vector4(o.cells.GATE+.18,.75,.9*(1.-smoothstep(.35,1.,k)),-9.))
	_lodges(now)
	_floats(now)

func _lodges(now):
	for id in o.cradle.resting:
		if o.cradle.resting[id].size()<1 or warm.has(id):continue
		var s=g.village.registry.get(id)
		if s==null:continue
		var root=Node3D.new()
		add_child(root)
		root.transform=Transform3D(w.frame(s.p),w.spot(s.p))
		warm[id]={"root":root,"glow":.0,"lamp":g.fx.radiance(root,Color("ffab57"),4.6,1.,.0,1.2),"halo":g.fx.flame(root,Color("ffb560"),3.2,2.6,.0),"seat":[]}
		warm[id].halo.position.y=1.
	for id in warm.keys():
		var v=warm[id]
		var n=o.cradle.resting.get(id,[]).size()
		v.glow=move_toward(v.glow,minf(1.,n*.34),.016)
		if v.glow<=.0 and n==0:
			v.root.queue_free()
			warm.erase(id)
			continue
		var grow=o.cradle.progress.get(id,.0)
		v.lamp.light_energy=g.fx.test_gain*v.glow*(1.+1.4*grow+.12*sin(now*3.7))
		v.halo.set_instance_shader_parameter("glaze",Vector4(1.,.42,.11,v.glow*(.16+.34*grow)))
	for b in o.cradle.births:
		if sent.has(b.at):continue
		sent[b.at]=true
		if now-b.at*.025>5.:continue
		for i in 5:
			var node=g.fx.flame(self,Color("ffc66e"),.5,.62,.0)
			floats.append({"node":node,"p":b.p+Vector2.from_angle(i*1.257+.4)*.7,"born":b.at*.025+i*.16,"i":i})

func _floats(now):
	for i in range(floats.size()-1,-1,-1):
		var f=floats[i]
		var t=now-f.born
		if t>8.5:
			f.node.queue_free()
			floats.remove_at(i)
			continue
		f.node.position=w.spot(f.p+Vector2(sin(t*.8+f.i)*.22,cos(t*.6+f.i*2.)*.18),1.+t*.72)
		f.node.set_instance_shader_parameter("glaze",Vector4(1.,.5,.14,smoothstep(.0,.6,t)*(1.-smoothstep(5.8,8.4,t))))
