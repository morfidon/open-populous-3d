extends RefCounted
# A picture somebody draws on the ground with a stick: glowing coals raked into
# a groove in ash and earth, or a plain furrow in bare soil. The ground under it
# (stage_furrow.gdshader), the coals (stage_ember.gdshader), the light they
# throw and the hand that draws them belong together.
#   var art=D.lay(c,p,yaw,strokes,{"half":Vector2(1.7,1.1)})
#   D.sweep(c,art,who,14.)       somebody clears the snow away first
#   await D.fetch(c,art,who,fire,h)  who takes a burning stick out of a fire (or not)
#   D.take(c,art,who)            who holds the stick
#   await D.trace(c,art,0,3,4.)  strokes 0,1,2 in four seconds
#   D.leave(c,art)
# A stroke is {"pts":[Vector2..], "w":width factor} and, for the body behind the
# stick: "off" where it stands from the tip, "near" how close to the line it may
# come, "east" how far to the right, or "stand" one fixed place for the whole
# stroke. Metres round p, x to the right, y towards the lens. Soft bends are
# rounded, corners stay corners.
const S=preload("res://stagecraft.gd")
const Touch=preload("res://stage_touch.gd")
const STEP=.011
const RIM=.42
const BLANKET=.033
const BARE=Vector4(-99.,-99.,.0,1.)
static var lumps=[]

static func lay(c,p:Vector2,yaw:float,strokes:Array,extra:Dictionary={})->Dictionary:
	var hot:bool=extra.get("hot",true)
	var width:float=extra.get("width",.058)
	var half:Vector2=extra.get("half",Vector2(1.7,1.1))
	# East and west grow shorter away from the equator of the map.
	var narrow=maxf(.44,cos(p.y/c.w.R))
	var art={"p":p,"yaw":yaw,"half":half,"width":width,"hot":hot,"drawn":-.01,"gain":1.,"tip":Vector2.ZERO,"up":.12,"who":null,"narrow":narrow,"sweep":BARE,
		"ax":Vector2(cos(yaw)/narrow,-sin(yaw)),"az":Vector2(sin(yaw)/narrow,cos(yaw))}
	art.pts=PackedVector2Array()
	art.wide=PackedFloat32Array()
	art.rows=[]
	for stroke in strokes:
		var line=smooth(stroke.pts)
		var first=art.pts.size()
		art.pts.append_array(line)
		for i in line.size():art.wide.append(stroke.get("w",1.))
		art.rows.append({"a":first,"b":art.pts.size()-1,"near":stroke.get("near",-INF),"east":stroke.get("east",INF),"off":stroke.get("off"),"stand":stroke.get("stand")})
	art.tip=art.pts[0]
	art.seed=extra.get("seed",3.)
	art.dark={}
	art.node=S.node(c,Transform3D.IDENTITY)
	art.mats=[ground(c,art,extra.get("seed",3.))]
	if hot:
		art.mats.append(coals(c,art))
		lights(c,art)
		art.node.set_meta("level",level.bind(c,art))
		art.node.add_to_group("swept_ground")
		if c.g.climate.get("lay"):c.g.climate.lay.shown=0
	S.drive(c,art.node,func():tend(c,art))
	tend(c,art)
	return art

static func at(art:Dictionary,l:Vector2)->Vector2:
	return art.p+art.ax*l.x+art.az*l.y

static func place_of(art:Dictionary,q:Vector2)->Vector2:
	var v=Vector2((q.x-art.p.x)*art.narrow,q.y-art.p.y)
	return Vector2(v.x*cos(art.yaw)-v.y*sin(art.yaw),v.x*sin(art.yaw)+v.y*cos(art.yaw))

static func smooth(line:Array)->PackedVector2Array:
	var out=PackedVector2Array()
	var n=line.size()
	for i in n-1:
		var a:Vector2=line[i]
		var b:Vector2=line[i+1]
		var long=a.distance_to(b)
		var ta=b-a
		var tb=b-a
		if i>0 and absf((a-line[i-1]).angle_to(b-a))<.95:ta=(b-line[i-1]).normalized()*long
		if i<n-2 and absf((b-a).angle_to(line[i+2]-b))<.95:tb=(line[i+2]-a).normalized()*long
		var m=maxi(1,ceili(long/STEP))
		for k in m+(1 if i==n-2 else 0):
			out.append(a.cubic_interpolate(b,b-ta*2.,a+tb*2.,float(k)/m))
	return out

# Even snow under the sheet, on the map of snow_lay.gd: no drift, no way, no thaw.
static func level(map:PackedByteArray,c,art:Dictionary):
	const Lay=preload("res://snow_lay.gd")
	var o:Vector2=Lay._cell(art.p)
	var n=ceili((art.half.x+1.)*4./art.narrow)
	for y in range(maxi(1,int(o.y)-n),mini(Lay.HEIGHT-1,int(o.y)+n+1)):
		for x in range(maxi(1,int(o.x)-n),mini(Lay.WIDTH-1,int(o.x)+n+1)):
			var u:Vector2=(place_of(art,Vector2(x-512,y-256)*.25)/(art.half+Vector2.ONE*.30)).abs()
			var k=1.-smoothstep(1.,1.28,pow(pow(u.x,2.6)+pow(u.y,2.6),1./2.6))
			if k<=.0:continue
			var i=(y*Lay.WIDTH+x)*4
			map[i]=roundi(map[i]*(1.-k))
			map[i+1]=roundi(map[i+1]*(1.-k))
			map[i+2]=roundi(lerpf(map[i+2],128.,k))

# How far the snow lies above the land here, as in globe.gdshader.
static func snow_share(c,q:Vector2)->float:
	var du=c.w.altitude(q+Vector2(.5,.0))-c.w.altitude(q-Vector2(.5,.0))
	var dv=c.w.altitude(q+Vector2(.0,.5))-c.w.altitude(q-Vector2(.0,.5))
	return smoothstep(.04,.55,c.w.altitude(q))*(1.-smoothstep(.2,.82,Vector2(du,dv).length()))

# Distance to the line, place along it and width, so the furrow is sharp at any
# distance of the lens.
static func chart(art:Dictionary)->Array:
	var box=Rect2(art.pts[0],Vector2.ZERO)
	for q in art.pts:box=box.expand(q)
	var reach=.17
	box=box.grow(reach+.02)
	if DisplayServer.get_name()=="headless":return [null,box]
	const FINE=128.
	var size=Vector2i((box.size*FINE).ceil())
	box.size=Vector2(size)/FINE
	var data=PackedFloat32Array()
	data.resize(size.x*size.y*3)
	for i in range(0,data.size(),3):data[i]=reach
	var count=float(art.pts.size())
	for row in art.rows:
		var i:int=row.a
		while i<row.b:
			var j=mini(i+4,row.b)
			var a:Vector2=art.pts[i]
			var d:Vector2=art.pts[j]-a
			var square=maxf(1e-9,d.length_squared())
			var low=((a.min(a+d)-Vector2.ONE*reach-box.position)*FINE).floor()
			var high=((a.max(a+d)+Vector2.ONE*reach-box.position)*FINE).ceil()
			for y in range(maxi(0,int(low.y)),mini(size.y,int(high.y)+1)):
				for x in range(maxi(0,int(low.x)),mini(size.x,int(high.x)+1)):
					var v=box.position+Vector2(x+.5,y+.5)/FINE-a
					var k=clampf(v.dot(d)/square,.0,1.)
					var far=(v-d*k).length()
					var cell=(y*size.x+x)*3
					if far<data[cell]-.0004:
						data[cell]=far
						data[cell+1]=(i+k*(j-i)+.5)/count
						data[cell+2]=art.wide[i]
			i=j
	return [ImageTexture.create_from_image(Image.create_from_data(size.x,size.y,false,Image.FORMAT_RGBF,data.to_byte_array())),box]

static func ground(c,art:Dictionary,seed0:float)->ShaderMaterial:
	var sheet=PlaneMesh.new()
	sheet.size=art.half*2.4+Vector2.ONE*RIM*2.
	sheet.subdivide_width=int(sheet.size.x/.022)
	sheet.subdivide_depth=int(sheet.size.y/.022)
	var o=MeshInstance3D.new()
	o.mesh=sheet
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.custom_aabb=AABB(-Vector3.ONE*(c.w.R+20.),Vector3.ONE*(c.w.R+20.)*2.)
	var lines=chart(art)
	var m=S.shade("res://stage_furrow.gdshader",{"centre":art.p,"ax":art.ax,"az":art.az,"half_size":art.half,"seed":seed0,"width":art.width,"hot":1. if art.hot else .0,
		"box":Vector4(lines[1].position.x,lines[1].position.y,lines[1].size.x,lines[1].size.y)})
	if lines[0]:m.set_shader_parameter("lines",lines[0])
	for key in ["field","currents","map_riverpath"]:
		var map=c.w.sea_mat.get_shader_parameter(key)
		if map:m.set_shader_parameter(key,map)
	o.material_override=m
	o.set_meta("probe","GROUND PICTURE")
	art.node.add_child(o)
	return m

# Broken bits of charcoal, about one unit across.
static func lump(kind:int)->ArrayMesh:
	while lumps.size()<=kind:
		var dice=RandomNumberGenerator.new()
		dice.seed=70+lumps.size()*13
		var ball=SphereMesh.new()
		ball.radius=1.
		ball.height=2.
		ball.radial_segments=9
		ball.rings=5
		var cuts=[]
		for i in 9:cuts.append([Vector3(dice.randfn(),dice.randfn(),dice.randfn()).normalized(),dice.randf_range(.58,.86)])
		var from=ball.get_mesh_arrays()
		var st=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		for i in from[Mesh.ARRAY_INDEX]:
			var v:Vector3=from[Mesh.ARRAY_VERTEX][i]
			for cut in cuts:v-=cut[0]*maxf(.0,v.dot(cut[0])-cut[1])
			st.add_vertex(v)
		st.generate_normals()
		lumps.append(st.commit())
	return lumps[kind]

static func coals(c,art:Dictionary)->ShaderMaterial:
	var m=S.shade("res://stage_ember.gdshader")
	var heaps=[[],[],[]]
	var last=[]
	var n=art.pts.size()
	var dice=RandomNumberGenerator.new()
	dice.seed=41
	for i in n:
		var w:float=art.width*art.wide[i]
		var ahead=art.pts[mini(i+1,n-1)]-art.pts[maxi(i-1,0)]
		var across=Vector2(-ahead.y,ahead.x).normalized()
		for k in 4:
			# Most lie in the groove, a few have rolled over its edge.
			var stray=k==3
			if stray and dice.randf()>.30:continue
			var l=art.pts[i]+across*(dice.randf_range(-.36,.36) if !stray else dice.randfn()*.85)*w+Vector2(dice.randf_range(-.5,.5),dice.randf_range(-.5,.5))*STEP
			var r=w*([.30,.21,.13,.07][k] if !stray else .06)*dice.randf_range(.75,1.3)
			var free=true
			for q in last:
				if q[0].distance_to(l)<(q[1]+r)*.80:
					free=false
					break
			if !free:continue
			last.append([l,r])
			if last.size()>46:last.pop_front()
			var q=at(art,l)
			var b=Basis.from_euler(Vector3(dice.randf()*TAU,dice.randf()*TAU,dice.randf()*TAU))
			b=(c.w.frame(q)*b).scaled_local(Vector3(1.25,.8,1.)*r)
			heaps[dice.randi()%3].append([Transform3D(b,c.w.spot(q,.006+r*.45)),Color((i+.5)/n,dice.randf(),dice.randf(),snow_share(c,q))])
	for k in 3:
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_custom_data=true
		mm.mesh=lump(k)
		mm.instance_count=heaps[k].size()
		for i in heaps[k].size():
			mm.set_instance_transform(i,heaps[k][i][0])
			mm.set_instance_custom_data(i,heaps[k][i][1])
		var o=MultiMeshInstance3D.new()
		o.multimesh=mm
		o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.custom_aabb=AABB(-Vector3.ONE*(c.w.R+20.),Vector3.ONE*(c.w.R+20.)*2.)
		o.material_override=m
		if OS.get_cmdline_user_args().has("--test-run"):
			o.set_meta("dots",heaps[k].map(func(x):return x[0]))
			o.set_meta("order",heaps[k].map(func(x):return x[1].r))
		art.node.add_child(o)
	return m

# Warm light over the finished part of the line, and a little smoke and sparks.
static func lights(c,art:Dictionary):
	art.lights=[]
	for i in 5:
		var k=(i+.5)/5.
		var o=OmniLight3D.new()
		o.light_color=Color("ff8a3c")
		o.omni_range=1.5
		o.omni_attenuation=1.25
		o.light_specular=.25
		o.light_energy=.0
		o.position=c.w.spot(at(art,art.pts[int(k*art.pts.size())]),.26)
		art.node.add_child(o)
		art.lights.append([o,k])
	art.air=[]
	for i in 3:
		var k=[.10,.36,.80][i]
		var q=at(art,art.pts[int(k*art.pts.size())])
		var smoke=S.smoke(c,q,.70,.060,.0)
		smoke.set_shader_parameter("ember",.35)
		# From the coals, not from a hand above them.
		c.stage.get_child(-1).transform=S.at(c,q,.0,.008+BLANKET*c.g.climate.state.z*snow_share(c,q))
		var spark=S.sparks(c,q,7,1.,.22)
		spark.set_shader_parameter("size",.42)
		spark.set_shader_parameter("gain",.0)
		art.air.append([smoke,spark,k,q])

static func tend(c,art:Dictionary):
	var sky=c.g.climate.state
	for m in art.mats:
		m.set_shader_parameter("drawn",art.drawn)
		m.set_shader_parameter("gain",art.gain)
		m.set_shader_parameter("climate",sky)
	people(c,art)
	if art.hot:
		for i in art.lights.size():
			var row=art.lights[i]
			var beat=.86+.09*sin(c.t*1.3+i*2.1)+.05*sin(c.t*3.1+i)
			row[0].light_energy=.42*art.gain*beat*smoothstep(row[1]-.10,row[1]+.08,art.drawn)
		for row in art.air:
			var on=smoothstep(row[2],row[2]+.06,art.drawn)
			# Seen from straight above a thread of smoke has no side to show.
			var up=c.w.up(row[3])
			var steep=absf(up.dot((c.g.cam.position-c.w.spot(row[3])).normalized()))
			row[0].set_shader_parameter("dens",.09*on*(1.-smoothstep(.62,.88,steep)))
			row[1].set_shader_parameter("gain",.8*on*art.gain)
	if art.who:hold(c,art)

# How bare the ground is at l: 0 in the snow, 1 on the swept earth.
static func bare(art:Dictionary,l:Vector2)->float:
	var u:Vector2=(l/art.half).abs()
	var a=atan2(l.y/art.half.y,l.x/art.half.x)
	var s:float=art.seed
	# The lobes of the edge as in stage_furrow.gdshader.
	var rho=.97+.060*sin(a*2.+s)+.075*sin(a*3.+s*2.3)+.055*sin(a*5.+s*4.1)+.045*absf(sin(a*6.5+s))
	var e=(rho-pow(pow(u.x,2.6)+pow(u.y,2.6),1./2.6))*minf(art.half.x,art.half.y)
	var row:Vector4=art.sweep
	e=minf(e,l.x-lerpf(row.x,row.y,smoothstep(-.22,.22,(row.z-l.y)*row.w)))
	return smoothstep(-.06,.05,e)

# People stand on the earth, not in it, and it knows where they touch it.
const TOUCH=[["mixamorig_LeftToeBase",.085,.03],["mixamorig_RightToeBase",.085,.03],["mixamorig_LeftFoot",.085,.09],["mixamorig_RightFoot",.085,.09],["mixamorig_LeftLeg",.12,.16],["mixamorig_RightLeg",.12,.16],["mixamorig_Hips",.22,.30]]
const MOST=40
static func people(c,art:Dictionary):
	var under=PackedVector4Array()
	var thrown=PackedVector4Array()
	var snow:float=c.g.climate.state.z if art.hot else .0
	for a in c.actors:
		if a.boat!=null or a.hidden or !is_instance_valid(a.node):continue
		var l=place_of(art,a.p)
		var near:bool=absf(l.x)<art.half.x+.9 and absf(l.y)<art.half.y+.9
		if !near and !art.hot:continue
		var floor0:float=.012+BLANKET*snow_share(c,a.p)*snow
		if art.hot:
			# On the swept earth, on trodden snow or in the melted ring of a fire.
			var open=bare(art,l) if near else .0
			var top=Touch.top(c,a.p)
			a.lift=lerpf(clampf(top-.020,-.016,.019),floor0-.014,open)
			# Knees give the ground a little more to carry than soles do.
			if a.layers.keys().any(func(id):return str(id).begins_with("knees")):a.lift-=.009
			Touch.under(c,art.dark,a,lerpf(top,floor0,open),1.-open)
			floor0=lerpf(top,floor0,open)
			if !near:continue
		if under.size()+TOUCH.size()>MOST or thrown.size()>=8:continue
		var to:Transform3D=a.rig.global_transform
		var ground0:float=c.w.R+maxf(.0,c.w.altitude(a.p))+floor0
		for row in TOUCH:
			var j=a.rig.find_bone(row[0])
			if j<0:continue
			var q:Vector3=to*a.rig.get_bone_global_pose(j).origin
			var high=(q.length()-ground0)/a.size-row[2]
			var k=1.-smoothstep(.02,.42,high)
			var at0=place_of(art,c.w.coords(q))
			if k>.01:under.append(Vector4(at0.x,at0.y,row[1]*a.size*3.3,k))
		# The fire behind them throws a long soft one towards us.
		var best=.0
		var from=Vector2.ZERO
		for fire in c.fires:
			var at0=place_of(art,fire.p)
			var k=fire.power/(1.+at0.distance_squared_to(l)*.12)
			if k>best:
				best=k
				from=at0
		if best>.05:
			var way=(l-from).normalized()*(a.head_point().length()-ground0)*1.25
			thrown.append(Vector4(l.x,l.y,way.x,way.y))
	var m:ShaderMaterial=art.mats[0]
	m.set_shader_parameter("under_n",under.size())
	m.set_shader_parameter("thrown_n",thrown.size())
	under.resize(MOST)
	thrown.resize(8)
	m.set_shader_parameter("under",under)
	m.set_shader_parameter("thrown",thrown)
	m.set_shader_parameter("sweep",art.sweep)

# --- the hand ----------------------------------------------------------------
# Two fists round a stick that passes the right hip. The body stands half turned
# to it, as people do who sweep or rake. It is worked out after everybody has
# moved, so the wood never runs away from the fingers.
class Hands extends Node:
	var c
	var who
	var stick:Node3D
	var long=.6
	var tip:Callable
	var was=Vector3.ZERO
	var glide=1.
	var w=.0
	var goal=1.
	var spots={}
	var axis=Vector3.UP
	var body
	var open
	func _init(c0,who0,stick0,long0,tip0):
		c=c0
		who=who0
		stick=stick0
		long=long0
		tip=tip0
		process_priority=1000
		for m in who.meshes:
			if m is MeshInstance3D and m.skin!=null:
				body=m
				open=m.mesh
				c.g.craft.fist_shape(m)
				break
	func _process(dt):
		if !is_instance_valid(who.node) or !is_instance_valid(stick):
			queue_free()
			return
		w=move_toward(w,goal,minf(dt,.1)/.35) if !c.fast else goal
		if w<=.0 and goal<=.0:
			if is_instance_valid(body):body.mesh=open
			queue_free()
			return
		glide=1. if c.fast else minf(1.,glide+minf(dt,.1)/.8)
		if goal>.0:lead()
		for k in spots:arm(k,spots[k],smoothstep(.0,1.,w))
	# The end of the wood goes somewhere else now, without a jump.
	func turn_to(next:Callable):
		was=was.lerp(tip.call(),smoothstep(.0,1.,glide))
		tip=next
		glide=.0
	func lead():
		var s:float=who.size
		var b:Basis=who.node.basis.orthonormalized()
		var at:Vector3=was.lerp(tip.call(),smoothstep(.0,1.,glide))
		var ahead=(at-who.node.position).slide(b.y).normalized()
		var right=ahead.cross(b.y)
		var hip:Vector3=who.node.position+b.y*.98*s+right*.27*s+ahead*.16*s
		axis=(hip-at).normalized()
		var x=axis.cross(b.y).normalized()
		stick.transform=Transform3D(Basis(x,axis,x.cross(axis)),at)
		var rear=minf(at.distance_to(hip),long-.02)
		spots={"r":at+axis*rear}
		var arm0=who.limbs["la"]
		var to:Transform3D=who.rig.global_transform
		var shoulder:Vector3=to*who.rig.get_bone_global_pose(arm0[0]).origin
		var elbow:Vector3=to*who.rig.get_bone_global_pose(arm0[1]).origin
		var wrist:Vector3=to*who.rig.get_bone_global_pose(who.limbs["lf"][1]).origin
		var far=(shoulder.distance_to(elbow)+elbow.distance_to(wrist))*1.12
		var gap=.46*s
		while gap>.2*s and (at+axis*(rear-gap)).distance_to(shoulder)>far:gap-=.03*s
		spots.l=at+axis*(rear-gap)
	# Shoulder, elbow, wrist, and the fist closed across the wood.
	func arm(k:String,spot:Vector3,s:float):
		var rig:Skeleton3D=who.rig
		var to:Transform3D=rig.global_transform.affine_inverse()
		var up0=who.limbs[k+"a"]
		var fore=who.limbs[k+"f"]
		var a:Vector3=rig.get_bone_global_pose(up0[0]).origin
		var e:Vector3=rig.get_bone_global_pose(fore[0]).origin
		var upper=a.distance_to(e)
		var lower=e.distance_to(rig.get_bone_global_pose(fore[1]).origin)
		var wood=(to.basis*axis).normalized()
		var p:Vector3=to*spot
		var side=1. if k=="l" else -1.
		var into:Vector3=-who.across*up0[2]*.8-who.up*.6
		var f=(p-a).normalized()
		var bent=f
		var n=f
		var far=upper
		var grip0=Basis.IDENTITY
		for i in 4:
			var y=f.slide(wood).normalized()
			var z=wood if y.cross(wood).dot(into)*side>.0 else -wood
			var x=y.cross(z)
			# A wrist does not bend square: the wood lies aslant in the palm.
			var along=f.dot(wood)
			y=(y+wood*along*.62).normalized()
			grip0=Basis(x,y,x.cross(y))
			var d=p-x*side*.047-y*.108-a
			far=clampf(d.length(),absf(upper-lower)+.02*upper,(upper+lower)*.998)
			n=d.normalized()
			var out=(who.across*up0[2]*.75-who.up*.7-who.front*.35).slide(n).normalized()
			var h=clampf((upper*upper+far*far-lower*lower)/(2.*upper*far),-1.,1.)
			bent=n*h+out*sqrt(1.-h*h)
			f=(n*far-bent*upper).normalized()
		who.aim(up0[0],up0[1],bent,s)
		who.aim(fore[0],fore[1],n*far-bent*upper,s)
		var turned=rig.get_bone_global_pose(fore[0]).basis.orthonormalized().transposed()*grip0
		rig.set_bone_pose_rotation(fore[1],rig.get_bone_pose_rotation(fore[1]).normalized().slerp(turned.get_rotation_quaternion(),s))

# A branch as it was picked up: one crooked piece that grows thicker to the hand.
static func branch(c,long:float,thick:float=1.)->Node3D:
	var o=S.node(c,Transform3D.IDENTITY)
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES=9
	const RINGS=22
	for i in RINGS+1:
		var k=float(i)/RINGS
		var r=lerpf(.0044,.0082,k)*thick*(1.+.10*sin(k*31.)+.16*exp(-pow((k-.43)/.016,2.)))
		if i==RINGS:r*=.72
		var off=Vector3(sin(k*5.3)*.0045,.0,sin(k*7.9+1.)*.0035)*thick*sin(k*PI)
		for j in SIDES+1:
			var a=j*TAU/SIDES
			st.set_uv(Vector2(float(j)/SIDES,k))
			st.add_vertex(off+Vector3(cos(a)*r,k*long,sin(a)*r))
	for i in RINGS:
		for j in SIDES:
			var a=i*(SIDES+1)+j
			for v in [a,a+1,a+SIDES+1,a+1,a+SIDES+2,a+SIDES+1]:st.add_index(v)
	var top=(RINGS)*(SIDES+1)
	for j in range(1,SIDES-1):
		for v in [top,top+j,top+j+1]:st.add_index(v)
	st.generate_normals()
	S.part(o,st.commit(),S.paint(Color(.30,.205,.125),1.),Vector3.ZERO)
	S.part(o,S.rod(.0036*thick,.0022*thick,.045*thick,6),o.get_child(0).material_override,Vector3(.017*thick,long*.43+.012,.0),Vector3(.0,.0,-.85))
	return o

# Somebody holds a stick into the fire until its end glows, and brings it along
# over the way. h = how high the embers lie over the land.
static func fetch(c,art:Dictionary,who,fire:Vector2,way:Array,long:float=.64,thick:float=.62):
	grab(c,art,who,long,thick,func():return ahead_of(c,who))
	heat(art,.0)
	c.pose(who,"bow",.5,.75)
	who.moving=true
	c.face(who,fire)
	c.look(who,fire)
	art.hands.turn_to(func():return c.w.spot(fire.lerp(who.p,.16),.075))
	await c.wait(.7)
	c.sound("branch_join",fire,.45)
	await S.ramp_value(c,1.1,func(k):heat(art,1.5*k))
	art.hands.turn_to(func():return ahead_of(c,who))
	c.pose(who,"hold",.5,.3)
	who.watch=.0
	await c.follow(who,way,true)

static func ahead_of(c,who)->Vector3:
	var b:Basis=who.node.basis.orthonormalized()
	return who.node.position+b.z*1.95*who.size+b.y*1.25*who.size

static func heat(art:Dictionary,k:float):
	if !is_instance_valid(art.stick) or !art.stick.has_meta("tip"):return
	var hot=art.stick.get_meta("tip")
	hot[0].light_energy=.32*k/1.5
	hot[1].set_shader_parameter("heat",k)

static func grab(c,art:Dictionary,who,long:float,thick:float,tip:Callable):
	var stick=branch(c,long,thick)
	art.stick=stick
	art.long=long
	art.hands=Hands.new(c,who,stick,long,tip)
	art.node.add_child(art.hands)
	if art.hot:
		var glow=S.shade("res://stage_coal.gdshader",{"heat":1.5})
		S.part(stick,S.rod(.0052*thick,.0058*thick,.046,9),glow,Vector3(.0,.020,.0))
		var lamp=OmniLight3D.new()
		lamp.light_color=Color("ff9a4a")
		lamp.omni_range=.95
		lamp.light_energy=.32
		lamp.position=Vector3(.0,.06,.0)
		stick.add_child(lamp)
		stick.set_meta("tip",[lamp,glow])

static func take(c,art:Dictionary,who,side:float=1.,off:Vector2=Vector2(-.12,.46),long:float=.64,thick:float=.62):
	var point=func():
		var q=at(art,art.tip)
		return c.w.spot(q,.004+BLANKET*c.g.climate.state.z*snow_share(c,q)+art.up)
	if art.has("stick"):
		art.hands.turn_to(point)
		long=art.long
	else:grab(c,art,who,long,thick,point)
	var tall:float=.98*who.size
	art.merge({"who":who,"side":side,"off":off,"near":-INF,"east":INF,"stand":null,"pace":.0,"seen":c.t,
		"reach":sqrt(maxf(.01,(long-.03)*(long-.03)-tall*tall)),"stoop":who.stoop},true)
	who.token+=1
	who.moving=true
	# The lower foot carries the weight in every step beside the line.
	who.stoop=maxf(who.stoop,.002)
	c.pose(who,"bow",.5,.55)
	c.look(who,c.w.spot(at(art,art.tip)))

# Nobody treads on the coals.
const KEEP=.085
static func clear_of(art:Dictionary,l:Vector2)->Vector2:
	if !art.hot:return l
	var best=KEEP
	var near0=l
	for i in range(0,int(clampf(art.drawn,.0,1.)*art.pts.size()),4):
		var d=l.distance_to(art.pts[i])
		if d<best:
			best=d
			near0=art.pts[i]
	return near0+(l-near0).normalized()*KEEP if best<KEEP and best>.001 else l

static func hold(c,art:Dictionary):
	var who=art.who
	if !is_instance_valid(who.node) or !is_instance_valid(art.stick):return
	# The body follows the tip a stick's length behind, and keeps off the line.
	var dt=clampf(c.t-art.seen,.0,.1)
	art.seen=c.t
	var goal:Vector2=art.tip+Vector2(art.off.x,art.off.y*art.side)
	goal.y=art.side*maxf(goal.y*art.side,art.near)
	goal.x=minf(goal.x,art.east)
	if art.stand!=null:goal=art.stand
	goal=clear_of(art,goal)
	var l=place_of(art,who.p)
	var gap=l.distance_to(goal)
	if c.fast:l=goal
	art.pace=move_toward(art.pace,minf(gap*4.2,1.05),dt*3.2)
	l=clear_of(art,l.move_toward(goal,art.pace*dt))
	var off=l-art.tip
	if off.length()>art.reach:l=l.move_toward(art.tip+off.limit_length(art.reach),1.2*dt)
	who.p=at(art,l)
	# Along the line in small steps with the eyes on it, foot after foot.
	who.sidestep=true
	who.go("idle")
	who.anim.speed_scale=1.
	aside(c,who,at(art,art.tip))

# Half turned to the wood in the hands, eyes on its end.
static func aside(c,who,tip_p:Vector2):
	who.goal_yaw=atan2((tip_p.x-who.p.x)*cos(who.p.y/c.w.R),tip_p.y-who.p.y)-.55
	who.gaze=c.w.spot(tip_p)

# How freely the tip may go on: it waits for the body when the arms are out.
static func slack(art:Dictionary)->float:
	if art.who==null:return 1.
	return clampf((art.reach-place_of(art,art.who.p).distance_to(art.tip))/.04,.05,1.)

# Snow goes before a broom of twigs, from the right edge to the left, to and fro.
static func sweep(c,art:Dictionary,who,secs:float,legs:int=5):
	var long=.86
	var broom=branch(c,long,1.5)
	var twig=S.paint(Color(.34,.245,.135),1.)
	for i in 15:
		var a=i*2.4
		var lean=.16+.20*fposmod(i*.618,1.)
		var tall=.13+.035*fposmod(i*.37,1.)
		S.part(broom,S.rod(.0012,.0032,tall,5),twig,Vector3(cos(a)*sin(lean),.0,sin(a)*sin(lean))*tall*.5+Vector3(.0,.115-tall*.5*cos(lean),.0),Vector3(sin(a)*lean,.0,-cos(a)*lean)*-1.)
	S.part(broom,S.rod(.013,.011,.035,10),S.paint(Color(.30,.22,.12),1.),Vector3(.0,.122,.0))
	var x0:float=art.half.x+.45
	var wide:float=art.half.y*.74
	var state={"tip":Vector2(x0-.1,wide)}
	art.sweep=Vector4(x0,x0,wide,-1.)
	art.clean=false
	who.token+=1
	var mine=who.token
	who.moving=true
	who.p=at(art,Vector2(x0+.42,wide))
	c.pose(who,"bow",.1,.6)
	var hands=Hands.new(c,who,broom,long,func():
		var q=at(art,state.tip)
		return c.w.spot(q,.006+BLANKET*c.g.climate.state.z*snow_share(c,q)))
	art.node.add_child(hands)
	var each=secs/legs
	for i in legs:
		var a=lerpf(x0,-x0,float(i)/legs)
		var b=lerpf(x0,-x0,(i+1.)/legs)
		var way=-1. if i%2==0 else 1.
		var t0=c.t
		while c.running() and c.t<t0+each and who.token==mine:
			var k=(c.t-t0)/each
			var y=wide*way*(2.*k-1.)
			# The strip opens from the edge already bare: all of it at once was a jump.
			art.sweep=Vector4(a,lerpf(a,b,smoothstep(.0,.3,k)),y,way)
			# On to the next strip while they go up it, not in one leap at its end.
			var goal=Vector2(lerpf(minf(a+.52,x0+.42),b+.52,smoothstep(.0,.8,k)),y)
			var l=place_of(art,who.p)
			l=l.move_toward(goal,minf(.85,l.distance_to(goal)*6.)*c.lapse)
			who.p=at(art,l)
			state.tip=Vector2(l.x-.42+.13*sin(c.t*5.2),l.y+way*.06+.05*cos(c.t*5.2))
			who.sidestep=true
			who.go("idle")
			aside(c,who,at(art,state.tip))
			await c.beat
	art.sweep=BARE
	art.clean=true
	hands.goal=.0
	who.moving=false
	who.sidestep=false
	who.anim.speed_scale=1.
	who.go("idle")
	c.pose(who,"stand",.4)
	# He ends at the far left corner and lays it down beside him.
	lay_down(c,art,broom,Vector2(-x0+.30,-.28),Vector2(.50,-.86),.020)
	var under=Touch.spot(c)
	var mid=at(art,Vector2(-x0+.30,-.28)+Vector2(.50,-.86)*long*.5)
	under.size=Vector3(.085,.16,long*1.12)
	var along:Vector3=(c.w.up(at(art,Vector2(.50,-.86)))-c.w.up(art.p)).slide(c.w.up(mid)).normalized()
	under.transform=Transform3D(Basis(c.w.up(mid).cross(along),c.w.up(mid),along),c.w.spot(mid,.012+BLANKET))
	S.ramp_value(c,.6,func(k):under.albedo_mix=.62*k)

static func lay_down(c,art:Dictionary,o:Node3D,l:Vector2,way:Vector2,thick:float=.010):
	var q=at(art,l)
	var b:Basis=c.w.frame(q)
	var along:Vector3=(c.w.up(at(art,l+way*.5))-c.w.up(q)).slide(b.y).normalized()
	S.put_down(c,o,Transform3D(Basis(-b.y,along,(-b.y).cross(along)),c.w.spot(q,.012+BLANKET*c.g.climate.state.z*snow_share(c,q)+thick)),.5)

# The tip goes from stroke to stroke through the air, and draws each of them.
static func trace(c,art:Dictionary,from:int,to:int,secs:float):
	var count=float(art.pts.size())
	var ways=[]
	var long=.0
	var air=.0
	var tip:Vector2=art.tip
	for i in range(from,to):
		var row=art.rows[i]
		ways.append(clampf(tip.distance_to(art.pts[row.a])*.9,.12,.8))
		air+=ways[-1]
		long+=row.b-row.a
		tip=art.pts[row.b]
	var rate=long/maxf(.3,secs-air)
	for i in range(from,to):
		var row=art.rows[i]
		var start:Vector2=art.tip
		var lift:float=art.up
		var span:float=ways[i-from]
		art.near=-INF
		art.east=INF
		art.stand=row.stand
		if row.off!=null:art.off=row.off
		var k=.0
		while c.running() and k<1.:
			k=minf(1.,k+c.lapse/span*slack(art))
			art.tip=start.lerp(art.pts[row.a],smoothstep(.0,1.,k))
			art.up=lerpf(lift,.0,k*k)+.045*sin(k*PI)*minf(1.,span*2.4)
			await c.beat
		art.up=.0
		art.near=row.near
		art.east=row.east
		k=.0
		span=(row.b-row.a)/rate
		while c.running() and k<1.:
			k=minf(1.,k+c.lapse/span*slack(art))
			# A hand starts and ends a line slower than it draws it.
			var x=lerpf(row.a,row.b,lerpf(k,smoothstep(.0,1.,k),.6))
			var j=int(x)
			art.tip=art.pts[j].lerp(art.pts[mini(j+1,row.b)],x-j)
			mark(art,(x+.5)/count)
			await c.beat
		art.tip=art.pts[row.b]
		art.drawn=(row.b+.6)/count
		if i==art.rows.size()-1:art.drawn=1.
	if to==art.rows.size():
		S.ramp_value(c,.8,func(k):art.drawn=1.+.06*k)

# The line grows in the same picture in which the stick moves.
static func mark(art:Dictionary,k:float):
	art.drawn=k
	for m in art.mats:m.set_shader_parameter("drawn",k)

static func leave(c,art:Dictionary):
	var who=art.who
	if who==null:return
	art.who=null
	art.hands.goal=.0
	who.moving=false
	who.sidestep=false
	who.stoop=art.stoop
	who.anim.speed_scale=1.
	who.go("idle")
	c.pose(who,"stand",.4)
	# The stick stays where the last line was finished, beside the picture.
	var o=art.stick
	lay_down(c,art,o,art.get("rest",art.tip+Vector2(.34,.16*art.side)),Vector2(art.side,.03),.012)
	if o.has_meta("tip"):
		var hot=o.get_meta("tip")
		S.ramp_value(c,5.,func(k):
			hot[0].light_energy=.32*(1.-.8*k)
			hot[1].set_shader_parameter("heat",lerpf(1.5,.7,k)))
