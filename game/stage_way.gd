extends RefCounted
# What keeps the picture of a story scene quiet, in every scene alike:
#  * nothing that flies or sails by itself drifts through it,
#  * whatever the lens would run into is taken away on the cut, for the whole
#    shot. Nothing fades in or out while one is looking,
#  * a fire has no dome of light by day, and no halo when its flame is hidden,
#  * no thick needles of rain right before the glass,
#  * the clouds stand still while the lens runs.
# cinema.gd calls all of it. A scene has nothing to do.
const TAKE=.2       # sight.gd: from this much on something is in the way
static var tests=OS.get_cmdline_user_args().has("--test-run")

# --- the set -----------------------------------------------------------------
static func open(c):
	var g=c.g
	for u in g.units:
		if u.ship and is_instance_valid(u.node):
			hide(c,u.node)
			if is_instance_valid(u.halo):hide(c,u.halo)
	if g.climate.foam:g.climate.foam.clear()
	g.climate.materials.air0.set_shader_parameter("glass",1.)
	markers(g,false)

# The balloon, the boats of the islet, the birds and every craft of the fleet,
# wherever they are. close() of cinema.gd brings them back. The lights over the
# villages rest by themselves (sky_lanterns.gd).
static func ground(c):
	var g=c.g
	hide(c,g.climate.balloon)
	for b in g.climate.boats:hide(c,b.node)
	if g.flightlife:hide(c,g.flightlife.scene)
	if g.fleet and g.fleet.art:
		for v in g.fleet.art.frames.values():
			hide(c,v.node)
			hide(c,v.get("ramp"))
	if g.omens and g.omens.view:
		for f in g.omens.fields:
			if f.kind=="osprey" and g.omens.view.art.has(f.id):hide(c,g.omens.view.art[f.id].root)
	halos(c)

# The braziers and roof fires of the village: a halo is drawn over everything,
# so it would stand alone on a hill that hides its fire.
static func halos(c):
	var eye:Vector3=c.g.cam.position
	for a in c.g.climate.lamps:
		if !a.glint.visible:continue
		var at:Vector3=a.glint.global_position
		if c.t<a.get("way_next",.0) and eye.distance_squared_to(a.way_eye)<.6:
			a.way_k=move_toward(a.way_k,a.way_goal,.06)
		else:
			var cut=!a.has("way_eye") or c.t>a.way_next+.5 or eye.distance_squared_to(a.way_eye)>.6
			a.way_goal=1. if at.distance_squared_to(eye)<900. and flame_seen(c,eye,at,a.p) else .0
			if cut:a.way_k=a.way_goal
			a.way_eye=eye
			a.way_next=c.t+.2+.1*fposmod(a.n,1.)
		if a.way_k<=.01:a.glint.visible=false
		else:a.glint.scale*=.55*a.way_k

static func hide(c,o):
	if o==null or !is_instance_valid(o) or !o.visible:return
	c.hidden_units.append([o,true])
	o.visible=false

# The coloured outline of people behind a hill is for commanders.
static func markers(g,on:bool):
	for m in g.mats.values():
		if m is ShaderMaterial and m.next_pass is ShaderMaterial and m.next_pass.shader==preload("res://hidden.gdshader"):m.next_pass.set_shader_parameter("tactical",on)

static func close(c):
	var g=c.g
	markers(g,!g.photo)
	if !is_instance_valid(g.climate) or !is_instance_valid(c.w):return
	g.climate.materials.air0.set_shader_parameter("glass",.0)
	if g.sky:g.sky.environment.sky.sky_material.set_shader_parameter("anchor",Vector3.ZERO)
	var s=g.sight
	if s==null or s.w!=c.w:return
	for i in s.masks:s.masks[i].goal=.0
	for i in s.solid:s.solid[i].goal=.0
	settle(s,.0,true)

# --- the way of the lens -------------------------------------------------------
# a and b: where the shot begins and ends, resolved. fresh: it begins with a cut.
static func plan(c,a:Dictionary,b:Dictionary,fresh:bool):
	if c.g.sight==null:return
	var kept:float=c.pull
	var low:float=maxf(.0,minf(kept,c.pull_for(b))-.6)
	c.pull=.0
	# What stands farther back is found on the way, see watch().
	var most:float=minf(7.,maxf(kept if !fresh else .0,maxf(c.pull_for(a),c.pull_for(b))))+1.
	var n=clampi(ceili(c.eye_of(a).distance_to(c.eye_of(b))/.8),1,12)
	var eyes=[]
	for i in n+1:
		var shot=c.blend(a,b,float(i)/n)
		var more=low
		while more<most+.4:
			c.pull=more
			add(eyes,c,shot,c.eye_of(shot),shot.d+more)
			more+=.8
	c.pull=kept
	take(c,eyes,fresh)

static func add(eyes:Array,c,shot:Dictionary,eye:Vector3,d:float):
	var least:float=c.w.R+maxf(.0,c.w.altitude(c.w.coords(eye)))+.24
	if eye.length()<least:eye=eye.normalized()*least
	for q in eyes:
		if q[0].origin.distance_squared_to(eye)<.36:return
	var up:Vector3=c.w.up(shot.p)
	var target:Vector3=up*(c.w.R+shot.base+shot.h)
	eyes.append([Transform3D(Basis.looking_at(target-eye,up),eye),shot.p,d])

# Ask sight.gd what stands in the way of each of these eyes, and hold the answer.
static func take(c,eyes:Array,fresh:bool):
	var g=c.g
	var s=g.sight
	var kept=[g.cam.transform,s.last,s.previous_distance]
	var plants={}
	var houses={}
	if !fresh:
		for i in s.masks:plants[i]=s.masks[i].goal
		for i in s.solid:houses[i]=s.solid[i].goal
	s.scenic=true
	for q in eyes:
		var here:Vector2=c.w.coords(q[0].origin)
		g.cam.transform=q[0]
		# It only knows the houses round the place that is looked at.
		s.last=q[1] if here.distance_to(q[1])<9. else here+(q[1]-here).limit_length(6.)
		s.previous_distance=minf(23.,q[2])
		s.verify=.0
		s.scan(minf(23.,q[2]),true)
		for i in s.masks:plants[i]=maxf(plants.get(i,.0),s.masks[i].goal)
		for i in s.solid:houses[i]=maxf(houses.get(i,.0),s.solid[i].goal)
	g.cam.transform=kept[0]
	s.last=kept[1]
	s.previous_distance=kept[2]
	var said=[]
	for i in s.masks:
		var item=s.masks[i]
		item.goal=plants.get(i,.0)
		if item.goal>TAKE and item.flow<1. and !fresh:
			var o=s.w.props[i]
			at_once(c,item,o.mm.get_instance_transform(o.id),s.bounds[o.kind])
		if tests and item.goal>TAKE and item.flow<=.0:said.append([s.w.props[i].kind.resource_path.get_file(),s.w.props[i].p.snappedf(.1)])
	for i in s.solid:
		var item=s.solid[i]
		item.goal=houses.get(i,.0)
		if !is_instance_valid(item.node):continue
		if item.goal>TAKE and item.flow<1. and !fresh:
			var m=item.parts[0].mesh if !item.parts.is_empty() and is_instance_valid(item.parts[0].mesh) else null
			at_once(c,item,m.global_transform if m else item.node.global_transform,m.get_aabb() if m else AABB(Vector3.ONE*-.5,Vector3.ONE))
		if tests and item.goal>TAKE and item.flow<=.0:said.append([item.node.name,c.w.coords(item.node.global_position).snappedf(.1)])
	# Not yet for a lens on its way: watch() of the same frame does it. Without time
	# passing sight.gd would let go of everything it has just found.
	if fresh:settle(s,.0,true)
	if tests and !said.is_empty():print("WAY ",c.id," ",snappedf(c.t,.01)," takes ",said)

# In the middle of a shot: what is out of the picture goes unseen. What is in the
# picture would have to go before everybody's eyes, so the shot itself is wrong.
static func at_once(c,item:Dictionary,xf:Transform3D,box:AABB):
	var r=box.size.length()*.5*xf.basis.x.length()
	var v:Vector3=c.g.cam.transform.affine_inverse()*(xf*box.get_center())
	var tall=tan(deg_to_rad(c.g.cam.fov)*.5)
	var seen=-v.z>-r and absf(v.x)<maxf(.0,-v.z)*tall*1.78+r and absf(v.y)<maxf(.0,-v.z)*tall+r
	if seen:
		if tests and item.flow<=.0:print("WAY ",c.id," ",snappedf(c.t,.01)," FADES IN THE PICTURE ",c.w.coords(xf.origin).snappedf(.1)," at ",v.snappedf(.1))
		return
	item.flow=1.
	item.hold=.151

static func settle(s,dt:float,now:bool):
	for i in s.masks.keys():s.fade_prop(i,s.masks[i],dt,now)
	for i in s.solid.keys():s.fade_solid(i,s.solid[i],dt,now)

# Every frame. People can draw the lens farther than the plan knew, and a lens
# that walks with somebody has no plan: look a little ahead of it now and then.
static func watch(c,dt:float,d:float):
	var s=c.g.sight
	if s==null:return
	if c.t>=c.way_next:
		c.way_next=c.t+.25
		var xf:Transform3D=c.g.cam.transform
		var eyes=[]
		for k in [.0,.9,1.8]:eyes.append([Transform3D(xf.basis,xf.origin+xf.basis.z*k),c.view.p,d+k])
		take(c,eyes,false)
	settle(s,dt,false)

# --- the sky -------------------------------------------------------------------
# Clouds hang low over a small world: a lens that runs back twelve metres would
# drive under a whole bank of them in half a second. For one shot they stay
# where they were on its first picture; the horizon goes with the lens.
static func sky(c,cut:bool):
	if !cut and c.sky_at!=Vector3.ZERO:return
	c.sky_at=c.g.cam.position.normalized()
	c.g.sky.environment.sky.sky_material.set_shader_parameter("anchor",c.sky_at)

# --- fire ----------------------------------------------------------------------
static func dark(c)->float:
	# Snow is a bright ground: it takes a deeper night before a fire may colour it.
	return smoothstep(lerpf(.2,.45,c.mood[2]),.95,maxf(c.mood[0],.5*c.mood[4]))

static func burn(c,f:Dictionary,dt:float):
	var night=dark(c)
	f.view.light.light_energy*=lerpf(.35,1.,night)
	var eye:Vector3=c.g.cam.position
	# Half a flame, half a halo. And a breath of it only: from low down against a
	# night sky anything stronger is a glowing ball with an edge, not light.
	var goal=.0
	for h in [.14,.36]:
		if flame_seen(c,eye,c.w.spot(f.p,h),f.p):goal+=.5
	if !f.has("eye") or eye.distance_squared_to(f.eye)>.6:f.shown=goal
	f.shown=move_toward(f.shown,goal,dt*4.)
	f.eye=eye
	var dye=Color("ff8735").srgb_to_linear()
	f.view.halo.set_instance_shader_parameter("glaze",Vector4(dye.r,dye.g,dye.b,.13*lerpf(.3,1.,night)*f.shown))

# Does the eye meet the middle of the flame, over the land and past the houses?
static func flame_seen(c,eye:Vector3,at:Vector3,p:Vector2)->bool:
	var w=c.w
	for i in range(1,26):
		var q=at.lerp(eye,i/26.)
		var here:Vector2=w.coords(q)
		var high=q.length()-w.R-w.altitude(here)
		if high<.0:return false
		if high>1.5 or i<2:continue
		for o in w.occupied:
			if o[1]>.5 and o[0].distance_squared_to(here)<o[1]*o[1]*.7 and o[0].distance_to(p)>o[1]:return false
	return true

# The warm light a scene lays round a fire is part of that fire.
static func share(c,row:Dictionary)->float:
	if !(row.target is Vector2):return 1.
	for f in c.fires:
		if f.p.distance_squared_to(row.target)<.8:return lerpf(.35,1.,dark(c))
	return 1.
