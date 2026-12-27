extends RefCounted

# Wave centres and matching keel samples use the same coordinates on the
# globe, at every latitude. All destructive contacts are simulation events.
# Render frequency and how much of the sea is visible only affect drawing.
# Seconds the sea has stood still. Slack Water adds to it.
var lag=.0
var g
var w
var swells=[]
var wrecks=[]
var casualties={}
var launched=0
var wreck_id=1
var by_id={}
var balloons=preload("res://balloon_wreck.gd").new()
var o=PackedVector4Array()
var a=PackedVector4Array()
var d=PackedVector4Array()
var prior=-1
const K3=Vector3(1.184,-1.562,.637)
const K1=Vector3(.682,.419,.298)
const K2=Vector3(-.734,.857,.613)
const NS=3

func _init(game):
	g=game
	w=g.world
	o.resize(NS)
	a.resize(NS)
	d.resize(NS)
func pos_scenery(index,t):
	var b=g.climate.boats[index]
	return w.ISLET+Vector2.from_angle(b.phase+t*.037)*10.75
func scenery_hit(z):
	for j in g.climate.boats.size():
		var key="route_"+str(j)
		if casualties.has(j) or z.hits.has(key):continue
		var p=pos_scenery(j,g.elapsed)
		var strength=g.rites.breaker.contact(z,p,.21)
		if strength<.001:continue
		var b=g.climate.boats[j]
		z.hits[key]=true
		if strength<.76:continue
		casualties[j]=true
		b.lost=true
		var angle=-b.phase-g.elapsed*.037-PI*.5
		b.lens.detach()
		sink(p,angle,1.27,false,int(b.red),b.node,j,b.lens.shown)
		g.mixbus.spot("sink",p,.67,.47,11060+j)
func screen_wake(z):
	var b=w.frame(z.p)
	var axis=(b.x*z.dir.x+b.z*z.dir.y).normalized()
	var thrust=smoothstep(.0,.71,z.age)*(1.-smoothstep(z.life-1.355,z.life,z.age))
	var data={"origin":b.y*w.R,"axis":axis,"span":axis.cross(b.y),"radius":z.r,"strength":thrust,"dist":z.travelled,"token":z.token}
	swells.append(data)
	return data
func sample_waves():
	swells.clear()
	for z in g.rites.zones:
		if z.id=="tsunami" and swells.size()<NS:screen_wake(z)
func upload(mat,t):
	for i in swells.size():
		var s=swells[i]
		o[i]=Vector4(s.origin.x,s.origin.y,s.origin.z,s.radius)
		a[i]=Vector4(s.axis.x,s.axis.y,s.axis.z,s.strength)
		d[i]=Vector4(s.span.x,s.span.y,s.span.z,s.dist)
	mat.set_shader_parameter("tide_time",t-lag)
	mat.set_shader_parameter("tide_num",swells.size())
	if !swells.is_empty():
		mat.set_shader_parameter("tide_origin",o)
		mat.set_shader_parameter("tide_aim",a)
		mat.set_shader_parameter("tide_data",d)
func surface(v:Vector3,h:float,t:float):
	if h>-.002:return .0
	t-=lag
	var a=v.dot(K1)-t*1.52
	var lift=.068*sin(a)+.038*sin(v.dot(K2)-t*2.08)+.018*sin(v.dot(K3)-t*2.694)+.008*sin(2.*a)
	for s in swells:
		var r=v-s.origin
		if r.length_squared()>428.:continue
		var x=r.dot(s.axis)
		var y=r.dot(s.span)
		var lobe=x+.031*y*y
		if absf(y)>s.radius+3.5 or lobe>6. or lobe< -17.:continue
		var side=1.-smoothstep(s.radius*.64,s.radius+3.5,absf(y))
		var tail=smoothstep(-17.,-6.,lobe)*(1.-smoothstep(-2.,.87,lobe))*smoothstep(-4.2,-.55,lobe+s.dist)
		var curl=.37*exp(-.30*lobe*lobe)-.18*exp(-.411*(lobe+2.86)*(lobe+2.86))
		lift+=s.strength*side*(curl+.128*sin(1.48*lobe+.19*s.dist)*tail)
	return lift*smoothstep(.002,.49,-h)
func level(p,t):
	return surface(w.up(p)*w.R,w.altitude(p),t)

func hull(p,basis,scale0,t):
	var up=w.up(p)
	var xyz=up*w.R
	var bed=w.altitude(p)
	var height=surface(xyz,bed,t)
	var live=false
	for s in swells:
		if xyz.distance_squared_to(s.origin)<529.:
			live=true
			break
	var pitch=.0
	var roll=.0
	if !live:
		# Gentle swells at rest. The two derivatives are exact and use
		# the same clock as the surface illumination and silhouettes.
		t-=lag
		var a=xyz.dot(K1)-t*1.52
		var slope=K1*(.068*cos(a)+.016*cos(2.*a))+K2*(.038*cos(xyz.dot(K2)-t*2.08))+K3*(.018*cos(xyz.dot(K3)-t*2.694))
		slope*=smoothstep(.002,.49,-bed)
		pitch=basis.x.dot(slope)*.87
		roll=-basis.z.dot(slope)*.93
	else:
		# Sample the gunwales and fore/aft. Raising the hull clear of the
		# chord when straddling a trough stops crests cutting the deck.
		var x=.696*scale0
		var z=.169*scale0
		var fore=level(w.coords(xyz+basis.x*x),t)
		var aft=level(w.coords(xyz-basis.x*x),t)
		var port=level(w.coords(xyz-basis.z*z),t)
		var board=level(w.coords(xyz+basis.z*z),t)
		pitch=clampf(atan((fore-aft)/(x*2.)),-.31,.31)
		roll=clampf(atan((port-board)/(z*2.)),-.37,.37)
		height=maxf(height,maxf((fore+aft)*.5-.018,(port+board)*.5-.009))
		for d0 in [-.47,.47]:
			var r0=level(w.coords(xyz+basis.x*x*d0),t)
			height=maxf(height,r0-pitch*x*d0-.016)
	var adjusted=basis.rotated(basis.z,pitch)
	adjusted=adjusted.rotated(adjusted.x,roll)
	return Transform3D(adjusted,up*(w.R+maxf(.0,bed)+height))

func sink(p,angle,scale0,air,side,node,index=-1,lens_fade=.0,reef=.0,flag=.0,rudder=.0):
	var record={"id":wreck_id,"p":p,"angle":angle,"scale":scale0,"air":air,"team":side,"island":index,"age":.0,"impact":false,"pose":node.transform,"fade":clampf(lens_fade,.0,1.),"depth":node.get_meta("wreck_depth",false),"reef":reef,"flag":flag,"rudder":rudder}
	wreck_id+=1
	launched+=1
	wrecks.append(record)
	by_id[record.id]=node
	if air:
		pose(record)
		_air_sound(record,"pop")
	else:g.bodies.fragments.spray(p,1.1,lens_fade)

func _air_sound(b,event):
	if g.mixbus.has_method("balloon_break"):
		g.mixbus.balloon_break(b.p,event,b.id)
	elif event=="pop":
		g.mixbus.spot("shatter",b.p,.81,.4,b.id)
	elif event!="tear":
		g.mixbus.spot("impact",b.p,.58,.35,31300+b.id)

func pose(b):
	var node=by_id.get(b.id)
	if !is_instance_valid(node):return
	if b.air and balloons.pose(g,b,node):return
	# Keep support for older packs with other source mesh layouts.
	var turn=b.pose.basis
	var start=b.pose.origin
	var t=b.age
	var end=w.spot(b.p,.0)
	var up=w.up(b.p)
	if b.air:
		var phase=clampf(t/.89,.0,1.)
		turn=turn.rotated(turn.z.normalized(),-.68*phase)
		node.transform=Transform3D(turn,start.lerp(end,phase*phase)-up*3.1*smoothstep(.85,2.1,t))
	else:
		turn=turn.rotated(turn.x.normalized(),1.42*smoothstep(.0,1.27,t))
		turn=turn.rotated(turn.z.normalized(),.49*smoothstep(.038,1.8,t))
		var drop=.98*smoothstep(.0,1.28,t)+2.1*smoothstep(.72,2.37,t)
		node.transform=Transform3D(turn,start-up*drop)
	var fade=smoothstep(.1 if !b.air else .87,1.66 if !b.air else 1.77,t)
	fade=lerpf(b.get("fade",.0),1.,fade)
	var depth=b.get("depth",false)
	# Fully veiled vessels must not reveal a shadow or a reflection as
	# the camera settles. Keep an intermediate depth veil for sharp hulls.
	var parts=node.find_children("*","GeometryInstance3D",true,false)
	if node is GeometryInstance3D:parts.append(node)
	for m in parts:
		if depth and g.sight:g.sight.cut(m,fade)
		elif g.sight:g.sight.shade_only(m,fade)
		else:m.transparency=fade
	if fade>=.99999:node.hide()
func step(dt):
	sample_waves()
	if wrecks.is_empty():return
	for i in range(wrecks.size()-1,-1,-1):
		var b=wrecks[i]
		var was=b.age
		b.age+=dt
		if b.air and was<balloons.RIP and b.age>=balloons.RIP:_air_sound(b,"tear")
		if !b.air and b.age>=.31 and !b.impact:
			b.impact=true
			g.bodies.destroy(b.p,"boat",b.scale,b.angle,Vector2.from_angle(-b.angle)*.83,b.team,"wreck",b.get("fade",.0))
		if b.air and !b.impact and b.age>=balloons.contact(g,b):
			b.impact=true
			if !balloons.views.has(b.id):
				g.bodies.destroy(b.p,"airship",b.scale,b.angle,Vector2.ZERO,b.team,"wreck",b.get("fade",.0))
			var dry=w.altitude(b.p)>.13
			_air_sound(b,"land" if dry else "water")
			if dry:
				g.fx.burst(b.p,g.FIRE,1.13,18,.59)
				g.climate.blaze(b.p,.04,.62,3.8)
			else:g.bodies.fragments.spray(b.p,1.47,b.get("fade",.0))
		if b.age>(balloons.LIFE if b.air else 2.43):
			if b.air:balloons.release(b.id)
			var node=by_id.get(b.id)
			if is_instance_valid(node):
				if b.island>=0:node.hide()
				else:node.queue_free()
			by_id.erase(b.id)
			wrecks.remove_at(i)
func render(t):
	upload(w.sea_mat,t)
	w.mirrors.below.tick(self,t)
	for b in wrecks:pose(b)
func pack():
	return {"lost":casualties.duplicate(),"wrecks":wrecks.duplicate(true),"next":wreck_id,"launches":launched}
func restore(data):
	balloons.views.clear()
	casualties=data.get("lost",{}).duplicate()
	wrecks=data.get("wrecks",[]).duplicate(true)
	wreck_id=data.get("next",1)
	launched=data.get("launches",0)
	for id in casualties:
		var v=g.climate.boats[id]
		v.lost=true
		v.node.hide()
	for b in wrecks:
		if b.island>=0:
			g.climate.boats[b.island].lens.detach()
			by_id[b.id]=g.climate.boats[b.island].node
			by_id[b.id].show()
		else:
			by_id[b.id]=g.fleet.art.restore_wreck(b)
	sample_waves()
	render(g.elapsed)
