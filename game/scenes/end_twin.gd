extends RefCounted
# "Same time tomorrow?" Both beacons throw light until it meets over the strait. A row of
# spears goes down. A gull flies over to them, because now one can. Then one lantern rises
# for everybody who did not see it, theirs as well, until nobody can say whose is whose.
# Six shots: the lights meet / the spears / the gull / two lanterns / the strait / the boat.
# One long evening: the sun goes down behind the strait in the fifth, the blue hour is last.
const S=preload("res://stagecraft.gd")
const H=preload("res://stage_home.gd")
const B=preload("res://stagecraft_b.gd")
const World=preload("res://broll.gd")
const STILLS=[1.5,4.,6.4,8.5,11.5,13.,16.,18.,21.5,24.,27.,29.8,31.5,34.,36.]
# How far the second gull flies beside the first one, and where in a fire its light begins.
const ASIDE=1.7
const FLAME=.24
# Blue, green and sand: nobody of ours stands there in their red.
const OURS=[Color(.24,.22,.17),Color(.05,.09,.26),Color(.04,.17,.16)]
# The sun just over the water, and what it is two breaths later.
const SUNSET=[{"night":.0,"sunset":1.,"exposure":.76},{"night":.08,"sunset":1.,"exposure":.76}]
static func run(c):
	var g=c.g
	var a:Vector2=g.gates[0].p
	var b:Vector2=g.gates[1].p
	var d:Vector2=b-a
	d.x=wrapf(d.x,-c.w.span*.5,c.w.span*.5)
	var bay=S.stage_shore(c,a+d.normalized()*3.,5.,16.)
	var sea:Vector2=bay.sea
	var side:Vector2=bay.side
	var p:Vector2=bay.crest.lerp(bay.p,.5)
	S.Ground.beach(c,[[p,p-sea*2.7,3.2]])
	H.clear(c,p,13.)
	# The lights over the gates would hang in the air behind the hill.
	for gate in g.gates:
		if is_instance_valid(gate.orb) and gate.orb.visible:
			c.hidden_units.append([gate.orb,true])
			gate.orb.visible=false
	# The lake in the crater comes through the open side of the mountain, a loose plate of
	# fire over their beach. Its own clock shows it again every frame, so no lens sees its layer.
	var lake=g.climate.molten
	if lake:
		lake.pool.layers=0
		lake.spray.layers=0
		c.stage.tree_exiting.connect(func():
			if is_instance_valid(lake.pool):lake.pool.layers=1
			if is_instance_valid(lake.spray):lake.spray.layers=1)
	c.light("gold",0)
	c.music("mu_end_twin",.8,.4)
	S.place(c,"amb_shore_night",.12)
	c.fill(.7)
	c.hand(.2)
	# The nearest low beach over there that a camera on this side can see.
	var q0:Vector2=bay.berth+sea*9.
	var best=INF
	for k in 17:
		var dir=sea.rotated((k-8)*.07)
		for i in 36:
			var q=bay.berth+dir*(5.+.6*i)
			var h=c.w.altitude(q)
			if h<.12 or h>.75 or !c.w.passable(q):continue
			var cost=.12*i+absf(k-8)*.12
			for e in [Vector2(1.6,0),Vector2(-1.6,0),Vector2(0,1.6),Vector2(0,-1.6)]:cost+=1.6*absf(c.w.altitude(q+e)-h)
			if !S.sees(c,p-sea*3.,2.4,q,.4):cost+=4.
			if cost<best:
				best=cost
				q0=q
	S.Ground.beach(c,[[q0,q0,2.7]],3.5)
	H.clear(c,q0,7.)
	var far=[]
	if best<INF:far=c.crowd(9,q0,2.1,{"team":1,"face":-sea,"roles":["person","villager","person","person"],"gap":.7})
	var nav=c.actor("navigator",0,p-sea*1.7-side*.6,{"face":sea})
	# Each light has a beacon fire that carries it, in a ring of stones on dry sand. Both burn
	# before the first picture and stay where they are in every later one.
	var ours:Vector2=beacon(c,p+side*3.3,sea)
	var theirs:Vector2=beacon(c,q0-sea*.7,-sea)
	for who in far.duplicate():
		if who.p.distance_to(theirs)<.75:
			far.erase(who)
			c.dismiss(who)
	# Six of ours in a loose row along the water, each with a spear, up to the fire.
	var row=[]
	var spears=[]
	for i in 6:
		var q=p+side*(1.02*(i-3)+.12*sin(i*3.))+sea*(.25*sin(i*2.3)+.1)
		if !c.w.passable(q) or c.w.altitude(q)<.08 or q.distance_to(ours)<.75:continue
		var who=c.actor(["person","villager","woman","person","person","villager","person"][i],0,q,{"face":sea}.merged({"cloth":OURS[i%3]} if i in [1,2,5] else {}))
		var o=B.spear(c,who)
		o.set_meta("up",1.)
		o.set_meta("lay",[q+sea*.5+side*.1,(side+sea*(.5*sin(i*4.))).normalized()])
		row.append(who)
		spears.append(o)
	H.easy(c)
	S.stars(c)
	# The standing stone of the gate filled the middle of the last picture, and one more
	# stood right under the first lens.
	for q in c.w.occupied:
		if q[0].distance_to(p-side*1.9-sea*.5)<2.4:bare(c,q[0],.6)
	for q in [p-sea*8.2+side*1.6,p-sea*7.+side*4.,p-sea*5.6+side*6.4]:bare(c,q,3.)
	# The mooring of the ferry stands right beside the first lens and the last one.
	var last:Vector2=bay.p.lerp(bay.edge,.4)
	near_lens(c,[last-sea*8.5-side*.6,last-sea*7.-side*3.],3.6)
	# 1. Their light sets out, ours answers, and they meet over the water.
	# Each light leaves the flame of its own beacon. From this end of the row the lens sees the
	# whole arch from the side.
	var h0:float=maxf(.0,c.w.altitude(ours))+FLAME
	var h1:float=maxf(.0,c.w.altitude(theirs))+FLAME
	var top:float=(h0+h1)*.5+2.6
	var red=Color(1.,.36,.2)
	var blue0=Color(.42,.66,1.)
	c.light("dusk",6.)
	c.focus(null,0,.0)
	c.cam(S.shot(c,p-sea*8.2+side*1.6,2.4,p+sea*4.-side*1.4,1.8,{"fov":42}),S.shot(c,p-sea*7.7+side*4.6,4.3,p+sea*3.7-side*.5,1.7,{"fov":45}),6.2,"soft")
	c.glow(theirs,3.,red,1.6,6.,.4)
	H.star(c,c.w.up(theirs)*(c.w.R+h1),red,2.6,3.4)
	tail(c,theirs,h1,ours,h0,top,red,2.9)
	await c.wait(.8)
	c.glow(ours,2.2,blue0,2.,4.,.5)
	H.star(c,c.w.up(ours)*(c.w.R+h0),blue0,1.3,3.)
	tail(c,ours,h0,theirs,h1,top,blue0,2.3)
	await c.wait(2.3)
	c.sound("capture",p,.6)
	meet(c,ours,theirs,top)
	await c.wait(3.1)
	for q in c.glows:q.energy=.35;q.rate=1.
	for o in c.stage.get_children():
		if o is MeshInstance3D and o.material_override is ShaderMaterial and o.material_override.shader==preload("res://cinema_arc.gdshader"):o.visible=false
	# 2. Along the row, low over the wet sand. One after another they put it down.
	# Only three are heard: one in her pause, two after her last word.
	for i in spears.size():
		var turn=(i*3)%7
		drop(c,row[i],spears[i],{5:4.05,6:4.8}.get(turn,1.3+.42*turn),turn in [2,5,6])
	# The lens passes over the end of their beach: whoever stands there steps aside.
	for who in far:who.set_visible(false)
	# Straight into the low sun: its mirror on the water was one white hole.
	c.light("dusk",0,{"exposure":.84})
	c.say("tw_1")
	c.focus(p,0,.04)
	await c.cam(S.shot(c,p-side*7.4+sea*3.2,1.,p-side*.4+sea*2.3,.6,{"fov":32}),S.shot(c,p-side*5.4+sea*6.,1.9,p+side*1.8+sea*2.1,.6,{"fov":32}),5.6,"linear")
	# 3. A gull goes over to the others. Nobody shoots at it.
	for who in far:who.set_visible(true)
	if !far.is_empty():c.pose(far,"easy",.0,.86)
	# Her words stand at the bottom of the picture: nobody of ours may stand behind them.
	for i in row.size():
		if i<row.size()-3:row[i].set_visible(false)
	nav.set_visible(false)
	var over=World.bear(c,p,q0)
	c.say("tw_2")
	World.bird(c,{"to":q0,"dir0":over,"light":"dusk","tint":{"night":.16},"secs":5.,"speed":2.,"birds":1,"high":2.2})
	second(c,c.focus_to,over)
	await c.wait(5.)
	for who in row+[nav]:who.set_visible(true)
	# 4. A true count, both colours. The first two leave side by side.
	var lost=clampi(g.next_unit_id-1-g.units.size(),8,60)
	# The bench ends its match after one second, before anybody has fallen.
	if g.elapsed<5. and OS.get_cmdline_user_args().has("--test-run"):lost=40
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("lost="):lost=int(arg.substr(5))
	var half=ceili(lost*.5)
	var mid:Vector2=bay.berth.lerp(q0,.5)
	c.light("dusk",0,{"night":.24,"exposure":.92})
	# Each shore sends its own and the other's, out of the hands of those who stand there: the
	# wind carries all of them to the middle. They left before the picture opens. None may grow
	# out of the sand while we look, so a third goes before this shot and before each of the next two.
	var send=func(part:int):
		for k in 2:
			var folk:Array=[row,far][k]
			var out:Vector2=sea if k==0 else -sea
			var pts=folk.map(func(who):return who.p+out*.35)
			if pts.is_empty():pts=[[p,q0][k]]
			for red0 in 2:
				var all=(half if red0==0 else lost-half)
				var mine=all/2 if (k==1)==(red0==0) else all-all/2
				var n=(mine+2-part)/3
				if n<1:continue
				var s=c.lanterns(n,{"points":pts,"over":4.4,"size":.6,"wind":out*.34+side*(.05 if red0==0 else -.05),"lift":.95,"red":red0==1})
				if s:s.born-=6.4 if part<2 else 8.2
	send.call(0)
	# The first two rise from between the men, and she stands behind them, one gap further on:
	# right behind the light she had a lamp for a head.
	var from:Vector2=p+side*.5+sea*.3
	nav.p=p-side*.45-sea*.6
	c.face(nav,sea,true)
	twin(c,sea)
	c.pose(row+[nav],"look_up",.0,.8)
	await World.follow_light(c,{"at":from,"dir":over,"yaw":clear_side(c,from,over),"light":"","secs":5.4,"more":0,"rise":6.,"size":.3,"pitch":3.,"d":12.})
	send.call(1)
	# 5. The strait from its own middle, into the sun: a shore at each side, the light on the
	# water between them and every lantern against a burning sky.
	c.light("dusk",0,SUNSET[0])
	c.light("dusk",7.,SUNSET[1])
	c.fill(.12)
	c.focus(null,0,.0)
	var west:Vector2=World.sun_side(c)
	var open=1. if side.dot(west)>.0 else -1.
	var glow:Vector2=(side*open).lerp(west,.5).normalized()
	print("SCENE sunset over the strait, sun off its line by ",snappedf(rad_to_deg((side*open).angle_to(west)),1.))
	# Nearer to our side: the road of light falls on open water, not on their sand.
	var eye:Vector2=World.go(c,mid,-over,2.4)
	await c.cam(World.horizon(c,World.go(c,eye,-side*open,6.5),1.3,glow,{"sun":8.,"lift":6.,"fov":46.}),World.horizon(c,World.go(c,eye,-side*open,10.5),3.6,glow,{"sun":6.,"lift":3.5,"fov":46.}),7.,"linear")
	c.fill(.7)
	c.light("blue",0,{"night":.40,"sunset":.95,"exposure":1.})
	c.light("blue",9.,{"night":.62,"sunset":.7,"exposure":1.02})
	# 6. One boat between the two. Someone over there lifts an arm.
	for who in row:who.set_visible(false)
	send.call(2)
	# She keeps her side to us all the way, so that both people in her can be seen, and a small
	# lamp: a big one on the bow looked like a boat on fire.
	var away:Vector2=(side+sea*.35).normalized()
	var other=c.boat(bay.berth+sea*3.4-side*.4,away,{"sail":.6,"red":true,"size":.9})
	if other.lamp:
		other.lamp.red=true
		other.lamp.size=.4
	var rower=c.actor("person",1,other.p)
	var waver=c.actor("person",1,other.p)
	c.board(rower,other,2)
	c.board(waver,other,3,"stand")
	waver.yaw=c.heading(waver,p-other.p)-c.dir_yaw(away)
	S.stars(c,[rower,waver])
	nav.token+=1
	nav.moving=false
	nav.p=bay.p.lerp(bay.edge,.4)-side*.2
	c.face(nav,sea,true)
	c.pose(nav,"easy",.0,.86)
	c.look(nav,other)
	c.sail(other,other.p+away*6.,22.,"in")
	c.focus(null,0,.0)
	c.cam(S.shot(c,nav.p-sea*5.6+side*1.6,1.3,nav.p+sea*3.-side*6.,.7,{"fov":36}),S.shot(c,nav.p-sea*8.5-side*.4,3.6,nav.p+sea*5.-side*7.,1.1,{"fov":38}),9.,"soft")
	await c.wait(1.6)
	c.pose(nav,"wave",.8)
	answer(c,waver,1.3)
	await c.say("tw_3")
	c.card("Nobody has to stand watch tonight.",["%d lanterns, one for each of them"%(lost)])
	await c.wait(1.5)
	c.pose(nav,"easy",1.2,.86)
	await c.wait(1.6)

# Whatever is built within r of a place, out of the picture until the scene is over.
static func bare(c,q:Vector2,r:float):
	for o in c.g.board.get_children()+c.g.climate.get_children()+c.w.get_children():
		if !(o is Node3D) or !o.visible or o.position.length()<c.w.R-1. or c.stage.is_ancestor_of(o) or o==c.stage or c.w.coords(o.position).distance_to(q)>r:continue
		c.hidden_units.append([o,true])
		o.visible=false

# Whatever stands beside the glass, measured on the mesh itself: the foot of a gate is
# part of something whose own origin lies elsewhere.
static func near_lens(c,eyes:Array,r:float):
	for m in c.g.board.find_children("*","MeshInstance3D",true,false):
		if m==c.w or c.stage.is_ancestor_of(m) or m.mesh==null or !m.is_visible_in_tree():continue
		var at:Vector3=m.global_transform*m.get_aabb().get_center()
		var big:float=(m.get_aabb().size*m.global_basis.get_scale()).length()
		if big<.5 or big>14. or at.length()<c.w.R*.8:continue
		var q:Vector2=c.w.coords(at)
		if !eyes.any(func(e):return e.distance_to(q)<r):continue
		print("SCENE beside the glass ",m.get_path())
		c.hidden_units.append([m,true])
		m.visible=false

# Their shore stands behind ours in the shot of the first two lanterns. The lens goes as far
# round as it takes that neither of them rises through a crown or a tower on the way up; a
# tree that is still in the way stays out of the scene. It is the flight of follow_light()
# in broll.gd, with the row of men in the picture.
static func clear_side(c,p:Vector2,dir:Vector2)->float:
	var tall=[]
	for t in c.w.props:
		if !t.small and !t.get("cleared",false) and !t.has("staged") and World.gap(c,p,t.p)<30.:tall.append([c.w.up(t.p)*(c.w.R+maxf(.0,c.w.altitude(t.p))+1.15),1.15,t.p])
	for t in c.g.climate.towers:
		for h in [.8,2.,3.,4.]:tall.append([c.w.up(t.p)*(c.w.R+maxf(.0,c.w.altitude(t.p))+h),.9])
	var base:float=c.w.R+maxf(.0,c.w.altitude(p))+.3
	var best=INF
	var out=.0
	var trees={}
	for j in 13:
		var turn:float=c.behind(dir)+(j-6)*.1
		var cost=.4*absf(j-6)
		var hit={}
		for i in 21:
			var k=i/20.
			var up=6.*k*k*(1.6-.6*k)
			var q=World.go(c,p,-dir,up*.36)
			var at:Vector3=c.w.up(q)*(base+up)
			var f:Basis=c.w.frame(q)
			var y=turn+lerpf(-.5,.45,k)
			var lean=deg_to_rad(lerpf(15.,3.,k))
			var eye:Vector3=at+((f.x*sin(y)+f.z*cos(y))*cos(lean)+f.y*sin(lean))*12.
			var ray=(at-eye).normalized()
			for z in tall:
				var to:Vector3=z[0]-eye
				var l=to.length()
				# The red one circles half a step round the first.
				var near=1.-smoothstep(.9,1.3,ray.angle_to(to)*l/(z[1]+.35))
				# What stands behind the curve of the world is not in the picture.
				if near<=.0 or Geometry3D.get_closest_point_to_segment(Vector3.ZERO,eye,z[0]).length()<c.w.R-.2:continue
				cost+=near*(1. if z.size()>2 else 4.)
				if z.size()>2:hit[z[2]]=true
		if cost<best:
			best=cost
			out=turn
			trees=hit
	for q in trees:c.clear(q,.3)
	print("SCENE clear side ",snappedf(out-c.behind(dir),.01)," cost ",snappedf(best,.1)," without trees ",trees.keys())
	return out

static func answer(c,who,late:float):
	await c.wait(late)
	if !c.dead and is_instance_valid(who.node):who.add_pose("wave",.6)

# A small fire in its stones, on the driest level sand near the place asked for.
static func beacon(c,near:Vector2,sea:Vector2)->Vector2:
	var best=INF
	var out=near
	for ring in 9:
		for k in (1 if ring==0 else 16):
			var q=near+Vector2.from_angle(k*TAU/16.+ring*.4)*ring*.16
			var h:float=c.w.altitude(q)
			if h<.15 or !c.w.passable(q):continue
			var cost=ring*.10
			for j in 8:
				var e:float=c.w.altitude(q+Vector2.from_angle(j*TAU/8.)*.35)
				cost+=absf(e-h)*1.6+(.5 if e<.10 else .0)
			if cost<best:
				best=cost
				out=q
	print("SCENE beacon ",out," high ",snappedf(c.w.altitude(out),.01)," to the sea ",sea)
	var row=c.fire(out,.75,.52)
	if row:row.lit-=240
	return out

# The other gull keeps two wings' width to the side and well behind, with a beat of its own.
# Two in one flock flew inside each other as this lens sees them.
static func second(c,first,over:Vector2):
	if first==null or !("path" in first):return
	var lead:Callable=first.path
	# The side away from the lens: on the other one it would cross behind the first.
	var out:Vector2=-World.left(over)
	var path=func(t:float)->Vector3:
		var at:Vector3=lead.call(t-.75)
		var b:Basis=c.w.frame(c.w.coords(at))
		return at+(b.x*out.x+b.z*out.y)*(ASIDE+.12*sin(t*.7))+at.normalized()*(.34+.12*sin(t*.53+2.))
	var f=World.flock(c,World.hands(c),path,1,.92)
	f.marks={}
	# Its clock runs ahead, and its way as much behind.
	f.t0-=1.9
	f.path=func(t:float)->Vector3:return path.call(t-1.9)
	f.start()

static func drop(c,who,spear:Node3D,late:float,heard:bool):
	await c.wait(late)
	if c.dead or !is_instance_valid(spear):return
	spear.set_meta("held",false)
	if heard:c.sound("spear_drop",who.p,.9)
	c.pose(who,"easy",1.,.86)

# A red one goes up beside the first lantern of the next shot, round and round it.
static func twin(c,sea:Vector2):
	var h=World.hands(c)
	var red0=h.own(c.lamp(c.g.gates[0].p,.0,.32))
	red0.red=true
	red0.power=1.
	red0.first=true
	var t0=c.t
	h.tick(func(_dt):
		for row in c.lamps:
			if is_same(row,red0) or !row.get("first",false) or row.has("who"):continue
			var b:Basis=c.w.frame(c.w.coords(row.at))
			# On the side of the water first: on the other side stand those who sent them.
			var turn=(c.t-t0)*.55+sea.angle()-.5
			red0.at=row.at+(b.x*cos(turn)+b.z*sin(turn))*(.55+.05*(c.t-t0))-b.y*(.12+.1*sin((c.t-t0)*.8)))

# Half a thrown line of light, as arc() of cinema.gd draws it, but from a height of its own:
# h0 over the sphere where it leaves, top where the two meet.
static func tail(c,from:Vector2,h0:float,to:Vector2,h1:float,top:float,color:Color,secs:float):
	if !c.running():return
	c.effect("mg_light_tail",from,.5,1.)
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	var d:Vector2=to-from
	d.x=wrapf(d.x,-c.w.span*.5,c.w.span*.5)
	var pts=[]
	for i in 73:
		var k=i/144.
		pts.append(c.w.up(from+d*k)*(c.w.R+lerpf(h0,h1,k)+(top-(h0+h1)*.5)*4.*k*(1.-k)))
	for i in 73:
		var tangent=(pts[mini(i+1,72)]-pts[maxi(i-1,0)]).normalized()
		for x in [-1.,1.]:
			st.set_normal(tangent)
			st.set_uv(Vector2(i/72.,x))
			st.add_vertex(pts[i])
	var m=ShaderMaterial.new()
	m.shader=preload("res://cinema_arc.gdshader")
	m.set_shader_parameter("tint",color)
	var o=S.part(c.stage,st.commit(),m,Vector3.ZERO)
	o.extra_cull_margin=60.
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var t0=c.t
	while c.running() and is_instance_valid(o) and c.t<t0+secs:
		m.set_shader_parameter("grown",c.eased("inout",(c.t-t0)/secs))
		await c.beat
	if is_instance_valid(o):m.set_shader_parameter("grown",1.05)

# Where the two lights touch: one soft star, then it only breathes.
static func meet(c,a:Vector2,b:Vector2,h:float):
	if !c.running():return
	var d:Vector2=b-a
	d.x=wrapf(d.x,-c.w.span*.5,c.w.span*.5)
	var fade=GradientTexture2D.new()
	fade.gradient=Gradient.new()
	fade.gradient.offsets=PackedFloat32Array([.0,.12,.4,1.])
	fade.gradient.colors=PackedColorArray([Color(1.,.96,.88),Color(.8,.66,.62),Color(.16,.13,.19),Color.BLACK])
	fade.fill=GradientTexture2D.FILL_RADIAL
	fade.fill_from=Vector2(.5,.5)
	fade.fill_to=Vector2(1.,.5)
	var m=StandardMaterial3D.new()
	m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale=true
	m.disable_fog=true
	m.albedo_texture=fade
	var q=QuadMesh.new()
	q.size=Vector2.ONE
	var o=S.part(c.stage,q,m,c.w.up(a+d*.5)*(c.w.R+h))
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var t0=c.t
	while c.running() and is_instance_valid(o) and c.t<t0+3.4:
		var k=(c.t-t0)
		o.scale=Vector3.ONE*(.05+3.4*smoothstep(.0,.35,k)-1.9*smoothstep(.35,1.7,k)+.05*sin(k*5.))
		await c.beat
	if is_instance_valid(o):o.queue_free()
